class_name SettingsScreen
extends MenuScreen
## Settings (audio and settings plan, S3, C1 and C3), built in code. A row of
## picture tabs beside the back button picks a page, each with one job:
##   Sound     music, sound effects, mute in the background
##   Race      laps, computer cars, computer skill, race speed
##   Players   per player: easy drive, steering help, rumble, and the skin
##             tone of character racers on the player's head tile;
##             split-screen layout
##   Grown-ups graphics, window, calm screen, update check, unlock all cars,
##             reset everything (settings and the star bank)
##   Keys      stick dead zone, reset keys, key and button rebinding
## Grown-ups and Keys sit behind a 2-second hold on their tab so a child
## can't wander in by accident; after one hold both open with a tap until
## the screen closes.
##
## Every row starts with a picture and a short plain name, so a child can go
## by the pictures and a grown-up can read what each row does. Picture-only
## option tiles carry a small caption too.
##
## Every control applies its setting at once through Settings.set_value();
## the file is written when the screen leaves the tree. All rows redraw from
## Settings whenever any setting changes, so a reset or a rebind shows up
## everywhere straight away.
##
## Works from the title menu (Menu stack) and from the pause menu (menu is
## null; going back emits `closed`).

const SOUND := 0
const RACE := 1
const PLAYERS := 2
const GROWN_UPS := 3
const KEYS := 4
const TAB_ICONS: Array[StringName] = [&"speaker", &"flag", &"two_players", &"lock", &"keyboard"]
const TAB_NAMES: Array[String] = ["Sound", "Race", "Players", "Grown-ups", "Keys"]
const TAB_COLORS: Array[Color] = [Color("2a9d8f"), Color("f4a261"), Color("457b9d"), Color("6c757d"), Color("5e6472")]
const TAB_SIZE := Vector2(170, 110)
const HOLD_SECONDS := 2.0
## Side of a choice or toggle tile.
const TILE := 100.0
## Width of a tile that carries a caption under its picture.
const CAPTION_TILE := 120.0
const CAPTION_SIZE := 20
## Picture and name at the start of each row.
const ROW_ICON := 72.0
const NAME_WIDTH := 240.0
const NAME_SIZE := 30
const HINT_SIZE := 22
const TOGGLE_ON := Color("2a9d8f")
const TOGGLE_OFF := Color("8d5a5a")
## A stick or trigger must pass this to count as a rebind.
const LISTEN_AXIS := 0.6
## Binding buttons: keyboard columns, and the wider gamepad column.
const BIND_SIZE := Vector2(190, 56)
const BIND_PAD_WIDTH := 230.0
## First column of the binding grid: the action's picture and name.
const BIND_ACTION_WIDTH := 130.0
const ACTION_ICONS := {
	"accelerate": &"arrow_up", "brake": &"arrow_down", "left": &"arrow_left",
	"right": &"arrow_right", "reset": &"reset",
}
const ACTION_NAMES := {
	"accelerate": "Go", "brake": "Brake", "left": "Left", "right": "Right", "reset": "Reset",
}
const LAYOUT_NAMES := {
	"keyboard_left": "Left keys", "keyboard_right": "Right keys", "gamepad": "Gamepad",
}

var _back: BigButton
var _tabs: Array[BigButton] = []
var _pages: Array[Control] = []
## Per page, the controls in its top row (their up-neighbour is the tab).
var _page_tops: Array[Array] = []
var _current := -1
## Re-read Settings into every row.
var _refreshers: Array[Callable] = []
## The name label at the start of every settings row, page by page.
var _row_names: Array[Array] = []
## The Settings keys each page has a control for.
var _page_keys: Array[Array] = []
## Grown-ups and Keys open with a tap once either was held.
var _unlocked := false

var _listen_button: Button
var _listen_layout := ""
var _listen_action := ""
var _listen_tween: Tween
## The gamepad whose button names the Keys page shows: the last one pressed
## while this screen was up, or -1 for the first connected.
var _pad_device := -1


