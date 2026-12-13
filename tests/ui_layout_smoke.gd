extends Node
## Headless layout checks for the menus (godot-ui-control Pattern 4), as a
## scene so the autoloads exist. Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/ui_layout_smoke.tscn
## For every menu page at the sizes the UI really gets (stretch canvas_items,
## aspect expand: 16:9, ultrawide and 4:3 shapes of the 1280x720 base):
## nothing visible pokes off-screen, something has focus so a gamepad can
## drive the page, and every focusable control is big enough to hit
## (buttons 96 px, sliders 48 px tall; rows inside a ScrollContainer are
## exempt, since they scroll). The settings screen is checked on each of its
## pages, and every settings row's name is non-empty and fits its column.
## Also walks the two-player join by fake key and pad presses, and on the
## settings screen: the Grown-ups hold gate and a keyboard rebind.
## HUD and menu polish (V5, roadmap step 13): the pause menu and the finish
## screen pass the same checks at every size; the race HUD stays inside its
## region solo and in both split layouts, and its pops end at rest; and the
## gamepad-reach check: walking ui_right/ui_down/ui_left/ui_up focus
## neighbours from the default focus reaches every visible focusable control
## on every menu page, settings page, the pause menu and the finish screen.
## On every page with a corner Back button, no focusable control overlaps it,
## both at their focus pop size.
## Pickers (content phase 2): every track in Game.TRACKS has a World tile or
## a City pin, the World page shows one tile per nature world, and on the
## City map every pin is on the map and no two pins' tiles overlap, also
## when CityMapScreen.spread() has to push close cities (London and Paris)
## apart.
## Star unlocks: the bank is emptied for the run (and put back after), so
## the car pick shows locked cars. On a locked car the page still passes the
## layout and gamepad-reach checks, the Go tile shows a lock and refuses,
## there are no colour swatches, and focus on a swatch moves to Go when the
## carousel steps onto a locked car. The finish screen is checked with the
## new-car card for three cars, whose glow pulses no faster than the flash
## limit and stays still with Calm screen on.
## Racer route, what before where (racers plan A5, arena plan A2): Drive or
## Fly opens a kind page with that category's two kinds (car and monster
## truck; wings and jetpack). Each kind tile sets the race's kind and opens a
## carousel of only that kind, whose Go opens the track pick: Nature or City
## (two tiles, no arena), or straight to the arena posters for trucks, one
## per arena. A world or arena tile then starts the race there (held back by
## Menu.hold_race in the test). Back walks every page in reverse. All these
## pages pass the same checks at every size. With two players, player 2 goes
## from player 1's car pick straight to a car pick of the same kind (one kind
## per race), and player 2's Go opens the track pick.
## A watchdog and a minimum check count catch a run that stops early.

const CAR_SCENE := preload("res://game/cars/car.tscn")
const TROPHY_TEST_PATH := "user://ui_layout_smoke_trophies.cfg"
## The settings screen saves when it closes; this keeps those saves (Weather
## on Always, Unlock all cars off) out of the player's real settings file.
const SETTINGS_TEST_PATH := "user://ui_layout_smoke_settings.cfg"
## Trophies set for the badge checks: track id -> place.
const TROPHIES: Dictionary[String, int] = {"greybox_01": 1, "paris": 2, "beach": 3}
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1707, 720), Vector2i(1280, 960)]
## Smallest button side a 6-year-old can hit with a mouse.
const MIN_BUTTON := 96.0
## Smallest slider height (the grabber is the target).
const MIN_SLIDER := 48.0
## Fewer checks than this means part of the run silently stopped.
const MIN_CHECKS := 160
## Seconds before the watchdog fails a run that never finished.
const WATCHDOG := 400.0
## Frames to wait after a menu push: the page wipe (2 x PAGE_TIME) is over.
const WIPE_FRAMES := 24
## The four focus directions a gamepad stick or d-pad walks.
const SIDES: Array[Side] = [SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT, SIDE_TOP]

var _failures := 0
var _checks := 0
var _done := false


