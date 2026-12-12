extends Node
## Builds the per-player input actions (p1_accelerate, p2_left, ...) and binds
## each player slot to one or more devices.
##
## Device ids:
##   "keyboard_left"  WASD + Space
##   "keyboard_right" arrow keys + Enter
##   "pad:N"          gamepad N only
##   "pad:all"        any gamepad (solo play)
##
## The join screen (backlog item 6) calls assign() with the device a player
## pressed a button on; device_for_event() tells it which device that was.

const MAX_PLAYERS := 2
const ACTIONS: Array[String] = ["accelerate", "brake", "left", "right", "reset"]
## Factory stick deadzone; the live one is Settings "controls/deadzone".
const DEADZONE := 0.2

## Factory layouts. The live ones are in Settings (controls/*), which the
## Grown-ups page rebinds.
const KEYBOARD_LAYOUTS := {
	"keyboard_left": {
		"accelerate": [KEY_W],
		"brake": [KEY_S],
		"left": [KEY_A],
		"right": [KEY_D],
		"reset": [KEY_SPACE],
	},
	"keyboard_right": {
		"accelerate": [KEY_UP],
		"brake": [KEY_DOWN],
		"left": [KEY_LEFT],
		"right": [KEY_RIGHT],
		"reset": [KEY_ENTER, KEY_KP_ENTER],
	},
}