func _ready() -> void:
	theme = UiTheme.get_theme()
	_back = make_back_button()
	add_child(_back)
	_build_tabs()

	var area := Control.new()
	area.name = "Pages"
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.offset_left = 24
	area.offset_right = -24
	area.offset_top = 150
	area.offset_bottom = -16
	add_child(area)
	for build: Callable in [_build_sound, _build_race, _build_players, _build_grown_ups, _build_keys]:
		var tops: Array[Control] = []
		_row_names.append([])
		_page_keys.append([])
		var content: Control = build.call(tops)
		var centre := CenterContainer.new()
		centre.name = TAB_NAMES[_pages.size()].replace("-", "")
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(content)
		centre.add_child(panel)
		area.add_child(centre)
		_pages.append(centre)
		_page_tops.append(tops)

	_refresh_all()
	Settings.changed.connect(_on_setting_changed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	tree_exiting.connect(_on_tree_exiting)
	_select_page(SOUND)


func default_focus() -> Control:
	return _tabs[_current] if _current >= 0 else _tabs[0]


## Number of pages (tabs), the gated ones included.
func page_count() -> int:
	return _pages.size()


## Show page `index` (SOUND, RACE, PLAYERS, GROWN_UPS or KEYS). Code may
## open a gated page directly; players have to hold its tile.
func show_page(index: int) -> void:
	_select_page(index)
	if not is_inside_tree():
		return
	# Focus follows to this page's tab unless it is already on the page.
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not owner.is_visible_in_tree() or owner in _tabs:
		_tabs[_current].grab_focus.call_deferred()


## The page on show (see show_page()).
func current_page() -> int:
	return _current


## The name labels of the settings rows on page `index`.
func row_names(index: int) -> Array[Label]:
	var out: Array[Label] = []
	for label: Label in _row_names[index]:
		out.append(label)
	return out


## The Settings keys page `index` has a control for.
func keys_on_page(index: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for key: StringName in _page_keys[index]:
		out.append(key)
	return out


## The tab tiles, in page order.
func tabs() -> Array[BigButton]:
	return _tabs.duplicate()


func on_back() -> bool:
	if _listen_button:
		_stop_listen()
		return true
	return false


# --- tabs --------------------------------------------------------------------

func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.name = "Tabs"
	row.add_theme_constant_override("separation", 14)
	row.position = Vector2(162, 24)
	add_child(row)
	for i in TAB_ICONS.size():
		var gated := i == GROWN_UPS or i == KEYS
		var tab: BigButton = HoldTile.new() if gated else BigButton.new()
		tab.icon_kind = TAB_ICONS[i]
		tab.tile_color = TAB_COLORS[i]
		tab.caption = TAB_NAMES[i]
		tab.caption_size = 22
		tab.custom_minimum_size = TAB_SIZE
		row.add_child(tab)
		_wire_focus_sound(tab)
		if tab is HoldTile:
			var hold := tab as HoldTile
			hold.held.connect(_on_gated_held.bind(i))
		else:
			tab.pressed.connect(_on_tab_pressed.bind(i))
		_tabs.append(tab)


func _on_tab_pressed(index: int) -> void:
	Sfx.play_ui(&"ui_select")
	show_page(index)


func _on_gated_held(index: int) -> void:
	Sfx.play_ui(&"ui_select")
	if not _unlocked:
		_unlocked = true
		for tab in _tabs:
			if tab is HoldTile:
				(tab as HoldTile).instant = true
	show_page(index)


func _select_page(index: int) -> void:
	index = clampi(index, 0, _pages.size() - 1)
	if _listen_button:
		_stop_listen()
	_current = index
	for i in _pages.size():
		_pages[i].visible = i == index
		_tabs[i].selected = i == index
	# Down from any tab (or the back button) lands on the page's first row;
	# up from that row returns to this page's tab.
	var tops: Array = _page_tops[index]
	var first: Control = tops[0]
	for tab in _tabs:
		tab.focus_neighbor_bottom = tab.get_path_to(first)
	_back.focus_neighbor_bottom = _back.get_path_to(first)
	for c: Control in tops:
		c.focus_neighbor_top = c.get_path_to(_tabs[index])


# --- pages -------------------------------------------------------------------

func _build_sound(tops: Array[Control]) -> Control:
	var page := _column(24)
	var width := 330.0
	var music := _row(page, &"music", "Music", width)
	tops.append(_slider(music, &"sound/music_volume", 0.0, 1.0, 0.05, 480.0))
	var effects := _row(page, &"speaker", "Sound effects", width)
	_slider(effects, &"sound/effects_volume", 0.0, 1.0, 0.05, 480.0)
	var mute := _row(page, &"speaker_off", "Mute in background", width)
	_toggle(mute, &"sound/mute_in_background")
	return page


func _build_race(tops: Array[Control]) -> Control:
	var page := _column(18)
	var laps := _row(page, &"laps", "Laps")
	var lap_values: Array = []
	for n: int in Settings.DEFAULTS.lap_choices:
		lap_values.append(n)
	tops.append_array(_number_choices(laps, &"game/laps", lap_values))

	var ai := _row(page, &"ai_count", "Computer cars")
	var ai_values: Array = []
	for n in Game.MAX_AI + 1:
		ai_values.append(n)
	_number_choices(ai, &"game/ai_count", ai_values)

	var skill := _row(page, &"robot", "Computer skill")
	_choices(skill, &"game/opponent_speed", [0, 1, 2], [&"snail", &"car", &"rocket"],
		["Slow", "Normal", "Fast"])

	# Every car's speed, players and computer cars alike. Slow suits the
	# youngest drivers; Normal is the speed the tracks were built for.
	var speed := _row(page, &"rocket", "Race speed")
	_choices(speed, &"game/race_speed", [0, 1, 2], [&"snail", &"car", &"rocket"],
		["Slow", "Normal", "Fast"])
	return page


## A table: one row per setting, one column per player.
func _build_players(tops: Array[Control]) -> Control:
	var grid := GridContainer.new()
	grid.columns = 1 + Settings.PLAYERS
	grid.add_theme_constant_override("h_separation", 36)
	grid.add_theme_constant_override("v_separation", 6)
	grid.add_child(Control.new())
	for slot in Settings.PLAYERS:
		var head := HBoxContainer.new()
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		head.add_theme_constant_override("separation", 10)
		# The player's face in their colour: each press tries the next skin
		# tone for their character racers (racers plan, A5).
		tops.append(_skin_tone(head, Settings.player_key(slot, &"skin_tone"), UiTheme.PLAYER_COLORS[slot]))
		var name_label := Label.new()
		name_label.text = "Player %d" % (slot + 1)
		name_label.add_theme_font_size_override("font_size", NAME_SIZE)
		name_label.add_theme_color_override("font_color", UiTheme.PLAYER_COLORS[slot].lightened(0.45))
		head.add_child(name_label)
		# Their character racers' suit and helmet (racers plan, phase 3).
		tops.append(_outfit(head, Settings.player_key(slot, &"outfit"), UiTheme.PLAYER_COLORS[slot]))
		grid.add_child(head)

	# Left and right walk the header tiles in order (face, outfit, face,
	# outfit), past the names between them.
	for i in tops.size() - 1:
		tops[i].focus_neighbor_right = tops[i].get_path_to(tops[i + 1])
		tops[i + 1].focus_neighbor_left = tops[i + 1].get_path_to(tops[i])

	_player_row(grid, &"auto_go", "Easy drive", func(cell: HBoxContainer, slot: int) -> void:
		_toggle(cell, Settings.player_key(slot, &"easy_drive")))
	_player_row(grid, &"steering", "Steering help", func(cell: HBoxContainer, slot: int) -> void:
		_choices(cell, Settings.player_key(slot, &"steering_help"), [0, 1, 2],
			[&"quality_low", &"quality_medium", &"quality_high"], ["Low", "Medium", "High"]))
	_player_row(grid, &"rumble", "Rumble", func(cell: HBoxContainer, slot: int) -> void:
		_choices(cell, Settings.player_key(slot, &"rumble"), [0, 1, 2],
			[&"rumble_off", &"rumble", &"rumble_strong"], ["Off", "Gentle", "Strong"]))
	# How the screen splits for two players, under the per-player table.
	var page := _column(6)
	page.add_child(grid)
	var split := _row(page, &"two_players", "Split screen")
	_choices(split, &"game/split_vertical", [false, true], [&"split_horizontal", &"split_vertical"],
		["Top/bottom", "Left/right"], 170.0)
	return page


## One row of the players table: the setting's name, then `fill` builds each
## player's cell.
func _player_row(grid: GridContainer, icon_kind: StringName, text: String, fill: Callable) -> void:
	grid.add_child(_head(icon_kind, text))
	for slot in Settings.PLAYERS:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 10)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.custom_minimum_size.x = 3.0 * CAPTION_TILE + 20.0
		grid.add_child(cell)
		fill.call(cell, slot)


func _build_grown_ups(tops: Array[Control]) -> Control:
	var page := _column(18)
	# Graphics quality (phase V6). An empty saved value means the first-launch
	# benchmark hasn't picked yet; High is shown meanwhile, as Quality uses it.
	var width := 280.0
	var quality := _row(page, &"quality_high", "Graphics", width)
	var quality_tiles := _choices(quality, &"game/quality", ["low", "medium", "high"],
		[&"quality_low", &"quality_medium", &"quality_high"], ["Low", "Medium", "High"])
	tops.append_array(quality_tiles)
	_refreshers.append(func() -> void:
		for i in quality_tiles.size():
			(quality_tiles[i] as BigButton).selected = Quality.LEVELS[i] == Quality.level())
	# Rain and snow (weather and laps plan) at the end of the Graphics row, as
	# Updates ends the Window row, so the page keeps four rows: one tile that
	# steps through a clear sky, a surprise each visit to the menu, and every
	# race on a world that has weather.
	var gap_w := Control.new()
	gap_w.custom_minimum_size.x = 26
	quality.add_child(gap_w)
	quality.add_child(_head(&"weather", "Weather", 130.0))
	_cycle(quality, &"game/weather", [WeatherDef.Mode.OFF, WeatherDef.Mode.SURPRISE, WeatherDef.Mode.ALWAYS],
		[&"sun", &"weather_surprise", &"weather"], ["Off", "Surprise", "Always"])

	var window := _row(page, &"monitor", "Window", width)
	_choices(window, &"system/window_mode", [0, 1, 2], [&"monitor", &"window", &"fullscreen"],
		["Auto", "Window", "Full"])
	# Check updates sits at the end of the Window row, so the page keeps four
	# rows and fits without scrolling at 720 px tall.
	var gap0 := Control.new()
	gap0.custom_minimum_size.x = 26
	window.add_child(gap0)
	window.add_child(_head(&"update", "Updates", 130.0))
	_toggle(window, &"system/check_updates")

	# Two on/off rows side by side. Beside Calm screen, the split-screen
	# catch-up (review G2): its picture is a car behind another with speed
	# lines, and the tile is the usual on/off tick.
	var toggles := _row(page, &"sun", "Calm screen", width)
	_toggle(toggles, &"game/calm_screen")
	var gap := Control.new()
	gap.custom_minimum_size.x = 26
	toggles.add_child(gap)
	# Wide names, so this tile and Unlock all cars' line up under Updates'.
	toggles.add_child(_head(&"catch_up", "Help the one behind", 418.0))
	_toggle(toggles, &"game/catch_up")

	var resets := _row(page, &"trash", "Reset everything", width)
	var reset_all := HoldTile.new()
	reset_all.icon_kind = &"trash"
	reset_all.caption = "Hold"
	reset_all.caption_size = CAPTION_SIZE
	reset_all.tile_color = Color("c0392b")
	reset_all.custom_minimum_size = Vector2(CAPTION_TILE, TILE)
	resets.add_child(reset_all)
	_wire_focus_sound(reset_all)
	reset_all.held.connect(func() -> void:
		Sfx.play_ui(&"ui_select")
		reset_everything())
	# Beside it, as with the two toggles above, so the page needs no scroll.
	var gap2 := Control.new()
	gap2.custom_minimum_size.x = 26
	resets.add_child(gap2)
	resets.add_child(_head(&"lock_open", "Unlock all cars", 398.0))
	_toggle(resets, &"game/unlock_all_cars")
	return page


## Grown-ups "Reset everything": every setting back to its factory value,
## the star bank emptied, so locked cars lock again, and the trophies cleared.
func reset_everything() -> void:
	Settings.reset_all()
	StarBank.reset()
	Trophies.reset()


func _build_keys(tops: Array[Control]) -> Control:
	var page := HBoxContainer.new()
	page.add_theme_constant_override("separation", 20)
	var info := _column(14)
	page.add_child(info)
	info.add_child(_head(&"keyboard", "Rebind keys", 250.0))
	var hint := Label.new()
	hint.text = "Pick a box, then press the new key or button. Esc cancels."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = ROW_ICON + 12.0 + 250.0
	hint.add_theme_font_size_override("font_size", HINT_SIZE)
	info.add_child(hint)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(spacer)
	# The dead zone slider sits under its name: the binding grid takes the width.
	info.add_child(_head(&"gamepad", "Stick dead zone", 250.0))
	var deadzone := _slider(info, &"controls/deadzone", 0.1, 0.4, 0.01, 300.0)
	tops.append(deadzone)
	var resets := _row(info, &"reset", "Reset keys", 175.0)
	var reset_controls := _tile(resets, &"reset", UiTheme.BUTTON)
	reset_controls.caption = "Reset"
	reset_controls.caption_size = CAPTION_SIZE
	reset_controls.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_select")
		Settings.reset_controls())

	var scroll := ScrollContainer.new()
	scroll.name = "Bindings"
	scroll.focus_mode = Control.FOCUS_NONE
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 458)
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var layouts: Array[String] = []
	layouts.append_array(Settings.KEYBOARDS)
	layouts.append("gamepad")
	grid.add_child(Control.new())
	for layout in layouts:
		grid.add_child(_layout_header(layout))
	for action_name in InputRouter.ACTIONS:
		grid.add_child(_action_head(action_name))
		for layout in layouts:
			var button := _binding_button(layout, action_name)
			grid.add_child(button)
			if action_name == InputRouter.ACTIONS[0]:
				tops.append(button)
	# Wide enough for the whole grid plus a scrollbar, so it only scrolls down.
	scroll.custom_minimum_size.x = BIND_ACTION_WIDTH + 2.0 * BIND_SIZE.x + BIND_PAD_WIDTH + 30.0 + 16.0
	return page