func _ready() -> void:
	get_tree().create_timer(WATCHDOG, true, false, true).timeout.connect(_on_watchdog)
	_check_picker_coverage()
	_check_spread()
	var settings_path := Settings.path
	Settings.path = SETTINGS_TEST_PATH
	var bank_path := StarBank.path
	var unlock_all: bool = Settings.get_value(StarBank.UNLOCK_ALL)
	var calm: bool = Settings.get_value(&"game/calm_screen")
	var weather: int = Settings.get_value(&"game/weather")
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)
	Settings.set_value(StarBank.UNLOCK_ALL, false)
	StarBank.path = "user://ui_layout_smoke_stars.cfg"
	StarBank.set_unsaved(0)
	# Review G5: one trophy of each colour, on a grey-box track, a city and a
	# nature world, for the badges on the track pick.
	var trophy_path := Trophies.path
	Trophies.path = TROPHY_TEST_PATH
	Trophies.reset()
	for id: String in TROPHIES:
		Trophies.record(id, TROPHIES[id])
	for i in SIZES.size():
		var size := SIZES[i]
		await _check_size(size)
		await _check_car_locks(size)
		await _check_kind_step(size)
		await _check_pause(size)
		Settings.set_value(&"game/calm_screen", i == 1)
		await _check_finish(size)
		Settings.set_value(&"game/calm_screen", calm)
		await _check_hud(size)
	StarBank.path = bank_path
	StarBank.load_file()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TROPHY_TEST_PATH))
	Trophies.path = trophy_path
	Trophies.load_file()
	Settings.set_value(StarBank.UNLOCK_ALL, unlock_all)
	Settings.set_value(&"game/weather", weather)
	await _check_join()
	await _check_settings_input()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_TEST_PATH))
	Settings.path = settings_path
	_expect(_checks >= MIN_CHECKS, "ran %d checks (at least %d)" % [_checks, MIN_CHECKS])
	_done = true
	print("ui_layout_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _on_watchdog() -> void:
	if _done:
		return
	print("ui_layout_smoke: FAIL (watchdog: stopped after %d checks)" % _checks)
	get_tree().quit(1)


func _check_size(size: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = size
	add_child(vp)
	var menu := _new_menu(vp)
	await _frames(3)
	for page: Callable in _pages():
		var screen: MenuScreen = page.call()
		var under := menu.current()
		menu.push(screen)
		await _frames(WIPE_FRAMES)
		var page_name := "%s %s" % [screen.get_script().get_global_name(), size]
		if under:
			_expect(not under.visible and screen.modulate.a == 1.0, "%s: the wipe swapped the pages" % page_name)
		_check_page(vp, screen, page_name)
		if screen is WorldScreen:
			_check_world_tiles(screen as WorldScreen, page_name)
		elif screen is CityMapScreen:
			_check_city_pins(screen as CityMapScreen, page_name)
		elif screen is GroupScreen:
			var groups := (screen as GroupScreen).tiles()
			_expect(groups.size() == 2 and groups.all(func(t: BigButton) -> bool: return t.visible and not t.disabled),
				"%s: two group tiles (nature, city), both open" % page_name)
		elif screen is ArenaScreen:
			var arena_screen := screen as ArenaScreen
			var arenas := TrackPick.worlds(WorldTheme.Group.ARENA)
			_expect(arena_screen.tiles().size() == arenas.size() and not arenas.is_empty(),
				"%s: one poster per arena (%d)" % [page_name, arena_screen.tiles().size()])
		elif screen is TrackScreen:
			var track_screen := screen as TrackScreen
			var places: Array[int] = []
			for id in track_screen.track_ids:
				places.append(Trophies.place(id))
			_check_badges(track_screen._tiles, places, page_name)
			var track_themes: Array[WorldTheme] = []
			for id in track_screen.track_ids:
				track_themes.append(TrackPick.theme_of(id))
			_check_weather_signs(track_screen._tiles, track_themes, page_name)
		if screen is JoinScreen:
			continue  # nothing has focus until a player joins; checked below
		_expect(vp.gui_get_focus_owner() != null, "%s has focus" % page_name)
		_check_reach(vp, screen, page_name)
		if screen is SettingsScreen:
			await _check_settings_pages(vp, screen as SettingsScreen, size)
	vp.queue_free()
	await _frames(2)


func _pages() -> Array[Callable]:
	return [
		func() -> MenuScreen: return TitleScreen.new(),
		func() -> MenuScreen: return JoinScreen.new(),
		func() -> MenuScreen: return TrackScreen.new(),
		func() -> MenuScreen: return GroupScreen.new(),
		func() -> MenuScreen: return WorldScreen.new(),
		func() -> MenuScreen: return CityMapScreen.new(),
		func() -> MenuScreen: return ArenaScreen.new(),
		func() -> MenuScreen: return ModeScreen.new(),
		func() -> MenuScreen: return KindScreen.new(),
		func() -> MenuScreen: return _kinds(RacerKind.FLY),
		func() -> MenuScreen: return CarScreen.new(),
		func() -> MenuScreen: return _kind_cars(RacerKind.TRUCK),
		func() -> MenuScreen: return _kind_cars(RacerKind.JETPACK),
		func() -> MenuScreen: return SettingsScreen.new(),
	]


## The kind page of one category (racers plan, A5).
func _kinds(mode: StringName) -> KindScreen:
	var screen := KindScreen.new()
	screen.mode = mode
	return screen


## The car pick filtered to one racer kind (racers plan, A5).
func _kind_cars(kind: StringName) -> CarScreen:
	var screen := CarScreen.new()
	screen.kind = kind
	return screen


## Racers plan A5, what before where: Drive or Fly has two tiles, each
## opening a kind page with its category's two kinds (car and truck; wings
## and jetpack), each with a racer of its kind turning on the tile. A kind
## tile sets the race's kind and opens the car pick holding only that kind;
## the skin-tone and outfit rows show for characters only. Go on the last
## player's pick opens Nature or City (2 tiles), or the arenas for trucks.
## Back walks the same pages in reverse.
func _check_kind_step(size: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = size
	add_child(vp)
	var menu := _new_menu(vp)
	menu.hold_race = true
	await _frames(3)
	var tones_before := Game.skin_tones.duplicate()
	var outfits_before := Game.outfits.duplicate()
	var ids_before := Game.car_ids.duplicate()
	var colors_before := Game.car_colors.duplicate()
	var track_before := Game.track_id
	var players := Game.player_count
	Game.player_count = 1
	var modes := ModeScreen.new()
	menu.push(modes)
	await _frames(WIPE_FRAMES)
	var label := "ModeScreen %s" % size
	_expect(modes.tile_for(RacerKind.DRIVE) != modes.tile_for(RacerKind.FLY), "%s: a Drive tile and a Fly tile" % label)
	for mode in RacerKind.MODES:
		modes.tile_for(mode).pressed.emit()
		await _frames(WIPE_FRAMES)
		var kinds := menu.current() as KindScreen
		var kinds_label := "KindScreen %s %s" % [mode, size]
		_expect(kinds != null and kinds.mode == mode and kinds.kinds() == RacerKind.kinds_of(mode),
			"%s: the %s tile opens its two kinds %s" % [label, mode, RacerKind.kinds_of(mode)])
		if kinds == null:
			continue
		_check_page(vp, kinds, kinds_label)
		_check_reach(vp, kinds, kinds_label)
		for kind in kinds.kinds():
			_expect(KindScreen.first_of(kind) != null, "%s: a %s racer turns on its tile" % [kinds_label, kind])
			kinds.tile_for(kind).pressed.emit()
			await _frames(WIPE_FRAMES)
			var cars := menu.current() as CarScreen
			_expect(cars != null and cars.kind == kind and cars.slot == 0, "%s: the %s tile opens player 1's car pick" % [kinds_label, kind])
			_expect(Game.race_kind == kind, "%s: the %s tile sets the race's kind" % [kinds_label, kind])
			if cars == null:
				continue
			await _check_car_pick(vp, menu, cars, kind, kinds_label)
			menu.back()
			await _frames(WIPE_FRAMES)
			_expect(menu.current() == kinds, "%s: Back from the %s pick returns to the kind page" % [kinds_label, kind])
		menu.back()
		await _frames(WIPE_FRAMES)
		_expect(menu.current() == modes, "%s: Back from the kind page returns to Drive or Fly" % kinds_label)
	# One kind per race: with two players, player 1's Go opens player 2's car
	# pick of the same kind straight away, with no second kind step, and
	# player 2's Go opens the track pick.
	Game.player_count = 2
	modes.tile_for(RacerKind.FLY).pressed.emit()
	await _frames(WIPE_FRAMES)
	var fly_kinds := menu.current() as KindScreen
	if fly_kinds:
		fly_kinds.tile_for(RacerKind.FLYER).pressed.emit()
		await _frames(WIPE_FRAMES)
	var first := menu.current() as CarScreen
	if first:
		first._on_go()
		await _frames(WIPE_FRAMES)
	var second := menu.current() as CarScreen
	_expect(first != null and second != null and second != first and second.slot == 1 and second.kind == RacerKind.FLYER,
		"%s: two players: player 2 goes from player 1's flyer pick straight to a flyer pick" % label)
	if second:
		var flyers_only := second.shown_ids().all(func(id: String) -> bool: return Game.car_def(id).get_kind() == RacerKind.FLYER)
		_expect(flyers_only, "%s: player 2's carousel holds only flyers" % label)
		_check_page(vp, second, "%s player 2 flyer" % label)
		second._on_go()
		await _frames(WIPE_FRAMES)
		_expect(menu.current() is GroupScreen, "%s: two players: player 2's Go opens the track pick" % label)
	vp.queue_free()
	await _frames(2)
	Game.player_count = players
	Game.car_ids = ids_before
	Game.car_colors = colors_before
	Game.race_kind = &""
	Game.track_id = track_before
	Game.skin_tones = tones_before
	Game.outfits = outfits_before


## One car pick on the racer route: it holds only `kind`, shows the
## character rows for characters only, passes the page checks, and its Go
## opens the track pick (Nature or City; the arenas for trucks). A picked
## arena or world starts the race with that track and kind. Leaves the car
## pick on top again.
func _check_car_pick(vp: SubViewport, menu: Menu, cars: CarScreen, kind: StringName, label: String) -> void:
	var all_of_kind := not cars.shown_ids().is_empty()
	for id in cars.shown_ids():
		all_of_kind = all_of_kind and Game.car_def(id).get_kind() == kind
	_expect(all_of_kind, "%s: the %s carousel holds only %s racers (%d)" % [label, kind, kind, cars.shown_ids().size()])
	var character := not RacerKind.has_wheels(kind)
	_expect(cars.shows_skin_tones() == character, "%s: skin tones %s for %s" % [label, "shown" if character else "hidden", kind])
	if character:
		var tones := Game.skin_tones.duplicate()
		var tiles := cars.find_child("SkinTones", true, false).get_children()
		(tiles[0] as BigButton).pressed.emit()
		_expect(Game.skin_tones[0] == 0, "%s: a skin tone tile sets player 1's tone" % label)
		# Racers plan, phase 3: two outfit tiles beside the faces; the
		# alternate one dresses the racer on the stand at once.
		var outfit_tiles := cars.outfit_tiles()
		_expect(cars.shows_outfits() and outfit_tiles.size() == CharacterModel.OUTFIT_COUNT,
			"%s: %d outfit tiles shown for %s" % [label, outfit_tiles.size(), kind])
		outfit_tiles[1].pressed.emit()
		var model := cars.get_turntable().get_model() as CharacterModel
		_expect(Game.outfits[0] == 1 and model != null and model.outfit == 1 and outfit_tiles[1].selected,
			"%s: the alternate outfit tile dresses the %s racer and sets player 1's outfit" % [label, kind])
		outfit_tiles[0].pressed.emit()
		_expect(Game.outfits[0] == 0 and model.outfit == 0, "%s: the plain tile puts it back" % label)
		Game.skin_tones = tones  # so Go below leaves the saved settings alone
	else:
		_expect(not cars.shows_outfits(), "%s: no outfit tiles for %s" % [label, kind])
	_check_page(vp, cars, "%s %s" % [label, kind])
	_check_reach(vp, cars, "%s %s" % [label, kind])
	if cars.is_locked():
		cars.show_index(0)
	cars._on_go()
	await _frames(WIPE_FRAMES)
	var where := menu.current()
	if kind == RacerKind.TRUCK:
		var arenas := where as ArenaScreen
		_expect(arenas != null, "%s: Go on the truck pick opens the arenas (trucks race only there)" % label)
		if arenas and not arenas.tiles().is_empty():
			_check_page(vp, arenas, "%s arenas" % label)
			arenas.tiles()[0].pressed.emit()
			await _frames(2)
			_expect(Game.track_id == arenas.track_ids()[0] and Game.race_kind == RacerKind.TRUCK,
				"%s: an arena tile starts a truck race there" % label)
	else:
		var groups := where as GroupScreen
		_expect(groups != null and groups.tiles().size() == 2,
			"%s: Go on the %s pick opens Nature or City (2 tiles, no arena)" % [label, kind])
		if groups:
			groups.tiles()[0].pressed.emit()
			await _frames(WIPE_FRAMES)
			var worlds := menu.current() as WorldScreen
			if worlds:
				var first: Array[String] = TrackPick.worlds(WorldTheme.Group.NATURE)[0]["tracks"]
				worlds._tiles[0].pressed.emit()
				await _frames(WIPE_FRAMES)
				if first.size() > 1:
					(menu.current() as TrackScreen)._tiles[0].pressed.emit()
					await _frames(2)
				_expect(Game.track_id == first[0] and Game.race_kind == kind,
					"%s: a nature world starts a %s race on %s" % [label, kind, first[0]])
				while not menu.current() is GroupScreen:
					menu.back()
					await _frames(WIPE_FRAMES)
			else:
				_expect(false, "%s: the Nature tile opens the world tiles" % label)
	if where:
		menu.back()
		await _frames(WIPE_FRAMES)
	_expect(menu.current() == cars, "%s: Back from the track pick returns to the %s pick" % [label, kind])


## The car pick on a locked car (the bank is empty): same layout and reach
## checks, a lock on Go that refuses, no swatches, and focus that moves off
## a vanished swatch onto Go.
func _check_car_locks(size: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = size
	add_child(vp)
	var menu := _new_menu(vp)
	await _frames(3)
	var screen := CarScreen.new()
	menu.push(screen)
	await _frames(WIPE_FRAMES)
	var label := "CarScreen locked %s" % size
	var locked_index := -1
	for i in Game.CARS.size():
		if not StarBank.is_unlocked_id(Game.CARS[i]):
			locked_index = i
			break
	_expect(locked_index > 0, "%s: an empty bank leaves a car locked (%s)" % [label, Game.CARS[locked_index]])
	_expect(not screen.is_locked(), "%s: the page opens on a car that can be picked" % label)
	var swatches := screen.find_children("*", "BigButton", true, false).filter(
		func(b: Node) -> bool: return (b as BigButton).icon_kind == &"")
	_expect(not swatches.is_empty(), "%s: an open car shows colour swatches" % label)
	(swatches[0] as Control).grab_focus()
	screen.show_index(locked_index)
	await _frames(3)
	_expect(screen.is_locked(), "%s: the carousel shows the locked car" % label)
	var go := screen.default_focus() as BigButton
	_expect(go.icon_kind == &"lock", "%s: Go shows a lock" % label)
	_expect(vp.gui_get_focus_owner() == go, "%s: focus moved from the vanished swatch to Go" % label)
	var visible_swatches := 0
	for b: Node in screen.find_children("*", "BigButton", true, false):
		if (b as BigButton).icon_kind == &"" and not b.is_queued_for_deletion():
			visible_swatches += 1
	_expect(visible_swatches == 0, "%s: no colour swatches for a locked car" % label)
	_check_page(vp, screen, label)
	_check_reach(vp, screen, label)
	var picked := Game.car_ids[0]
	go.pressed.emit()
	await _frames(WIPE_FRAMES)
	_expect(Game.car_ids[0] == picked and menu.current() == screen, "%s: pressing Go on a locked car picks nothing" % label)
	_expect(is_zero_approx(go.offset_transform_rotation), "%s: Go's head-shake ends at rest" % label)
	vp.queue_free()
	await _frames(2)


## Every settings page, opened from code, passes the same checks and keeps
## something focused.
func _check_settings_pages(vp: SubViewport, screen: SettingsScreen, size: Vector2i) -> void:
	_expect(screen.page_count() == 5, "settings has 5 pages")
	for i in screen.page_count():
		screen.show_page(i)
		await _frames(3)
		var label := "SettingsScreen page %d %s" % [i, size]
		_check_page(vp, screen, label)
		_check_row_names(screen, i, label)
		var owner := vp.gui_get_focus_owner()
		_expect(owner != null and owner.is_visible_in_tree(), "%s has focus" % label)
		_check_reach(vp, screen, label)
	screen.show_page(0)


## Every row on settings page `page` starts with a visible, non-empty name
## that fits the name column (so the controls after it line up), and every
## tab carries its name.
func _check_row_names(screen: SettingsScreen, page: int, label: String) -> void:
	var names := screen.row_names(page)
	var bad: Array[String] = []
	for name_label in names:
		var font := name_label.get_theme_font("font")
		var font_size := name_label.get_theme_font_size("font_size")
		var width := font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if name_label.text.strip_edges() == "" or not name_label.is_visible_in_tree() \
				or width > name_label.custom_minimum_size.x:
			bad.append("'%s' (%.0f > %.0f)" % [name_label.text, width, name_label.custom_minimum_size.x])
	for tab in screen.tabs():
		if tab.caption == "":
			bad.append("a tab with no name")
	_expect(names.size() > 0 and bad.is_empty(),
		"%s: all %d rows named and fitting%s" % [label, names.size(), "" if bad.is_empty() else " (%s)" % [bad]])


func _check_page(vp: SubViewport, screen: Node, label: String, view: Rect2 = Rect2()) -> void:
	if view.size == Vector2.ZERO:
		view = Rect2(Vector2.ZERO, Vector2(vp.size))
	var off := 0
	var small := 0
	for node in screen.find_children("*", "Control", true, false):
		var c := node as Control
		if not c.is_visible_in_tree():
			continue
		var scrolled := _in_scroll(c, screen)
		if not scrolled and not view.grow(1.0).encloses(c.get_global_rect()):
			off += 1
			push_error("%s: %s off-screen %s" % [label, screen.get_path_to(c), c.get_global_rect()])
		if c.focus_mode != Control.FOCUS_ALL or scrolled:
			continue
		var too_small := c.size.y < MIN_SLIDER if c is Slider else minf(c.size.x, c.size.y) < MIN_BUTTON
		if too_small:
			small += 1
			push_error("%s: %s too small %s" % [label, screen.get_path_to(c), c.size])
	_expect(off == 0 and small == 0, "%s: all on screen, buttons at least %d px" % [label, MIN_BUTTON])
	_check_back_clear(screen, label)


## The corner Back button and every other focusable control stay apart, both
## grown to the size a focused or hovered BigButton pops to.
func _check_back_clear(screen: Node, label: String) -> void:
	var back: BigButton = null
	for child in screen.get_children():
		if child is BigButton and (child as BigButton).icon_kind == &"back" and (child as BigButton).is_visible_in_tree():
			back = child
	if back == null:
		return
	var back_rect := _popped(back)
	var hits := 0
	for node in screen.find_children("*", "Control", true, false):
		var c := node as Control
		if c == back or not c.is_visible_in_tree() or c.focus_mode != Control.FOCUS_ALL or _in_scroll(c, screen):
			continue
		if back_rect.intersects(_popped(c)):
			hits += 1
			push_error("%s: %s overlaps the Back button %s" % [label, screen.get_path_to(c), c.get_global_rect()])
	_expect(hits == 0, "%s: nothing overlaps the Back button" % label)


## A control's rect at BigButton's hover scale, around its centre.
func _popped(c: Control) -> Rect2:
	var rect := c.get_global_rect()
	var grow := rect.size * (BigButton._HOVER_SCALE - 1.0) / 2.0
	return rect.grow_individual(grow.x, grow.y, grow.x, grow.y)


## Gamepad reach: from the focused control, follow the focus neighbour the
## engine picks for ui_right, ui_down, ui_left and ui_up
## (Control.find_valid_focus_neighbor), breadth first. Every visible
## focusable control under `scope` must be reached.
func _check_reach(vp: SubViewport, scope: Node, label: String) -> void:
	var start := vp.gui_get_focus_owner()
	var targets: Array[Control] = []
	for node in scope.find_children("*", "Control", true, false):
		var c := node as Control
		if c.is_visible_in_tree() and c.focus_mode == Control.FOCUS_ALL:
			targets.append(c)
	if start == null or not scope.is_ancestor_of(start):
		_expect(false, "%s: reach starts from a focused control inside the page (%s)" % [label, start])
		return
	var seen: Dictionary[Control, bool] = {start: true}
	var queue: Array[Control] = [start]
	while not queue.is_empty():
		var c: Control = queue.pop_front()
		for side in SIDES:
			var next := c.find_valid_focus_neighbor(side)
			if next and not seen.has(next):
				seen[next] = true
				queue.append(next)
	var missed: Array[String] = []
	for t in targets:
		if not seen.has(t):
			missed.append(str(scope.get_path_to(t)))
	_expect(missed.is_empty() and targets.size() > 0,
		"%s: gamepad reaches all %d focusable controls%s" % [label, targets.size(), "" if missed.is_empty() else " (missed %s)" % [missed]])


## The pause menu over a race: on screen, focused, every button reachable.
func _check_pause(size: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = size
	add_child(vp)
	var pause := PauseMenu.new()
	vp.add_child(pause)
	await _frames(2)
	pause.open("")
	await _frames(30)
	var label := "PauseMenu %s" % size
	_check_page(vp, pause, label)
	_expect(vp.gui_get_focus_owner() is BigButton, "%s: resume has focus" % label)
	_check_reach(vp, pause, label)
	pause.close()
	_expect(not get_tree().paused, "%s: closing unpauses" % label)
	vp.queue_free()
	await _frames(2)


## The finish screen with the most cars a race can have (two players and
## five AI cars), after its input delay.
func _check_finish(size: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = size
	add_child(vp)
	var cars: Array[Car] = []
	var order: Array[Racer] = []
	var race := RaceManager.new()
	for i in 7:
		var slot := i if i < 2 else -1
		var car: Car = CAR_SCENE.instantiate()
		cars.append(car)
		var color := UiTheme.PLAYER_COLORS[slot] if slot >= 0 else UiTheme.AI_COLORS[i - 2]
		var racer := Racer.new(car, slot, color)
		racer.position = i + 1
		racer.finished = true
		racer.finish_time = 99.9 + i
		car.stars = 99
		order.append(racer)
	var opened: Array[CarDef] = []
	for id: String in Game.CARS.slice(-3):
		opened.append(Game.car_def(id))
	var screen := FinishScreen.new()
	vp.add_child(screen)
	screen.show_results(order, race, opened, 1)
	await _frames(int(FinishScreen.INPUT_DELAY * 60.0) + 30)
	var label := "FinishScreen %s" % size
	# Racers plan, phase 3: each player's racer on a stand beside the trophy,
	# its victory pose played (it lasts at most VictoryPose.MAX_SECONDS).
	await _frames(int(VictoryPose.MAX_SECONDS * 60.0) + 30)
	var podium := screen.podium()
	var posed := podium.size() == 2
	for table in podium:
		posed = posed and table.get_model() != null and table.spin == 0.0 and not table.is_posing()
	_expect(posed, "%s: both players' racers stand beside the trophy and have struck their pose" % label)
	var calm := Feel.is_calm()
	_expect(screen.new_car_ids().size() == 3, "%s: the new-car card shows the three new cars" % label)
	_expect(screen.is_pulsing() != calm,
		"%s: the card glows %s" % [label, "still (Calm screen)" if calm else "in a slow pulse"])
	_expect(FinishScreen.PULSE_SECONDS >= 1.0 / Feel.MAX_FLASHES_PER_SECOND,
		"%s: one glow cycle takes %.1f s, under %d a second" % [label, FinishScreen.PULSE_SECONDS, Feel.MAX_FLASHES_PER_SECOND])
	# Review G5: both players' rows show their finish bonus (3, plus 1 for
	# the podium); player 1's 1st place pops a gold trophy onto their row.
	_expect(screen.bonus_shown(0) == 4 and screen.bonus_shown(1) == 4, "%s: both players' rows show the 4-star finish bonus" % label)
	var trophies := screen.new_trophies()
	var at_rest := trophies.size() == 1 and trophies[0].place == 1
	for badge in trophies:
		at_rest = at_rest and badge.offset_transform_scale == Vector2.ONE and badge.offset_transform_rotation == 0.0
	_expect(at_rest, "%s: one gold new-trophy badge, its pop ended exactly at rest" % label)
	_check_page(vp, screen, label)
	_expect(vp.gui_get_focus_owner() is BigButton, "%s: play again has focus" % label)
	_check_reach(vp, screen, label)
	vp.queue_free()
	await _frames(2)
	for car in cars:
		car.free()
	race.free()


## The race HUD in its region: solo, split top/bottom and split left/right.
## Worst-case values (place 7 of 7, 99 stars, most laps), the banner and the
## wrong-way arrow up; nothing may leave the region. A change pops, and the
## pops end exactly at rest.
func _check_hud(size: Vector2i) -> void:
	var layouts: Dictionary[String, Array] = {
		"solo": [Rect2(0, 0, 1, 1)],
		"split top/bottom": [Rect2(0, 0, 1, 0.5), Rect2(0, 0.5, 1, 0.5)],
		"split left/right": [Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 1)],
	}
	var laps: int = Settings.DEFAULTS.lap_choices.max()
	for layout: String in layouts:
		var regions: Array = layouts[layout]
		var vp := SubViewport.new()
		vp.size = size
		add_child(vp)
		var huds: Array[RaceHud] = []
		for slot in regions.size():
			var hud := RaceHud.new()
			hud.region = regions[slot]
			hud.compact = regions.size() > 1
			vp.add_child(hud)
			hud.preview(slot, laps, 7, 7, 98)
			huds.append(hud)
		await _frames(2)
		for slot in huds.size():
			var hud := huds[slot]
			hud.preview(slot, laps, 6, 7, 99)  # moved up and a star: both pop
			hud._show_banner(&"trophy", UiTheme.MEDALS[0], "1", 0.0)
			hud._set_wrong_way(true)
			hud._show_reset_hint(true)  # M7: as if the car were stuck
		await _frames(3)
		for slot in huds.size():
			_expect(not huds[slot].is_at_rest(), "RaceHud %s P%d %s: a change pops" % [layout, slot + 1, size])
		await _frames(40)
		for slot in huds.size():
			var r: Rect2 = regions[slot]
			var px := Rect2(r.position * Vector2(size), r.size * Vector2(size))
			_check_page(vp, huds[slot], "RaceHud %s P%d %s" % [layout, slot + 1, size], px)
			_expect(huds[slot].is_at_rest(), "RaceHud %s P%d %s: pops ended at rest" % [layout, slot + 1, size])
			_check_progress(huds[slot], "RaceHud %s P%d %s" % [layout, slot + 1, size])
			_check_reset_hint(huds[slot], "RaceHud %s P%d %s" % [layout, slot + 1, size])
		vp.queue_free()
		await _frames(2)


## The race progress strip: shown, clear of the star panel, the place badge and
## the banner, wide enough to read, and its markers in race order (the
## preview leader ahead of the player, the player's car on the strip).
func _check_progress(hud: RaceHud, label: String) -> void:
	var strip := hud._progress
	var rect := strip.get_global_rect()
	var clear := true
	for other: Control in [hud._stars_panel, hud._place_badge, hud._banner]:
		clear = clear and not rect.intersects(other.get_global_rect())
	_expect(strip.is_visible_in_tree() and clear, "%s: progress strip shown, clear of the stars, place and banner %s" % [label, rect])
	_expect(rect.size.x >= 220.0 * (0.72 if hud.compact else 1.0) - 0.5, "%s: progress strip %.0f px wide" % [label, rect.size.x])
	var car := strip.find_child("OwnCar", false, false) as Control
	var own_x := car.get_global_rect().get_center().x if car else -1.0
	var leader_x := rect.position.x + strip.x_at(strip.shown_fraction(0))
	_expect(car != null and car.visible and rect.grow(1.0).encloses(car.get_global_rect()) and leader_x > own_x,
		"%s: the player's car rides the strip behind the leader's dot" % label)


## M7: the reset hint, forced on, is shown and clear of the speed dial, the
## place badge, the star panel and the progress strip.
func _check_reset_hint(hud: RaceHud, label: String) -> void:
	var rect := hud._reset_hint.get_global_rect()
	var hits: Array[String] = []
	var others: Dictionary[String, Control] = {
		"speed dial": hud._speed_panel, "place": hud._place_badge,
		"stars": hud._stars_panel, "progress strip": hud._progress,
	}
	for other_name: String in others:
		if rect.intersects(others[other_name].get_global_rect()):
			hits.append(other_name)
	_expect(hud._reset_hint.is_visible_in_tree() and hits.is_empty(),
		"%s: reset hint shown %s, clear of the speed dial, place, stars and strip %s" % [label, rect, hits])


## Two players claim the left keyboard and a pad; B on the pad leaves; it
## joins again; play gets focus; the router has one device per slot.
func _check_join() -> void:
	var vp := SubViewport.new()
	vp.size = SIZES[0]
	add_child(vp)
	var menu := _new_menu(vp)
	await _frames(2)
	Game.player_count = 2
	var join := JoinScreen.new()
	menu.push(join)
	await _frames(3)
	vp.push_input(_key(KEY_SPACE))
	await _frames(1)
	_expect(join.claimed[0] == "keyboard_left" and join.claimed[1] == "", "Space claims P1 for the left keys (%s)" % [join.claimed])
	vp.push_input(_key(KEY_SPACE))
	await _frames(1)
	_expect(join.claimed[1] == "", "the same device can't take both slots")
	vp.push_input(_pad(JOY_BUTTON_A, 0))
	await _frames(1)
	_expect(join.claimed[1] == "pad:0", "pad A claims P2")
	vp.push_input(_pad(JOY_BUTTON_B, 0))
	await _frames(1)
	_expect(join.claimed[1] == "" and menu.current() == join, "pad B leaves P2 without leaving the page")
	vp.push_input(_pad(JOY_BUTTON_X, 0))
	await _frames(3)
	_expect(join.claimed[1] == "pad:0", "any other pad button joins again")
	_expect(vp.gui_get_focus_owner() is BigButton, "play has focus once both joined")
	await _frames(WIPE_FRAMES)
	_check_reach(vp, join, "JoinScreen with both joined")
	_expect(InputRouter.devices_for(0) == ["keyboard_left"] and InputRouter.devices_for(1) == ["pad:0"], "router has one device per player")
	vp.queue_free()
	Game.player_count = 1
	await _frames(2)


## Inside a ScrollContainer (below `top`): meant to run past the view.
func _in_scroll(c: Control, top: Node) -> bool:
	var p := c.get_parent()
	while p != null and p != top:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


## Grown-ups opens only after a 2 s hold; after that Keys opens with a tap;
## a refused key keeps listening; a rebind shows at once; Esc cancels
## listening without leaving the page.
func _check_settings_input() -> void:
	var saved_path := Settings.path
	Settings.path = "user://ui_layout_smoke_settings.cfg"
	var vp := SubViewport.new()
	vp.size = SIZES[0]
	add_child(vp)
	var menu := _new_menu(vp)
	await _frames(2)
	var screen := SettingsScreen.new()
	menu.push(screen)
	await _frames(3)
	var lock := screen.find_child("Tabs", true, false).get_child(SettingsScreen.GROWN_UPS) as Button
	lock.grab_focus()
	await _frames(1)
	vp.push_input(_key(KEY_ENTER))
	await _frames(30)
	vp.push_input(_key(KEY_ENTER, false))
	await _frames(2)
	_expect(screen.current_page() == SettingsScreen.SOUND, "a short press on the lock does not open Grown-ups")
	vp.push_input(_key(KEY_ENTER))
	await _frames(130)
	_expect(screen.current_page() == SettingsScreen.GROWN_UPS, "holding accept for 2 s opens Grown-ups")
	vp.push_input(_key(KEY_ENTER, false))
	await _frames(2)
	var keys_tab := screen.tabs()[SettingsScreen.KEYS]
	keys_tab.grab_focus()
	await _frames(1)
	vp.push_input(_key(KEY_ENTER))
	await _frames(1)
	vp.push_input(_key(KEY_ENTER, false))
	await _frames(2)
	_expect(screen.current_page() == SettingsScreen.KEYS, "once unlocked, a tap opens Keys")

	var bind := screen.find_child("keyboard_left_accelerate", true, false) as Button
	_expect(bind.text == "W", "left keys accelerate shows W (%s)" % bind.text)
	bind.pressed.emit()
	vp.push_input(_key(KEY_P))
	await _frames(1)
	_expect(InputRouter.keyboard_layout("keyboard_left")["accelerate"] == [KEY_W], "P is refused")
	vp.push_input(_key(KEY_I))
	await _frames(1)
	_expect(InputRouter.keyboard_layout("keyboard_left")["accelerate"] == [KEY_I], "I rebinds accelerate")
	_expect(bind.text == "I", "the row shows the new key (%s)" % bind.text)
	bind.pressed.emit()
	vp.push_input(_key(KEY_ESCAPE))
	await _frames(2)
	_expect(menu.current() == screen and bind.text == "I", "Esc cancels listening and stays on the page")
	Settings.reset_controls()
	await _frames(1)
	_expect(bind.text == "W", "reset controls refreshes the row")
	vp.queue_free()
	await _frames(2)
	Settings.path = saved_path


## Every track id reaches the menus: as a nature world's tile or a city pin.
func _check_picker_coverage() -> void:
	var listed: Array[String] = []
	for group: WorldTheme.Group in [WorldTheme.Group.NATURE, WorldTheme.Group.CITY, WorldTheme.Group.ARENA]:
		for world in TrackPick.worlds(group):
			listed.append_array(world["tracks"])
	var missing := Game.TRACKS.filter(func(id: String) -> bool: return not id in listed)
	_expect(missing.is_empty() and listed.size() == Game.TRACKS.size(),
		"every track has a World tile, City pin or Arena poster%s" % ("" if missing.is_empty() else " (missing %s)" % [missing]))


## spread() pulls two tiles on the same spot apart and keeps them in bounds.
func _check_spread() -> void:
	var bounds := Rect2(0, 0, 400, 300)
	var rects: Array[Rect2] = [Rect2(150, 100, 100, 100), Rect2(160, 110, 100, 100), Rect2(350, 250, 100, 100)]
	var out := CityMapScreen.spread(rects, bounds, 8.0)
	_expect(not _any_overlap(out, 8.0) and out.all(func(r: Rect2) -> bool: return bounds.encloses(r)),
		"spread() separates stacked tiles inside the map")


func _check_world_tiles(screen: WorldScreen, label: String) -> void:
	var worlds := TrackPick.worlds(WorldTheme.Group.NATURE)
	_expect(screen._tiles.size() == worlds.size(), "%s: one tile per nature world (%d)" % [label, worlds.size()])
	var places: Array[int] = []
	for world in worlds:
		places.append(Trophies.best_of(world["tracks"]))
	_check_badges(screen._tiles, places, label)
	var themes: Array[WorldTheme] = []
	for world in worlds:
		themes.append(world["theme"])
	_check_weather_signs(screen._tiles, themes, label)
	# Weather off on the Grown-ups page hides every sign at once.
	Settings.set_value(&"game/weather", WeatherDef.Mode.OFF)
	var hidden := screen._tiles.all(func(t: BigButton) -> bool:
		var s := t.get_node_or_null("WeatherSign") as WeatherSign
		return s != null and not s.visible)
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)
	_expect(hidden, "%s: Weather off hides every weather sign" % label)


## Weather plan, W3: a raindrop or snowflake sign on each tile whose world
## has weather, matching its kind, inside the tile and clear of the trophy
## badge; none on a clear world. Every page checked has a world with weather
## (Jungle and Arctic, London on the map), so at least one sign must show.
func _check_weather_signs(tiles: Array[BigButton], themes: Array[WorldTheme], label: String) -> void:
	var right := tiles.size() == themes.size()
	var placed := true
	var shown := 0
	for i in mini(tiles.size(), themes.size()):
		var sign_node := tiles[i].get_node_or_null("WeatherSign") as WeatherSign
		if sign_node == null:
			right = false
			continue
		var weather := themes[i].weather
		var want := &""
		if weather:
			want = &"snowflake" if weather.kind == WeatherDef.Kind.SNOW else &"raindrop"
		right = right and sign_node.is_visible_in_tree() == (want != &"") and sign_node.kind() == want
		if want == &"":
			continue
		shown += 1
		var rect := sign_node.get_global_rect()
		placed = placed and tiles[i].get_global_rect().encloses(rect)
		var badge := tiles[i].get_node_or_null("TrophyBadge") as TrophyBadge
		if badge and badge.is_visible_in_tree():
			placed = placed and not badge.get_global_rect().intersects(rect)
	var expected := 0
	for theme in themes:
		if theme.weather:
			expected += 1
	_expect(right and shown == expected and expected > 0, "%s: a weather sign on each tile with rain or snow (%d), none elsewhere" % [label, expected])
	_expect(placed, "%s: every weather sign sits inside its tile, clear of the trophy badge" % label)


## Review G5: each tile shows a trophy badge in its medal colour exactly when
## its track (or world) has a trophy, inside the tile's corner and clear of
## its neighbours; the test's trophies of each colour all show somewhere.
func _check_badges(tiles: Array[BigButton], places: Array[int], label: String) -> void:
	var right := tiles.size() == places.size()
	var inside := true
	var colours := {}
	for i in mini(tiles.size(), places.size()):
		var badge := tiles[i].get_node_or_null("TrophyBadge") as TrophyBadge
		if badge == null:
			right = false
			continue
		var shown := badge.is_visible_in_tree()
		right = right and shown == (places[i] > 0) and badge.place == places[i]
		if shown:
			right = right and badge.color() == UiTheme.MEDALS[places[i] - 1]
			inside = inside and tiles[i].get_global_rect().encloses(badge.get_global_rect())
			colours[places[i]] = true
	var expected := 0
	for p in places:
		if p > 0:
			expected += 1
	_expect(right, "%s: a trophy badge in its medal colour on each tile with a trophy (%d), none elsewhere" % [label, expected])
	_expect(inside, "%s: every trophy badge sits inside its tile" % label)


func _check_city_pins(screen: CityMapScreen, label: String) -> void:
	var cities := 0
	for world in TrackPick.worlds(WorldTheme.Group.CITY):
		cities += (world["tracks"] as Array).size()
	var map := Rect2(screen._map.global_position, screen._map.size)
	var rects: Array[Rect2] = []
	var off := 0
	for pin in screen._pins:
		var r := pin.get_global_rect()
		rects.append(r)
		if not map.grow(1.0).encloses(r):
			off += 1
	_expect(screen._pins.size() == cities and off == 0, "%s: %d city pins, all on the map" % [label, screen._pins.size()])
	var places: Array[int] = []
	for id in screen._tracks:
		places.append(Trophies.place(id))
	_check_badges(screen._pins, places, label)
	var themes: Array[WorldTheme] = []
	for id in screen._tracks:
		themes.append(TrackPick.theme_of(id))
	_check_weather_signs(screen._pins, themes, label)
	_expect(not _any_overlap(rects, 0.0), "%s: no two city pins overlap" % label)


func _any_overlap(rects: Array[Rect2], gap: float) -> bool:
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].grow(gap / 2.0 - 0.5).intersects(rects[j].grow(gap / 2.0 - 0.5)):
				return true
	return false


func _new_menu(vp: SubViewport) -> Menu:
	var menu := Menu.new()
	vp.add_child(menu)
	return menu


func _key(code: Key, pressed: bool = true) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	return e


func _pad(button: JoyButton, device: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = device
	e.pressed = true
	return e


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		_failures += 1
