extends CanvasLayer
## Shows which driving actions are pressed for each player, which devices each
## player owns, and which gamepads are connected. F1 shows or hides it, and
## Tab switches 1P / 2P while it is shown.

const BAR_WIDTH := 20

@onready var _label: Label = $Label

var _last_device := "-"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		visible = not visible
		return
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB:
		Game.player_count = 2 if Game.player_count == 1 else 1
		return
	var device := InputRouter.device_for_event(event)
	if device != "" and _is_press(event):
		_last_device = device


func _process(_delta: float) -> void:
	if not visible:
		return
	var lines: PackedStringArray = []
	lines.append("INPUT CHECK   F1: hide   Tab: switch 1P/2P   Esc/P/Start: pause")
	lines.append("")
	lines.append("Players: %d   Last device: %s   Pause held: %s" % [
		Game.player_count, _last_device, "yes" if Input.is_action_pressed(&"pause") else "no"])
	lines.append("Gamepads: %s" % _pad_list())
	for slot in Game.player_count:
		lines.append("")
		lines.append("P%d  %s" % [slot + 1, ", ".join(InputRouter.devices_for(slot))])
		for action_name in InputRouter.ACTIONS:
			var strength := Input.get_action_strength(InputRouter.action(slot, action_name))
			lines.append("  %-10s %4.2f %s" % [action_name, strength, _bar(strength)])
		lines.append("  %-10s %+5.2f" % ["steer", InputRouter.steer(slot)])
	_label.text = "\n".join(lines)


func _pad_list() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return "none"
	var names: PackedStringArray = []
	for id in pads:
		names.append("%d: %s" % [id, Input.get_joy_name(id)])
	return "; ".join(names)


func _bar(strength: float) -> String:
	var filled := roundi(strength * BAR_WIDTH)
	return "[" + "#".repeat(filled) + ".".repeat(BAR_WIDTH - filled) + "]"


func _is_press(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return absf(event.axis_value) > float(Settings.get_value(&"controls/deadzone"))
	return event.is_pressed()