# --- building blocks ---------------------------------------------------------

func _column(separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


## A row in `parent` that starts with a picture and a short name of what it
## sets.
func _row(parent: Control, icon_kind: StringName, text: String, name_width: float = NAME_WIDTH) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	row.add_child(_head(icon_kind, text, name_width))
	return row


## The picture and name that start a settings row. The name is recorded for
## row_names(). Names on one page share `name_width`, so the controls after
## them line up.
func _head(icon_kind: StringName, text: String, name_width: float = NAME_WIDTH) -> HBoxContainer:
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 12)
	var icon := Icon.make(icon_kind, ROW_ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)
	var label := Label.new()
	label.name = "Name"
	label.text = text
	label.custom_minimum_size.x = name_width
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	label.add_theme_font_size_override("font_size", NAME_SIZE)
	head.add_child(label)
	_row_names[_row_names.size() - 1].append(label)
	return head


func _tile(row: HBoxContainer, icon_kind: StringName, color: Color = Color(0, 0, 0, 0)) -> BigButton:
	var tile := BigButton.new()
	tile.icon_kind = icon_kind
	tile.tile_color = color
	tile.custom_minimum_size = Vector2(TILE, TILE)
	row.add_child(tile)
	_wire_focus_sound(tile)
	return tile


## Big text in place of a tile's picture (digits for counts).
func _tile_text(tile: BigButton, text: String, font_size: int) -> void:
	tile.icon_kind = &""
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(label)


