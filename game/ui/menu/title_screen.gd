class_name TitleScreen
extends MenuScreen
## First page: the game's name with a car, and big picture buttons for one
## player and two players. A gear in the corner opens settings.

var _solo: BigButton


func _ready() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 36)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	var logo := HBoxContainer.new()
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(logo)
	logo.add_child(Icon.make(&"car", 120, UiTheme.PLAYER_COLORS[0]))
	var title := Label.new()
	title.text = "Wobble Wheels"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_constant_override("outline_size", 22)
	logo.add_child(title)
	logo.add_child(Icon.make(&"flag", 110))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	column.add_child(row)
	_solo = _tile(&"one_player", UiTheme.PLAYER_COLORS[0])
	_solo.pressed.connect(_on_players.bind(1))
	row.add_child(_solo)
	var duo := _tile(&"two_players", UiTheme.PLAYER_COLORS[1])
	duo.pressed.connect(_on_players.bind(2))
	row.add_child(duo)

	var gear := BigButton.new()
	gear.icon_kind = &"gear"
	gear.custom_minimum_size = Vector2(110, 110)
	gear.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	gear.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	gear.grow_vertical = Control.GROW_DIRECTION_BEGIN
	gear.offset_right = -24
	gear.offset_bottom = -24
	gear.pressed.connect(func() -> void: menu.push(SettingsScreen.new()))
	add_child(gear)


func default_focus() -> Control:
	return _solo


func _tile(kind: StringName, color: Color) -> BigButton:
	var tile := BigButton.new()
	tile.icon_kind = kind
	tile.tile_color = color
	tile.custom_minimum_size = Vector2(260, 260)
	return tile


func _on_players(count: int) -> void:
	Sfx.play_ui(&"ui_select")
	Game.player_count = count
	if count == 1:
		menu.open_racer_pick()
	else:
		menu.push(JoinScreen.new())
