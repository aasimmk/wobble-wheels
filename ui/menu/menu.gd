class_name Menu
extends Node
## The game's front end and main scene: a live 3D view of a track behind a
## stack of picture-only pages. What to race comes first, then where:
## Title → (two players: join) → Drive or Fly → racer kind (car or monster
## truck; wings or jetpack; player 1, for the whole race) → racer pick for
## each player → Nature or City → world tile or city pin (→ track tile when
## a world has several) → race. A monster truck race goes from the racer
## pick straight to the arena tiles: trucks race only in arenas (arena plan,
## A2). Settings open from the title. Works with a gamepad alone, a keyboard
## alone or a mouse.
##
## Seconds a tile must stay in focus before the backdrop loads its track.
const PREVIEW_DELAY := 0.35

## Developer switches that ask for a track or a race (see DevTools) skip the
## menus and go straight to the race scene.

var backdrop: MenuBackdrop
## Tests set this so a picked track is stored without leaving the menu.
var hold_race := false
var ui: Control
var _stack: Array[MenuScreen] = []
## Page changes wipe across in the game's colours (visual polish V5).
var _wipe: ScreenWipe
var _preview_id := ""
var _preview_timer: SceneTreeTimer


func _ready() -> void:
	if DevTools.args.has("track") or DevTools.args.has("race"):
		get_tree().change_scene_to_file.call_deferred(Game.RACE_SCENE)
		return
	get_tree().paused = false
	Game.mode = Game.Mode.RACE
	Music.play_theme(&"menu")
	# New Surprise weather each time the menu opens (weather and laps plan).
	WeatherDef.reroll()
	if DevTools.args.has("backdrop"):
		Game.track_id = DevTools.args["backdrop"]
	backdrop = MenuBackdrop.new()
	backdrop.name = "Backdrop"
	add_child(backdrop)
	# First launch: time the live backdrop for a few seconds and save the
	# quality preset that suits this computer (phase V6).
	if Settings.get_value(&"game/quality") == "" and DisplayServer.get_name() != "headless" \
			and not DevTools.args.has("benchmark"):
		var bench := QualityBenchmark.new()
		bench.name = "QualityBenchmark"
		add_child(bench)
	var layer := CanvasLayer.new()
	layer.name = "Ui"
	add_child(layer)
	ui = Control.new()
	ui.name = "Root"
	ui.theme = UiTheme.get_theme()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	_wipe = ScreenWipe.new()
	_wipe.name = "PageWipe"
	_wipe.layer = layer.layer + 1
	add_child(_wipe)
	push(TitleScreen.new())
	_open_dev_page(DevTools.args.get("page", ""))


## Open a page on top of the current one.
func push(screen: MenuScreen) -> void:
	var old := current()
	screen.menu = self
	_stack.append(screen)
	ui.add_child(screen)
	if old:
		_wipe_to(old, screen, 1.0, false)
	screen.on_enter()


## The first page of the racer pick (racers plan, A5): Drive or Fly.
func open_racer_pick() -> void:
	push(ModeScreen.new())


## Every player has picked a racer: open the first page of the track pick.
## Monster trucks race only in arenas, so a truck race opens the arena tiles;
## any other kind opens Nature or City (content plan A7).
func open_track_pick() -> void:
	if Game.race_kind == RacerKind.TRUCK:
		push(ArenaScreen.new())
	else:
		push(GroupScreen.new())


## A track (or an arena) was picked: remember it and start the race.
func pick_track(id: String) -> void:
	Game.track_id = id
	backdrop_preview_now(id)
	if not hold_race:
		ScreenWipe.change_scene(get_tree(), Game.start_race)


## Show track `id` behind the menu once focus has rested on it for a moment,
## so sweeping across a row of tiles doesn't load every track.
func preview(id: String) -> void:
	_preview_id = id
	_preview_timer = get_tree().create_timer(PREVIEW_DELAY)
	var timer := _preview_timer
	await timer.timeout
	if not is_inside_tree() or timer != _preview_timer or _preview_id != id:
		return
	backdrop_preview_now(id)


func backdrop_preview_now(id: String) -> void:
	_preview_id = id
	if backdrop:
		backdrop.track_id = id


## Close the current page and return to the one under it.
func back() -> void:
	if _stack.size() <= 1:
		return
	var top: MenuScreen = _stack.pop_back()
	var under := _stack[-1]
	under.visible = true
	_wipe_to(top, under, -1.0, true)
	under.on_enter()
	Sfx.play_ui(&"ui_back")


## --page=join|modes|kinds|cars|groups|worlds|cities|arenas|track|settings
## opens that page on start (for screenshots); --mode=drive|fly picks the
## kinds page's category; --kind=truck|flyer|jetpack|car filters the cars
## page to that kind;
## with settings, --tab=N picks the settings page (0 Sound, 1 Race,
## 2 Players, 3 Grown-ups, 4 Keys).
func _open_dev_page(page: String) -> void:
	match page:
		"join":
			Game.player_count = 2
			push(JoinScreen.new())
		"groups":
			push(GroupScreen.new())
		"worlds":
			push(WorldScreen.new())
		"cities":
			push(CityMapScreen.new())
		"arenas":
			push(ArenaScreen.new())
		"track":
			push(TrackScreen.new())
		"modes":
			push(ModeScreen.new())
		"kinds":
			var kinds := KindScreen.new()
			kinds.mode = RacerKind.FLY if DevTools.args.get("mode", "") == "fly" else RacerKind.DRIVE
			push(kinds)
		"cars":
			var cars := CarScreen.new()
			cars.kind = StringName(DevTools.args.get("kind", ""))
			push(cars)
		"settings":
			var settings := SettingsScreen.new()
			push(settings)
			if DevTools.args.has("tab"):
				settings.show_page(int(DevTools.args["tab"]))


func current() -> MenuScreen:
	return _stack[-1] if not _stack.is_empty() else null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not _stack.is_empty():
		if not _stack[-1].on_back():
			back()
		get_viewport().set_input_as_handled()


## Wipe from page `from` to page `to`, sweeping right for forward and left
## for back. The new page is live at once (focus, input) but drawn only once
## the bands cover the screen; the old page stays drawn under the bands, with
## focus and mouse turned off, until then. `free_from` frees the old page.
func _wipe_to(from: MenuScreen, to: MenuScreen, direction: float, free_from: bool) -> void:
	from.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	from.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	to.modulate.a = 0.0
	_wipe.play(func() -> void:
		if is_instance_valid(to):
			to.modulate.a = 1.0
		if not is_instance_valid(from):
			return
		if free_from:
			from.queue_free()
		else:
			from.visible = false
			from.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
			from.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED, direction)