## One tile per value, each a picture with a small caption under it; the
## current one wears the yellow ring.
func _choices(row: HBoxContainer, key: StringName, values: Array, kinds: Array[StringName],
		captions: Array[String], width: float = CAPTION_TILE) -> Array[Control]:
	var tiles: Array[Control] = []
	for i in values.size():
		var tile := _tile(row, kinds[i])
		tile.caption = captions[i]
		tile.caption_size = CAPTION_SIZE
		tile.custom_minimum_size.x = width
		_bind_choice(tile, key, values[i])
		tiles.append(tile)
	return tiles


## One tile per value showing the value itself as a big number.
func _number_choices(row: HBoxContainer, key: StringName, values: Array) -> Array[Control]:
	var tiles: Array[Control] = []
	for value: Variant in values:
		var tile := _tile(row, &"")
		_tile_text(tile, str(value), 56)
		_bind_choice(tile, key, value)
		tiles.append(tile)
	return tiles


func _bind_choice(tile: BigButton, key: StringName, value: Variant) -> void:
	_shows(key)
	tile.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_select")
		Settings.set_value(key, value))
	_refreshers.append(func() -> void:
		tile.selected = Settings.get_value(key) == value)


## Skin tone of a player's character racers (racers plan, A5): one tile in
## the player's colour showing a face in the current tone; each press moves
## to the next tone. It heads the player's column on the Players page.
func _skin_tone(row: HBoxContainer, key: StringName, color: Color) -> BigButton:
	_shows(key)
	var tile := _tile(row, &"person", color)
	tile.custom_minimum_size = Vector2(96, 96)
	tile.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_select")
		Settings.set_value(key, (int(Settings.get_value(key)) + 1) % Settings.SKIN_TONE_COUNT))
	_refreshers.append(func() -> void:
		tile.icon_color = CharacterModel.SKIN_TONES[int(Settings.get_value(key))])
	return tile


