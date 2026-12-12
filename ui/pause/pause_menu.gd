class_name PauseMenu
extends CanvasLayer
## Pause menu (audio and settings plan, S2): resume, restart, settings and
## home as four big picture buttons over a dimmed race. Either player can
## pause; in two-player games only the device that paused drives the menu,
## so the other player can't skip it by mashing. A gamepad unplugged mid-race
## pauses the game and shows a pad picture on that player's half until it
## comes back, or until a free device claims the slot by pressing a button.

signal resumed
## Restart or Home was pressed: the race is about to be left early. Main
## banks the players' stars on it (review M1).
signal leaving_race

## Each player's screen region (anchors), for the unplugged-pad picture.
var regions: Array[Rect2] = [Rect2(0, 0, 1, 1)]

var _root: Control
var _panel: PanelContainer
var _buttons: HBoxContainer
var _resume: BigButton
var _settings: SettingsScreen
var _pauser := ""
var _lost_marks: Dictionary[int, Control] = {}


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_root = Control.new()
	_root.theme = UiTheme.get_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = UiTheme.SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(centre)
	# The buttons sit on the game's soft panel under a big pause sign.
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	centre.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	_panel.add_child(column)
	var sign := Icon.make(&"pause", 84, UiTheme.ACCENT)
	sign.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(sign)
	_buttons = HBoxContainer.new()
	_buttons.name = "Buttons"
	_buttons.add_theme_constant_override("separation", 36)
	column.add_child(_buttons)
	_resume = _button(&"play", UiTheme.GOOD, close)
	_button(&"retry", UiTheme.BUTTON, _on_restart)
	_button(&"gear", UiTheme.BUTTON, _open_settings)
	_button(&"home", UiTheme.BUTTON, _on_home)
	InputRouter.pad_restored.connect(_on_pad_restored)


func is_open() -> bool:
	return visible


## Pause the game. `device` is the device that asked ("" for none known).
func open(device: String = "") -> void:
	if visible:
		return
	_pauser = device if Game.player_count > 1 else ""
	visible = true
	get_tree().paused = true
	Sfx.play_ui(&"pause")
	_panel.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)
	HudPop.pop(_panel, 0.08, 0.25)
	_resume.grab_focus.call_deferred()


## Back to the race.
func close() -> void:
	if not visible:
		return
	_close_settings()
	visible = false
	get_tree().paused = false
	Sfx.play_ui(&"unpause")
	resumed.emit()


## A player's pad was unplugged: pause and show a pad on their half.
func show_lost_pad(slot: int) -> void:
	open("")
	if _lost_marks.has(slot) or slot >= regions.size():
		return
	var region := regions[slot]
	var mark := VBoxContainer.new()
	mark.alignment = BoxContainer.ALIGNMENT_BEGIN
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.anchor_left = region.position.x
	mark.anchor_top = region.position.y
	mark.anchor_right = region.end.x
	mark.anchor_bottom = region.end.y
	mark.offset_top = 24
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_child(row)
	row.add_child(Icon.make(&"gamepad", 96, UiTheme.PLAYER_COLORS[slot]))
	row.add_child(Icon.make(&"cross", 64))
	_root.add_child(mark)
	var pulse := mark.create_tween().set_loops()
	pulse.tween_property(mark, "modulate:a", 0.45, 0.6)
	pulse.tween_property(mark, "modulate:a", 1.0, 0.6)
	_lost_marks[slot] = mark


func _on_pad_restored(slot: int) -> void:
	if _lost_marks.has(slot):
		_lost_marks[slot].queue_free()
		_lost_marks.erase(slot)
		Sfx.play_ui(&"ui_join")


func _input(event: InputEvent) -> void:
	if not visible or not _is_press(event):
		return
	var device := InputRouter.device_for_event(event)
	# A free device claims a player whose pad was unplugged.
	if device != "" and InputRouter.slot_for_device(device) < 0:
		for slot: int in InputRouter.lost_slots():
			InputRouter.assign(slot, [device])
			get_viewport().set_input_as_handled()
			return
	# Two players: only the one who paused drives the menu.
	if _pauser != "" and device != "" and device != _pauser:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		if _settings:
			_close_settings()
		else:
			close()
		get_viewport().set_input_as_handled()


func _open_settings() -> void:
	Sfx.play_ui(&"ui_select")
	_panel.visible = false
	_settings = SettingsScreen.new()
	_settings.closed.connect(_close_settings)
	_root.add_child(_settings)
	_settings.on_enter()


func _close_settings() -> void:
	if _settings == null:
		return
	_settings.queue_free()
	_settings = null
	_panel.visible = true
	_resume.grab_focus.call_deferred()
	Sfx.play_ui(&"ui_back")


func _on_restart() -> void:
	leaving_race.emit()
	ScreenWipe.change_scene(get_tree(), func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())


func _on_home() -> void:
	leaving_race.emit()
	ScreenWipe.change_scene(get_tree(), Game.go_to_menu)


func _button(kind: StringName, color: Color, action: Callable) -> BigButton:
	var button := BigButton.new()
	button.icon_kind = kind
	button.tile_color = color
	button.custom_minimum_size = Vector2(170, 170)
	button.pressed.connect(action)
	_buttons.add_child(button)
	return button


static func _is_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventJoypadButton:
		return event.pressed
	return false