# Each entry: [kind, index, axis_value]. kind is "button" or "axis".
const GAMEPAD_LAYOUT := {
	"accelerate": [["axis", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["button", JOY_BUTTON_A, 0.0]],
	"brake": [["axis", JOY_AXIS_TRIGGER_LEFT, 1.0], ["button", JOY_BUTTON_B, 0.0]],
	"left": [["axis", JOY_AXIS_LEFT_X, -1.0], ["button", JOY_BUTTON_DPAD_LEFT, 0.0]],
	"right": [["axis", JOY_AXIS_LEFT_X, 1.0], ["button", JOY_BUTTON_DPAD_RIGHT, 0.0]],
	"reset": [["button", JOY_BUTTON_Y, 0.0]],
}

signal assignments_changed
## A gamepad a player was driving with was unplugged (slot is that player).
signal pad_lost(slot: int, device: String)
## A pad came back, or another device was assigned to a slot that lost one.
signal pad_restored(slot: int)

## Keys and buttons that belong to pause and can't drive a car.
const RESERVED_KEYS: Array[Key] = [KEY_ESCAPE, KEY_P]
const RESERVED_BUTTONS: Array[JoyButton] = [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]

var _slots: Array = []
## Slots waiting for a lost pad, with the device id they lost.
var _lost: Dictionary[int, String] = {}


func _ready() -> void:
	_build_pause_action()
	_extend_menu_actions()
	use_solo_defaults()
	Settings.changed.connect(_on_setting_changed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


static func action(slot: int, action_name: String) -> StringName:
	return StringName("p%d_%s" % [slot + 1, action_name])


func steer(slot: int) -> float:
	return Input.get_axis(action(slot, "left"), action(slot, "right"))


## Accelerator, 0..1. With Easy drive on, the car accelerates by itself
## unless the player brakes.
func throttle(slot: int) -> float:
	if Settings.player(slot, &"easy_drive"):
		return 0.0 if brake(slot) > 0.1 else 1.0
	return Input.get_action_strength(action(slot, "accelerate"))


func brake(slot: int) -> float:
	return Input.get_action_strength(action(slot, "brake"))


## One player: every keyboard half and every gamepad drives player 1.
func use_solo_defaults() -> void:
	_slots = [["keyboard_left", "keyboard_right", "pad:all"], []]
	_lost.clear()
	_rebuild()


## Two players without a join screen: left keyboard + pad 0, right keyboard + pad 1.
func use_versus_defaults() -> void:
	_slots = [["keyboard_left", "pad:0"], ["keyboard_right", "pad:1"]]
	_lost.clear()
	_rebuild()


func assign(slot: int, devices: Array) -> void:
	assert(slot >= 0 and slot < MAX_PLAYERS)
	for other in MAX_PLAYERS:
		if other != slot:
			_slots[other] = _slots[other].filter(func(d): return not devices.has(d))
	_slots[slot] = devices.duplicate()
	_rebuild()
	if _lost.has(slot) and not devices.is_empty():
		_lost.erase(slot)
		pad_restored.emit(slot)


func devices_for(slot: int) -> Array:
	return _slots[slot].duplicate()


## The player a device drives, or -1.
func slot_for_device(device: String) -> int:
	for slot in MAX_PLAYERS:
		if _slots[slot].has(device) or (device.begins_with("pad:") and _slots[slot].has("pad:all")):
			return slot
	return -1


## Slots whose pad is unplugged and not yet replaced.
func lost_slots() -> Array[int]:
	return _lost.keys()


## Returns the device id an event came from, or "" if it is not a driving device.
func device_for_event(event: InputEvent) -> String:
	if event is InputEventKey:
		for layout in Settings.KEYBOARDS:
			for keys: Array in keyboard_layout(layout).values():
				if keys.has(int(event.physical_keycode)):
					return layout
		return ""
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return "pad:%d" % event.device
	return ""


## What player `slot` presses for `action_name`, as printed on the key or
## button ("Space", "Y", "△"): the first device the slot drives with.
func action_label(slot: int, action_name: String) -> String:
	var devices := devices_for(slot)
	if devices.is_empty():
		return ""
	var device: String = devices[0]
	var parts: PackedStringArray = []
	if device.begins_with("pad:"):
		var pad := int(device.get_slice(":", 1)) if device != "pad:all" else -1
		var style := PadStyle.for_device(pad)
		for b: Array in gamepad_layout().get(action_name, []):
			parts.append(PadStyle.binding_name(style, b))
	elif Settings.KEYBOARDS.has(device):
		for key: int in keyboard_layout(device).get(action_name, []):
			var shown := key as Key
			if DisplayServer.get_name() != "headless":
				var mapped := DisplayServer.keyboard_get_keycode_from_physical(key as Key)
				if mapped != KEY_NONE:
					shown = mapped
			parts.append(OS.get_keycode_string(shown))
			break  # one key is enough on a HUD
	return " ".join(parts)


func keyboard_layout(keyboard: String) -> Dictionary:
	return Settings.get_value(StringName("controls/" + keyboard))


func gamepad_layout() -> Dictionary:
	return Settings.get_value(&"controls/gamepad")


## Bind `key` to `action_name` on one keyboard half (it replaces that
## action's keys there). A key the other half or another action already
## uses is swapped, never shared, so two players never press the same key.
## Pause keys are refused. Returns true if the layout changed.
func rebind_key(keyboard: String, action_name: String, key: Key) -> bool:
	if RESERVED_KEYS.has(key) or not Settings.KEYBOARDS.has(keyboard):
		return false
	var layouts := {}
	for id in Settings.KEYBOARDS:
		layouts[id] = keyboard_layout(id).duplicate(true)
	var old: Array = layouts[keyboard][action_name]
	if old.size() == 1 and old[0] == key:
		return false
	for id: String in layouts:
		for other: String in layouts[id]:
			if (id == keyboard and other == action_name) or not layouts[id][other].has(key):
				continue
			var keys: Array = layouts[id][other]
			keys.erase(key)
			if keys.is_empty():
				keys.append(old[0])
	layouts[keyboard][action_name] = [key]
	for id: String in layouts:
		Settings.set_value(StringName("controls/" + id), layouts[id])
	return true


## Bind a gamepad button or stick/trigger direction to `action_name` for all
## pads. It replaces that action's binding of the same kind (button or
## axis); another action using it gets the replaced one in swap.
## `binding` is ["button", JoyButton, 0.0] or ["axis", JoyAxis, -1.0 or 1.0].
func rebind_pad(action_name: String, binding: Array) -> bool:
	if binding[0] == "button" and RESERVED_BUTTONS.has(binding[1]):
		return false
	var layout := gamepad_layout().duplicate(true)
	var mine: Array = layout[action_name]
	var replaced: Variant = null
	for b: Array in mine:
		if b[0] == binding[0]:
			replaced = b
	if replaced != null and _same(replaced, binding):
		return false
	for other: String in layout:
		if other == action_name:
			continue
		var list: Array = layout[other]
		for i in list.size():
			if _same(list[i], binding):
				if replaced != null:
					list[i] = replaced
				else:
					list.remove_at(i)
				break
		if list.is_empty():
			return false  # would leave an action with nothing; refuse
	if replaced != null:
		mine[mine.find(replaced)] = binding
	else:
		mine.append(binding)
	Settings.set_value(&"controls/gamepad", layout)
	return true


## Shake the pads a player drives with. `weak` and `strong` are 0..1 motor
## speeds, scaled by that player's rumble setting (off, gentle, strong).
func rumble(slot: int, weak: float, strong: float, duration: float) -> void:
	var scale := rumble_scale(slot)
	if scale <= 0.0:
		return
	for pad in _pads_for(slot):
		Input.start_joy_vibration(pad, clampf(weak * scale, 0.0, 1.0), clampf(strong * scale, 0.0, 1.0), duration)


## Motor strength multiplier from a player's rumble setting.
func rumble_scale(slot: int) -> float:
	var choice: int = Settings.player(slot, &"rumble")
	return Settings.DEFAULTS.rumble_strengths[choice]


func _pads_for(slot: int) -> Array[int]:
	var pads: Array[int] = []
	for device: String in _slots[slot]:
		if device == "pad:all":
			pads.append_array(Input.get_connected_joypads())
		elif device.begins_with("pad:"):
			pads.append(int(device.trim_prefix("pad:")))
	return pads


static func _same(a: Array, b: Array) -> bool:
	return a[0] == b[0] and int(a[1]) == int(b[1]) and signf(float(a[2])) == signf(float(b[2]))


func _on_setting_changed(key: StringName) -> void:
	if String(key).begins_with("controls/"):
		_rebuild()


func _on_joy_connection_changed(pad: int, connected: bool) -> void:
	var device := "pad:%d" % pad
	var slot := slot_for_device(device)
	if connected:
		for lost_slot: int in _lost.keys():
			if _lost[lost_slot] == device or _lost[lost_slot] == "pad:all":
				_lost.erase(lost_slot)
				pad_restored.emit(lost_slot)
		return
	if slot < 0 or _lost.has(slot):
		return
	_lost[slot] = "pad:all" if _slots[slot].has("pad:all") else device
	pad_lost.emit(slot, device)


func _rebuild() -> void:
	var deadzone: float = Settings.get_value(&"controls/deadzone")
	for slot in MAX_PLAYERS:
		for action_name in ACTIONS:
			var act := action(slot, action_name)
			if not InputMap.has_action(act):
				InputMap.add_action(act, deadzone)
			InputMap.action_set_deadzone(act, deadzone)
			InputMap.action_erase_events(act)
			for device in _slots[slot]:
				for event in _events_for(device, action_name):
					InputMap.action_add_event(act, event)
	assignments_changed.emit()


func _events_for(device: String, action_name: String) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	if Settings.KEYBOARDS.has(device):
		for key: int in keyboard_layout(device)[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key as Key
			events.append(ev)
		return events

	var pad := -1 if device == "pad:all" else int(device.trim_prefix("pad:"))
	for binding: Array in gamepad_layout()[action_name]:
		if binding[0] == "button":
			var ev := InputEventJoypadButton.new()
			ev.device = pad
			ev.button_index = int(binding[1]) as JoyButton
			events.append(ev)
		else:
			var ev := InputEventJoypadMotion.new()
			ev.device = pad
			ev.axis = int(binding[1]) as JoyAxis
			ev.axis_value = float(binding[2])
			events.append(ev)
	return events


func _build_pause_action() -> void:
	if InputMap.has_action(&"pause"):
		return
	InputMap.add_action(&"pause")
	for key in [KEY_ESCAPE, KEY_P]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(&"pause", ev)
	var start := InputEventJoypadButton.new()
	start.device = -1
	start.button_index = JOY_BUTTON_START
	InputMap.action_add_event(&"pause", start)


## Menus use Godot's ui_* actions (arrows, Enter, Esc, gamepad D-pad, stick,
## A and B). Player 1 sits on WASD + Space, so those navigate menus too, and
## a gamepad's Start also confirms.
func _extend_menu_actions() -> void:
	var extra := {
		&"ui_up": [KEY_W], &"ui_down": [KEY_S], &"ui_left": [KEY_A], &"ui_right": [KEY_D],
		&"ui_accept": [KEY_SPACE],
	}
	for action_name: StringName in extra:
		for key: Key in extra[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			if not InputMap.action_has_event(action_name, ev):
				InputMap.action_add_event(action_name, ev)