## Outfit of a player's character racers (racers plan, phase 3): one tile
## showing the suit in the player's colour, plain or with the white helmet
## and yoke; each press moves to the next outfit. It sits after the name.
func _outfit(row: HBoxContainer, key: StringName, color: Color) -> BigButton:
	_shows(key)
	var tile := _tile(row, &"outfit", Color(0.11, 0.14, 0.24, 0.85))
	tile.icon_color = color
	tile.custom_minimum_size = Vector2(96, 96)
	tile.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_select")
		Settings.set_value(key, (int(Settings.get_value(key)) + 1) % Settings.OUTFIT_COUNT))
	_refreshers.append(func() -> void:
		tile.icon_kind = &"outfit_alt" if int(Settings.get_value(key)) == 1 else &"outfit")
	return tile


## A tile that flips a bool setting: green with a tick, or red with a cross.
func _toggle(row: HBoxContainer, key: StringName) -> BigButton:
	_shows(key)
	var tile := _tile(row, &"check")
	tile.caption_size = CAPTION_SIZE
	tile.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_toggle")
		var on: bool = Settings.get_value(key)
		Settings.set_value(key, not on))
	_refreshers.append(func() -> void:
		var on: bool = Settings.get_value(key)
		tile.icon_kind = &"check" if on else &"cross"
		tile.caption = "On" if on else "Off"
		tile.tile_color = TOGGLE_ON if on else TOGGLE_OFF)
	return tile


