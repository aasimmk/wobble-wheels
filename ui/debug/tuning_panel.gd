extends CanvasLayer
## Live handling tuner for playtests. Changes apply instantly to the car.
##   F2       show / hide
##   F3 / F4  previous / next value
##   F6 / F7  decrease / increase by 5% (hold to repeat)
##   F8       save to the car's .tres (only when run from the editor)
## On a Mac keyboard these may need the fn key.

@export var car_path: NodePath

var _car: Car
var _props: Array[String] = []
var _index := 0
var _message := ""
var _label: Label


func _ready() -> void:
	visible = false
	_car = get_node(car_path)
	for prop in _car.stats.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.type == TYPE_FLOAT:
			_props.append(prop.name)

	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "Monospace"])
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.6)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	_label = Label.new()
	_label.add_theme_font_override("font", font)
	_label.add_theme_font_size_override("font_size", 17)
	panel.add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	var key: Key = event.physical_keycode
	if key == KEY_F2 and not event.echo:
		visible = not visible
		return
	if not visible:
		return
	match key:
		KEY_F3:
			_index = posmod(_index - 1, _props.size())
		KEY_F4:
			_index = posmod(_index + 1, _props.size())
		KEY_F6:
			_nudge(-1.0)
		KEY_F7:
			_nudge(1.0)
		KEY_F8:
			if not event.echo:
				_save()
		_:
			return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	var stats := _car.stats
	var lines: PackedStringArray = []
	lines.append("TUNING  F2 hide  F3/F4 select  F6/F7 change  F8 save")
	lines.append("Speed %3d km/h  (%3d%% of max)  %s" % [
		roundi(absf(_car.forward_speed) * 3.6),
		roundi(_car.get_speed_ratio() * 100.0),
		"on ground" if _car.grounded else "in the air"])
	lines.append("")
	for i in _props.size():
		var prop := _props[i]
		lines.append("%s %-20s %7.2f" % [">" if i == _index else " ", prop, stats.get(prop)])
	if _message != "":
		lines.append("")
		lines.append(_message)
	_label.text = "\n".join(lines)


func _nudge(direction: float) -> void:
	var prop := _props[_index]
	var value: float = _car.stats.get(prop)
	var step := maxf(absf(value) * 0.05, 0.01)
	_car.stats.set(prop, snappedf(value + direction * step, 0.01))
	_message = ""


func _save() -> void:
	var path := _car.stats.resource_path
	var err := ResourceSaver.save(_car.stats, path)
	if err == OK:
		_message = "Saved to %s" % path
		print("[playtest] tuning saved to %s" % path)
	else:
		_message = "Save failed (%s). Saving only works when run from the editor." % error_string(err)
