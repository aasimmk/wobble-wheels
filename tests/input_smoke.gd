extends Node
## Headless smoke test for InputRouter. Run with:
##   godot --headless --path . res://tests/input_smoke.tscn
## Exits with code 0 on success, 1 on failure. Replaced by gdUnit4 suites in item 4.

var _failures := 0


func _ready() -> void:
	await _check_solo()
	await _check_versus()
	await _check_assign()
	var real_path := Settings.path
	Settings.path = "user://input_smoke_settings.cfg"
	Settings.reset_all()
	await _check_rebind()
	_check_pad_rebind()
	_check_save_reload()
	_check_hot_plug()
	_check_pad_styles()
	Settings.reset_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.path = real_path
	Settings.load_file()
	print("input_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _check_solo() -> void:
	Game.player_count = 1
	await _press_key(KEY_W, true)
	_expect(InputRouter.throttle(0) == 1.0, "solo: W accelerates P1")
	await _press_key(KEY_W, false)
	await _press_key(KEY_LEFT, true)
	_expect(InputRouter.steer(0) == -1.0, "solo: Left arrow steers P1")
	await _press_key(KEY_LEFT, false)
	await _axis(3, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_expect(InputRouter.throttle(0) == 1.0, "solo: any pad trigger accelerates P1")
	await _axis(3, JOY_AXIS_TRIGGER_RIGHT, 0.0)


func _check_versus() -> void:
	Game.player_count = 2
	await _press_key(KEY_UP, true)
	_expect(InputRouter.throttle(1) == 1.0, "2P: Up accelerates P2")
	_expect(InputRouter.throttle(0) == 0.0, "2P: Up does not accelerate P1")
	await _press_key(KEY_UP, false)
	await _axis(1, JOY_AXIS_LEFT_X, 1.0)
	_expect(InputRouter.steer(1) == 1.0, "2P: pad 1 stick steers P2")
	_expect(InputRouter.steer(0) == 0.0, "2P: pad 1 stick does not steer P1")
	await _axis(1, JOY_AXIS_LEFT_X, 0.0)
	_expect(InputRouter.action(1, "reset") == &"p2_reset", "action name format")


func _check_assign() -> void:
	InputRouter.assign(1, ["keyboard_left"])
	_expect(not InputRouter.devices_for(0).has("keyboard_left"), "assign: device moves away from P1")
	await _press_key(KEY_D, true)
	_expect(InputRouter.steer(1) == 1.0, "assign: D now steers P2")
	await _press_key(KEY_D, false)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ENTER
	_expect(InputRouter.device_for_event(ev) == "keyboard_right", "device_for_event: Enter is right keyboard")


## Rebinding a key moves the action to it; the old key stops working.
func _check_rebind() -> void:
	Game.player_count = 2
	_expect(InputRouter.rebind_key("keyboard_left", "accelerate", KEY_T), "rebind: T for P1 accelerate")
	await _press_key(KEY_T, true)
	_expect(InputRouter.throttle(0) == 1.0, "rebind: T accelerates P1")
	await _press_key(KEY_T, false)
	await _press_key(KEY_W, true)
	_expect(InputRouter.throttle(0) == 0.0, "rebind: W no longer accelerates P1")
	await _press_key(KEY_W, false)
	_expect(not InputRouter.rebind_key("keyboard_left", "brake", KEY_ESCAPE), "rebind: Esc (pause) is refused")
	_expect(not InputRouter.rebind_key("keyboard_left", "brake", KEY_P), "rebind: P (pause) is refused")
	# Swap rule: taking P2's Up key gives P2 the key P1 had (T).
	_expect(InputRouter.rebind_key("keyboard_left", "accelerate", KEY_UP), "swap: P1 takes Up")
	var right := InputRouter.keyboard_layout("keyboard_right")
	var left := InputRouter.keyboard_layout("keyboard_left")
	_expect(left["accelerate"] == [KEY_UP], "swap: Up is P1's")
	_expect(right["accelerate"] == [KEY_T], "swap: P2 accelerate gets T, not a shared key")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_UP
	_expect(InputRouter.device_for_event(ev) == "keyboard_left", "swap: Up now belongs to the left half")
	await _press_key(KEY_UP, true)
	_expect(InputRouter.throttle(0) == 1.0 and InputRouter.throttle(1) == 0.0, "swap: Up drives only P1")
	await _press_key(KEY_UP, false)
	# Same half: binding brake to the accelerate key swaps them.
	InputRouter.rebind_key("keyboard_left", "brake", KEY_UP)
	left = InputRouter.keyboard_layout("keyboard_left")
	_expect(left["brake"] == [KEY_UP] and left["accelerate"] == [KEY_S], "swap within a half")
	Settings.reset_controls()
	_expect(InputRouter.keyboard_layout("keyboard_left") == InputRouter.KEYBOARD_LAYOUTS["keyboard_left"], "reset controls restores the factory keys")


func _check_pad_rebind() -> void:
	_expect(InputRouter.rebind_pad("accelerate", ["button", JOY_BUTTON_X, 0.0]), "pad: X accelerates")
	var pad := InputRouter.gamepad_layout()
	var has_x := false
	var has_a := false
	for b: Array in pad["accelerate"]:
		has_x = has_x or (b[0] == "button" and b[1] == JOY_BUTTON_X)
		has_a = has_a or (b[0] == "button" and b[1] == JOY_BUTTON_A)
	_expect(has_x and not has_a, "pad: X replaces A, the trigger stays")
	InputRouter.rebind_pad("accelerate", ["button", JOY_BUTTON_B, 0.0])
	pad = InputRouter.gamepad_layout()
	var brake_buttons: Array = pad["brake"].filter(func(b: Array) -> bool: return b[0] == "button")
	_expect(brake_buttons.size() == 1 and brake_buttons[0][1] == JOY_BUTTON_X, "pad: taking brake's B gives brake X in swap")
	_expect(not InputRouter.rebind_pad("reset", ["button", JOY_BUTTON_START, 0.0]), "pad: Start (pause) is refused")
	Settings.reset_controls()


func _check_save_reload() -> void:
	InputRouter.rebind_key("keyboard_right", "reset", KEY_SHIFT)
	Settings.set_value(&"controls/deadzone", 0.3)
	Settings.save()
	Settings.reset_controls()
	Settings.load_file()
	_expect(InputRouter.keyboard_layout("keyboard_right")["reset"] == [KEY_SHIFT], "save: a rebind survives a reload")
	_expect(is_equal_approx(InputMap.action_get_deadzone(&"p1_left"), 0.3), "save: deadzone reaches the actions")
	Settings.reset_controls()


func _check_hot_plug() -> void:
	Game.player_count = 2  # P2 drives pad 1
	var lost: Array = []
	var back: Array = []
	var on_lost := func(slot: int, device: String) -> void: lost.append([slot, device])
	var on_back := func(slot: int) -> void: back.append(slot)
	InputRouter.pad_lost.connect(on_lost)
	InputRouter.pad_restored.connect(on_back)
	Input.joy_connection_changed.emit(1, false)
	_expect(lost.size() == 1 and lost[0][0] == 1 and lost[0][1] == "pad:1", "hot-plug: unplugging pad 1 reports P2")
	_expect(InputRouter.lost_slots().size() == 1 and InputRouter.lost_slots()[0] == 1, "hot-plug: P2 waits for a pad")
	Input.joy_connection_changed.emit(1, true)
	_expect(back == [1] and InputRouter.lost_slots().is_empty(), "hot-plug: plugging it back restores P2")
	Input.joy_connection_changed.emit(1, false)
	InputRouter.assign(1, ["keyboard_right"])
	_expect(back == [1, 1], "hot-plug: another device claiming P2 also restores it")
	Input.joy_connection_changed.emit(7, false)
	_expect(lost.size() == 2, "hot-plug: a pad nobody drives is ignored")
	InputRouter.pad_lost.disconnect(on_lost)
	InputRouter.pad_restored.disconnect(on_back)
	Game.player_count = 1


## Pad names pick the button names a grown-up sees on the Keys page.
func _check_pad_styles() -> void:
	var cases := {
		"XInput Gamepad": PadStyle.Style.XBOX,
		"Xbox Series Controller": PadStyle.Style.XBOX,
		"Xbox Wireless Controller": PadStyle.Style.XBOX,
		"Microsoft X-Box 360 pad": PadStyle.Style.XBOX,
		"PS3 Controller": PadStyle.Style.PLAYSTATION,
		"PS4 Controller": PadStyle.Style.PLAYSTATION,
		"PS5 Controller": PadStyle.Style.PLAYSTATION,
		"DualSense Wireless Controller": PadStyle.Style.PLAYSTATION,
		"Sony Interactive Entertainment Wireless Controller": PadStyle.Style.PLAYSTATION,
		"Wireless Controller": PadStyle.Style.PLAYSTATION,
		"Nintendo Switch Pro Controller": PadStyle.Style.NINTENDO,
		"Pro Controller": PadStyle.Style.NINTENDO,
		"Joy-Con (L/R)": PadStyle.Style.NINTENDO,
		"Logitech Dual Action": PadStyle.Style.GENERIC,
		"8BitDo Pro 2": PadStyle.Style.GENERIC,
		"USB Gamepad": PadStyle.Style.GENERIC,
		"": PadStyle.Style.GENERIC,
	}
	for pad_name: String in cases:
		_expect(PadStyle.for_name(pad_name) == cases[pad_name], "pad style of '%s'" % pad_name)
	_expect(Input.get_connected_joypads().has(99) or PadStyle.for_device(99) == PadStyle.for_device(-1),
		"pad style: a missing device stands for the first pad")
	# The bottom face button and right trigger, as each pad prints them.
	var bottom := ["button", JOY_BUTTON_A, 0.0]
	var trigger := ["axis", JOY_AXIS_TRIGGER_RIGHT, 1.0]
	var printed := {
		PadStyle.Style.XBOX: ["A", "RT"],
		PadStyle.Style.PLAYSTATION: ["Cross", "R2"],
		PadStyle.Style.NINTENDO: ["B", "ZR"],
		PadStyle.Style.GENERIC: ["Face-Down", "R2"],
	}
	for style: PadStyle.Style in printed:
		var got := [PadStyle.binding_name(style, bottom), PadStyle.binding_name(style, trigger)]
		_expect(got == printed[style], "pad names for style %d: %s" % [style, got])
		_expect(PadStyle.button_name(style, JOY_BUTTON_DPAD_LEFT) == "D-Left", "pad names: D-pad, style %d" % style)
		# Every factory binding line fits its box on the Keys page.
		for action_name in InputRouter.ACTIONS:
			var parts: PackedStringArray = []
			for b: Array in InputRouter.GAMEPAD_LAYOUT[action_name]:
				parts.append(PadStyle.binding_name(style, b))
			var width := UiTheme.get_theme().default_font.get_string_size(
				" ".join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			_expect(width < SettingsScreen.BIND_PAD_WIDTH - 24.0, "pad names fit: %s" % " ".join(parts))


func _press_key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	await get_tree().process_frame


func _axis(device: int, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = axis
	ev.axis_value = value
	Input.parse_input_event(ev)
	await get_tree().process_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("input_smoke FAILED: " + what)
