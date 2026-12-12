class_name JoinScreen
extends MenuScreen
## Two-player join (build plan item 6): each player presses any button on
## their own device to claim a slot, shown by a big car in their colour and a
## picture of the device. Devices: the left keyboard half (WASD + Space), the
## right half (arrows + Enter) or any gamepad. B on a joined gamepad leaves
## again; B on an unjoined one, or Esc, goes back a page. Once both slots are
## full, a big play button takes them to the racer pick.

## Device id claimed by each slot, "" while empty.
var claimed: Array[String] = ["", ""]

var _slots: Array[PanelContainer] = []
var _play: BigButton


func _ready() -> void:
	add_child(make_back_button())
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 30)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 50)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	for slot in 2:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(380, 330)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(panel)
		_slots.append(panel)
		_show_slot(slot)
	_play = BigButton.new()
	_play.icon_kind = &"play"
	_play.tile_color = UiTheme.GOOD
	_play.custom_minimum_size = Vector2(200, 160)
	_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_play.disabled = true
	_play.modulate.a = 0.35
	_play.pressed.connect(_on_play)
	column.add_child(_play)
	InputRouter.assign(0, [])
	InputRouter.assign(1, [])


func default_focus() -> Control:
	return _play if not _play.disabled else null


func _input(event: InputEvent) -> void:
	if not visible or not _is_press(event):
		return
	var device := InputRouter.device_for_event(event)
	if device == "":
		return
	var slot := claimed.find(device)
	var leaving: bool = event.is_action(&"ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B)
	if slot >= 0:
		if leaving:
			_release(slot)
			get_viewport().set_input_as_handled()
		return  # a joined device's other presses drive the menu as usual
	if leaving:
		return  # let ui_cancel go back a page
	var free := claimed.find("")
	if free < 0:
		return
	claimed[free] = device
	InputRouter.assign(free, [device])
	Sfx.play_ui(&"ui_join")
	_show_slot(free)
	_update_play()
	get_viewport().set_input_as_handled()


func _release(slot: int) -> void:
	claimed[slot] = ""
	InputRouter.assign(slot, [])
	Sfx.play_ui(&"ui_back")
	_show_slot(slot)
	_update_play()


func _update_play() -> void:
	var ready_to_go := not claimed.has("")
	_play.disabled = not ready_to_go
	_play.modulate.a = 1.0 if ready_to_go else 0.35
	if ready_to_go:
		_play.grab_focus()


func _show_slot(slot: int) -> void:
	var panel := _slots[slot]
	for child in panel.get_children():
		child.queue_free()
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var color := UiTheme.PLAYER_COLORS[slot]
	var tag := Label.new()
	tag.text = "P%d" % (slot + 1)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 56)
	tag.add_theme_color_override("font_color", color)
	box.add_child(tag)
	var device := claimed[slot]
	if device == "":
		# Waiting: a pressing hand over a keyboard and a gamepad, gently pulsing.
		var hand := Icon.make(&"hold", 120)
		hand.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(hand)
		var pulse := hand.create_tween().set_loops()
		pulse.tween_property(hand, "modulate:a", 0.4, 0.7)
		pulse.tween_property(hand, "modulate:a", 1.0, 0.7)
		var devices := HBoxContainer.new()
		devices.alignment = BoxContainer.ALIGNMENT_CENTER
		devices.add_child(Icon.make(&"keyboard", 72))
		devices.add_child(Icon.make(&"gamepad", 72))
		box.add_child(devices)
	else:
		var car := Icon.make(&"car", 150, color)
		car.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(car)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(Icon.make(&"gamepad" if device.begins_with("pad") else &"keyboard", 80))
		if device.begins_with("keyboard"):
			row.add_child(Icon.make(&"arrow_left" if device == "keyboard_left" else &"arrow_right", 56))
		box.add_child(row)
		car.pivot_offset = Vector2(75, 75)
		car.scale = Vector2.ONE * 0.6
		car.create_tween().tween_property(car, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_play() -> void:
	Sfx.play_ui(&"ui_select")
	menu.open_racer_pick()


static func _is_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventJoypadButton:
		return event.pressed
	return false
