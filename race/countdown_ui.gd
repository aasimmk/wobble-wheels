class_name CountdownUi
extends CanvasLayer
## Big 3-2-1-GO in the middle of the screen, with three start lights above it
## that turn on one by one and all go green at GO. Numbers only, no words, so
## non-readers follow it. Flashes stay well under three per second.

const LIGHT_OFF := Color(0.15, 0.15, 0.18)
const LIGHT_RED := Color("ff4d4d")
const LIGHT_GREEN := Color("3ddc84")

var _root: Control
var _number: Label
var _lights: Array[Panel] = []
var _pop_tween: Tween


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.theme = UiTheme.get_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	# Sit above the middle, so the number never hides the player's car.
	column.offset_top -= 140
	column.offset_bottom -= 140
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)

	var housing := PanelContainer.new()
	housing.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.PANEL, 28, 16))
	housing.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(housing)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	housing.add_child(row)
	for i in 3:
		var light := Panel.new()
		light.custom_minimum_size = Vector2(70, 70)
		light.add_theme_stylebox_override("panel", _light_style(LIGHT_OFF))
		row.add_child(light)
		_lights.append(light)

	_number = Label.new()
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.add_theme_font_size_override("font_size", UiTheme.HUGE_FONT_SIZE)
	_number.add_theme_constant_override("outline_size", 28)
	_number.custom_minimum_size = Vector2(420, 240)
	column.add_child(_number)
	_root.visible = false


## Follow a race's countdown.
func watch(race: RaceManager) -> void:
	race.countdown_tick.connect(_on_tick)


func _on_tick(number: int) -> void:
	_root.visible = true
	_root.modulate.a = 1.0
	if number > 0:
		_number.text = str(number)
		_number.add_theme_color_override("font_color", Color.WHITE)
		var lit := 3 - number
		for i in _lights.size():
			_lights[i].add_theme_stylebox_override("panel", _light_style(LIGHT_RED if i <= lit else LIGHT_OFF))
	else:
		_number.text = "GO!"
		_number.add_theme_color_override("font_color", LIGHT_GREEN)
		for light in _lights:
			light.add_theme_stylebox_override("panel", _light_style(LIGHT_GREEN))
	_pop()
	if number == 0:
		var fade := create_tween()
		fade.tween_interval(0.9)
		fade.tween_property(_root, "modulate:a", 0.0, 0.4)
		fade.tween_callback(func() -> void: _root.visible = false)


## The number lands big and springs back to size (offset transform, so the
## column never moves; the old tween is killed and the pop ends at rest).
func _pop() -> void:
	if _pop_tween:
		_pop_tween.kill()
	_number.offset_transform_enabled = true
	_number.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	_number.offset_transform_scale = Vector2.ONE * 1.6
	_pop_tween = create_tween()
	_pop_tween.tween_property(_number, "offset_transform_scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_callback(func() -> void: _number.offset_transform_scale = Vector2.ONE)


func _light_style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(35)
	box.set_border_width_all(5)
	box.border_color = Color(0.05, 0.05, 0.07)
	box.anti_aliasing = true
	return box
