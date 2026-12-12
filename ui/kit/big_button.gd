class_name BigButton
extends Button
## A chunky icon button for menus that need no reading: a big Icon with an
## optional small caption. It grows a little on hover or focus and squashes
## when pressed. Use Button's own `pressed` signal.
##
## `tile_color` (alpha above 0) replaces the theme's button colours with that
## colour (lighter on hover, darker when pressed). `selected` draws a thick
## accent border inside the tile, for groups of options.

const _HOVER_SCALE := 1.08
const _PRESS_SCALE := 0.92

@export var icon_kind: StringName = &"play":
	set(value):
		icon_kind = value
		_refresh()
@export var icon_color: Color = Color.WHITE:
	set(value):
		icon_color = value
		_refresh()
## Small text under the icon. Empty hides it.
@export var caption: String = "":
	set(value):
		caption = value
		_refresh()
## Font size of the caption.
@export var caption_size: int = 26:
	set(value):
		caption_size = value
		_refresh()
## Optional tile colour; leave the alpha at 0 to use the theme.
@export var tile_color: Color = Color(0, 0, 0, 0):
	set(value):
		tile_color = value
		_refresh()
@export var selected: bool = false:
	set(value):
		selected = value
		_refresh()

var _icon: Icon
var _label: Label
var _frame: Panel
var _tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(180, 180)
	focus_mode = Control.FOCUS_ALL
	text = ""


func _ready() -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	box.add_theme_constant_override("separation", 4)
	add_child(box)

	_icon = Icon.new()
	_icon.custom_minimum_size = Vector2(48, 48)
	_icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_icon)

	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 26)
	box.add_child(_label)

	_frame = Panel.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_corner_radius_all(20)
	ring.set_border_width_all(10)
	ring.border_color = UiTheme.ACCENT
	ring.anti_aliasing = true
	_frame.add_theme_stylebox_override("panel", ring)
	add_child(_frame)

	offset_transform_enabled = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	focus_entered.connect(_grow)
	focus_exited.connect(_shrink)
	mouse_entered.connect(_grow)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_squash)
	button_up.connect(_release)
	_refresh()


func _refresh() -> void:
	if not is_node_ready() or _icon == null:
		return
	_icon.visible = icon_kind != &""
	if _icon.visible:
		_icon.kind = icon_kind
	_icon.color = icon_color
	_label.text = caption
	_label.visible = caption != ""
	_label.add_theme_font_size_override("font_size", caption_size)
	# A captioned tile lets the picture shrink so both fit inside small tiles.
	_icon.custom_minimum_size = Vector2(32, 32) if _label.visible else Vector2(48, 48)
	_frame.visible = selected
	if tile_color.a > 0.0:
		add_theme_stylebox_override("normal", _tile(tile_color))
		add_theme_stylebox_override("hover", _tile(tile_color.lightened(0.15)))
		add_theme_stylebox_override("pressed", _tile(tile_color.darkened(0.2)))
		add_theme_stylebox_override("hover_pressed", _tile(tile_color.darkened(0.2)))
	else:
		for style in ["normal", "hover", "pressed", "hover_pressed"]:
			remove_theme_stylebox_override(style)


func _tile(col: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = col
	box.set_corner_radius_all(22)
	box.set_content_margin_all(16)
	box.border_color = col.darkened(0.3)
	box.border_width_bottom = 6
	box.anti_aliasing = true
	return box


func _resting_scale() -> float:
	return _HOVER_SCALE if (has_focus() or is_hovered()) else 1.0


func _animate_to(target: float, duration: float, trans: Tween.TransitionType = Tween.TRANS_BACK) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "offset_transform_scale", Vector2.ONE * target, duration) \
		.set_trans(trans).set_ease(Tween.EASE_OUT)


func _grow() -> void:
	_animate_to(_HOVER_SCALE, 0.12)


func _shrink() -> void:
	_animate_to(_resting_scale(), 0.12)


func _on_mouse_exited() -> void:
	_animate_to(_resting_scale(), 0.12)


func _squash() -> void:
	_animate_to(_PRESS_SCALE, 0.06, Tween.TRANS_QUAD)


func _release() -> void:
	_animate_to(_resting_scale(), 0.14)