## One tile showing the setting's current value as a picture and a word;
## each press moves to the next value, wrapping round.
func _cycle(row: HBoxContainer, key: StringName, values: Array, kinds: Array[StringName],
		captions: Array[String]) -> BigButton:
	_shows(key)
	var tile := _tile(row, kinds[0])
	tile.caption_size = CAPTION_SIZE
	tile.custom_minimum_size.x = CAPTION_TILE
	tile.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_select")
		var i := values.find(Settings.get_value(key))
		Settings.set_value(key, values[(i + 1) % values.size()]))
	_refreshers.append(func() -> void:
		var i := maxi(values.find(Settings.get_value(key)), 0)
		tile.icon_kind = kinds[i]
		tile.caption = captions[i])
	return tile


## A fat slider; left and right move it a step, and it applies at once.
func _slider(row: BoxContainer, key: StringName, low: float, high: float, step: float, width: float) -> HSlider:
	_shows(key)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.custom_minimum_size = Vector2(width, 56)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.scrollable = false
	row.add_child(slider)
	_wire_focus_sound(slider)
	slider.value_changed.connect(func(v: float) -> void:
		Sfx.play_ui(&"slider_tick")
		Settings.set_value(key, v))
	_refreshers.append(func() -> void:
		var v: float = Settings.get_value(key)
		slider.set_value_no_signal(v))
	return slider


## Note that the page being built has a control for `key`.
func _shows(key: StringName) -> void:
	var keys: Array = _page_keys[_page_keys.size() - 1]
	if not keys.has(key):
		keys.append(key)


func _wire_focus_sound(c: Control) -> void:
	c.focus_entered.connect(Sfx.play_ui.bind(&"ui_move"))


func _refresh_all() -> void:
	for refresh in _refreshers:
		refresh.call()


func _on_setting_changed(_key: StringName) -> void:
	_refresh_all()


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	_refresh_all()


## Button names follow the pad being used, should two different ones be in.
func _note_pad(event: InputEvent) -> void:
	var pressed := event is InputEventJoypadButton and event.is_pressed()
	if event is InputEventJoypadMotion:
		pressed = absf((event as InputEventJoypadMotion).axis_value) > LISTEN_AXIS
	if pressed and event.device != _pad_device:
		_pad_device = event.device
		_refresh_all()


func _on_tree_exiting() -> void:
	if _listen_button:
		_stop_listen()
	Settings.save()


# --- rebinding (Keys page) ---------------------------------------------------

## Column header: a keyboard with an arrow for its half, or a gamepad, and
## its name.
func _layout_header(layout: String) -> Control:
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.custom_minimum_size = Vector2(BIND_PAD_WIDTH if layout == "gamepad" else BIND_SIZE.x, 48)
	if layout == "gamepad":
		box.add_child(Icon.make(&"gamepad", 44))
	else:
		box.add_child(Icon.make(&"keyboard", 44))
		box.add_child(Icon.make(&"arrow_left" if layout == "keyboard_left" else &"arrow_right", 26))
	box.add_child(_small_label(LAYOUT_NAMES[layout]))
	return box


## Row header: the action's picture and name.
func _action_head(action_name: String) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = BIND_ACTION_WIDTH
	var icon := Icon.make(ACTION_ICONS[action_name], 48)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	box.add_child(_small_label(ACTION_NAMES[action_name]))
	return box


func _small_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	label.add_theme_font_size_override("font_size", HINT_SIZE)
	return label


func _binding_button(layout: String, action_name: String) -> Button:
	_shows(StringName("controls/" + layout))
	var button := Button.new()
	button.name = "%s_%s" % [layout, action_name]
	button.custom_minimum_size = BIND_SIZE
	if layout == "gamepad":
		button.custom_minimum_size.x = BIND_PAD_WIDTH
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 20)
	var hand := Icon.make(&"hold", 52)
	hand.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	hand.visible = false
	hand.name = "Hand"
	button.add_child(hand)
	_wire_focus_sound(button)
	button.pressed.connect(_start_listen.bind(button, layout, action_name))
	_refreshers.append(func() -> void:
		var text := _binding_text(layout, action_name)
		button.tooltip_text = text
		if button != _listen_button:
			button.text = text)
	return button


func _binding_text(layout: String, action_name: String) -> String:
	var parts: PackedStringArray = []
	if layout == "gamepad":
		var style := PadStyle.for_device(_pad_device)
		for b: Array in InputRouter.gamepad_layout()[action_name]:
			parts.append(PadStyle.binding_name(style, b))
	else:
		for key: int in InputRouter.keyboard_layout(layout)[action_name]:
			parts.append(_key_name(key as Key))
	return " ".join(parts)


static func _key_name(physical: Key) -> String:
	# The key's label on this keyboard's layout (AZERTY shows Z for W's spot).
	var shown := physical
	if DisplayServer.get_name() != "headless":
		shown = DisplayServer.keyboard_get_keycode_from_physical(physical)
	var text := OS.get_keycode_string(shown if shown != KEY_NONE else physical)
	return text if text != "" else "?"


func _start_listen(button: Button, layout: String, action_name: String) -> void:
	if _listen_button:
		_stop_listen()
	Sfx.play_ui(&"ui_select")
	_listen_button = button
	_listen_layout = layout
	_listen_action = action_name
	button.text = ""
	var hand := button.get_node("Hand") as Icon
	hand.visible = true
	hand.modulate = Color.WHITE
	_listen_tween = hand.create_tween().set_loops()
	_listen_tween.tween_property(hand, "modulate:a", 0.35, 0.4)
	_listen_tween.tween_property(hand, "modulate:a", 1.0, 0.4)


func _stop_listen() -> void:
	if _listen_tween:
		_listen_tween.kill()
		_listen_tween = null
	var button := _listen_button
	_listen_button = null
	if button and is_instance_valid(button):
		(button.get_node("Hand") as Icon).visible = false
		button.modulate = Color.WHITE
	_refresh_all()


## A refused key or button: flash the row red and keep listening.
func _refuse() -> void:
	Sfx.play_ui(&"ui_back")
	var button := _listen_button
	button.modulate = Color(1.0, 0.35, 0.35)
	var tween := button.create_tween()
	tween.tween_property(button, "modulate", Color.WHITE, 0.4)


func _accept() -> void:
	Sfx.play_ui(&"ui_select")
	_stop_listen()


## While listening, every input belongs to the rebind: nothing reaches the
## menus. Esc (or a mouse click) cancels.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	_note_pad(event)
	if _listen_button == null:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		if (event as InputEventMouseButton).pressed:
			_stop_listen()
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		var key := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if key == KEY_ESCAPE:
			Sfx.play_ui(&"ui_back")
			_stop_listen()
		elif _listen_layout != "gamepad":
			_try_key(key)
		return
	if _listen_layout != "gamepad":
		return
	if event is InputEventJoypadButton:
		var b := event as InputEventJoypadButton
		if b.pressed:
			_try_pad(["button", int(b.button_index), 0.0])
	elif event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if absf(m.axis_value) > LISTEN_AXIS:
			_try_pad(["axis", int(m.axis), signf(m.axis_value)])


func _try_key(key: Key) -> void:
	var current: Array = InputRouter.keyboard_layout(_listen_layout)[_listen_action]
	if InputRouter.rebind_key(_listen_layout, _listen_action, key) or current == [key]:
		_accept()
	else:
		_refuse()


func _try_pad(binding: Array) -> void:
	var already := false
	for b: Array in InputRouter.gamepad_layout()[_listen_action]:
		if b[0] == binding[0] and int(b[1]) == int(binding[1]) and signf(float(b[2])) == signf(float(binding[2])):
			already = true
	if InputRouter.rebind_pad(_listen_action, binding) or already:
		_accept()
	else:
		_refuse()


## A tile that acts only after being held down (mouse button, or accept on
## keyboard or gamepad) for `hold_seconds`, filling up from the bottom as it
## goes. A short tap shows a pulsing "hold" hand instead. With `instant`
## set, a plain press acts at once.
class HoldTile extends BigButton:
	signal held

	var hold_seconds := HOLD_SECONDS
	var instant := false
	var _held_for := -1.0
	var _fill: Panel
	var _rest_kind: StringName = &""
	var _hint: Tween

	func _ready() -> void:
		super()
		_fill = Panel.new()
		_fill.name = "Fill"
		_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(UiTheme.ACCENT, 0.8)
		box.set_corner_radius_all(22)
		_fill.add_theme_stylebox_override("panel", box)
		_fill.anchor_right = 1.0
		_fill.anchor_bottom = 1.0
		add_child(_fill)
		move_child(_fill, 0)
		_show_progress(0.0)
		pressed.connect(func() -> void:
			if instant:
				held.emit())
		button_down.connect(_on_down)
		button_up.connect(_on_up)
		focus_exited.connect(_cancel)
		set_process(false)

	## 0..1 while held, 0 otherwise.
	func progress() -> float:
		return clampf(_held_for / hold_seconds, 0.0, 1.0) if _held_for >= 0.0 else 0.0

	func _process(delta: float) -> void:
		_held_for += delta
		_show_progress(progress())
		if _held_for >= hold_seconds:
			_cancel()
			held.emit()

	func _on_down() -> void:
		if instant:
			return
		_held_for = 0.0
		set_process(true)

	func _on_up() -> void:
		if _held_for >= 0.0:
			_cancel()
			_show_hint()

	func _cancel() -> void:
		_held_for = -1.0
		set_process(false)
		_show_progress(0.0)

	func _show_progress(t: float) -> void:
		_fill.anchor_top = 1.0 - t
		_fill.offset_top = 0.0
		_fill.offset_bottom = 0.0
		_fill.visible = t > 0.0

	## A tap: swap the picture for a pressing hand and pulse it.
	func _show_hint() -> void:
		Sfx.play_ui(&"ui_move")
		if _hint:
			_hint.kill()
		else:
			_rest_kind = icon_kind
		icon_kind = &"hold"
		icon_color = UiTheme.ACCENT
		_hint = create_tween()
		for i in 3:
			_hint.tween_property(self, "icon_color", Color.WHITE, 0.2)
			_hint.tween_property(self, "icon_color", UiTheme.ACCENT, 0.2)
		_hint.tween_callback(_end_hint)

	func _end_hint() -> void:
		icon_kind = _rest_kind
		icon_color = Color.WHITE
		_hint = null
