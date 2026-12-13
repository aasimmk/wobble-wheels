extends Node
## Every saved preference (audio and settings plan, S1): one store, written to
## user://settings.cfg with ConfigFile. Factory values come from
## game/settings/defaults.tres; key layouts from InputRouter's constants.
##
## Keys are "section/name" StringNames, e.g. &"sound/music_volume" or
## &"player2/easy_drive". set_value() clamps, applies at once and emits
## `changed`; the settings screen calls save() when it closes.
##
## A missing, unreadable or older file falls back to the defaults for any key
## it lacks, and every loaded value is clamped, so a hand-edited file can't
## set the volume to 400% or laps to zero. Registered before Game and
## InputRouter so both can read it in _ready().

signal changed(key: StringName)

## Bumped when a key changes meaning; older files keep what still fits.
const VERSION := 1
const DEFAULT_PATH := "user://settings.cfg"
const DEFAULTS := preload("res://game/settings/defaults.tres")
const ROUTER := preload("res://game/autoload/input_router.gd")
const GAME := preload("res://game/autoload/game.gd")
const PLAYERS := 2
## Skin tones on offer (CharacterModel.SKIN_TONES), for "playerN/skin_tone".
const SKIN_TONE_COUNT := 5
## Outfits per character racer (CharacterModel.OUTFIT_COUNT), for "playerN/outfit".
const OUTFIT_COUNT := 2
## Keyboard halves, for controls/<id> layout keys.
const KEYBOARDS: Array[String] = ["keyboard_left", "keyboard_right"]

## Where save() writes and load_file() reads. Tests point it elsewhere.
var path := DEFAULT_PATH

var _values: Dictionary[StringName, Variant] = {}
var _factory: Dictionary[StringName, Variant] = {}
var _focus_muted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_factory = _build_factory()
	load_file()


## The current value of a setting.
func get_value(key: StringName) -> Variant:
	assert(_factory.has(key), "unknown setting %s" % key)
	return _values.get(key, _factory.get(key))


## Value for a per-player setting, e.g. player(0, &"easy_drive").
func player(slot: int, setting: StringName) -> Variant:
	return get_value(player_key(slot, setting))


static func player_key(slot: int, setting: StringName) -> StringName:
	return StringName("player%d/%s" % [slot + 1, setting])


## The factory value of a setting.
func factory(key: StringName) -> Variant:
	return _factory[key]


func keys() -> Array[StringName]:
	return _factory.keys()


## Change a setting: clamp it, store it, apply it and tell listeners.
func set_value(key: StringName, value: Variant) -> void:
	assert(_factory.has(key), "unknown setting %s" % key)
	var clean: Variant = _clean(key, value)
	if clean == null:
		return
	if _values.has(key) and _values[key] == clean:
		return
	_values[key] = clean
	_apply(key)
	changed.emit(key)


## Every setting back to its factory value (Grown-ups "Reset all").
func reset_all() -> void:
	for key in _factory:
		set_value(key, _copy(_factory[key]))


## Key layouts and deadzone back to the factory ones ("Reset controls").
func reset_controls() -> void:
	for key in _factory:
		if String(key).begins_with("controls/"):
			set_value(key, _copy(_factory[key]))


func save() -> Error:
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	for key in _factory:
		var parts := String(key).split("/")
		file.set_value(parts[0], parts[1], get_value(key))
	return file.save(path)


## Read `path`. Anything missing, unreadable or out of range falls back to
## the default; a missing or broken file is not an error.
func load_file() -> void:
	_values.clear()
	var file := ConfigFile.new()
	var ok := FileAccess.file_exists(path) and file.load(path) == OK
	var version: int = file.get_value("meta", "version", 0) if ok else 0
	for key in _factory:
		var parts := String(key).split("/")
		var value: Variant = _copy(_factory[key])
		if ok and version <= VERSION and file.has_section_key(parts[0], parts[1]):
			var loaded: Variant = _clean(key, file.get_value(parts[0], parts[1]))
			if loaded != null:
				value = loaded
		_values[key] = value
	for key in _factory:
		_apply(key)
		changed.emit(key)


## Push the volume settings to the buses (Music, Effects, UI) and mute
## Master while the window is in the background, if asked to.
func apply_volumes() -> void:
	_set_bus(&"Music", get_value(&"sound/music_volume"))
	_set_bus(&"Effects", get_value(&"sound/effects_volume"))
	_set_bus(&"UI", get_value(&"sound/effects_volume"))  # menus follow effects
	var master := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(master, _focus_muted and get_value(&"sound/mute_in_background"))


func _notification(what: int) -> void:
	if _factory.is_empty():
		return  # focus events can arrive before _ready()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focus_muted = true
		apply_volumes()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focus_muted = false
		apply_volumes()


func _apply(key: StringName) -> void:
	match key:
		&"sound/music_volume", &"sound/effects_volume", &"sound/mute_in_background":
			apply_volumes()
		&"system/window_mode":
			_apply_window_mode()
		&"game/quality":
			Quality.apply(get_tree())
			if path == DEFAULT_PATH:
				Quality.write_renderer_override()


func _set_bus(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_linear(index, linear)
		AudioServer.set_bus_mute(index, linear <= 0.001)


func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode: int = get_value(&"system/window_mode")
	var fullscreen := mode == 2 or (mode == 0 and not OS.has_feature("editor"))
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func _build_factory() -> Dictionary[StringName, Variant]:
	var d: SettingsDefaults = DEFAULTS
	var f: Dictionary[StringName, Variant] = {
		&"sound/music_volume": d.music_volume,
		&"sound/effects_volume": d.effects_volume,
		&"sound/mute_in_background": d.mute_in_background,
		&"game/laps": d.laps,
		&"game/opponent_speed": d.opponent_speed,
		&"game/ai_count": d.ai_count,
		&"game/race_speed": d.race_speed,
		&"game/split_vertical": d.split_vertical,
		&"game/calm_screen": d.calm_screen,
		&"game/weather": d.weather,
		&"game/quality": d.quality,
		&"system/window_mode": d.window_mode,
		&"system/check_updates": d.check_updates,
		&"game/unlock_all_cars": d.unlock_all_cars,
		&"game/catch_up": d.catch_up,
		&"controls/deadzone": d.deadzone,
		&"controls/gamepad": _copy(ROUTER.GAMEPAD_LAYOUT),
	}
	for id in KEYBOARDS:
		f[StringName("controls/" + id)] = _copy(ROUTER.KEYBOARD_LAYOUTS[id])
	for slot in PLAYERS:
		f[player_key(slot, &"easy_drive")] = d.easy_drive
		f[player_key(slot, &"steering_help")] = d.steering_help
		f[player_key(slot, &"rumble")] = d.rumble
		f[player_key(slot, &"skin_tone")] = d.skin_tone
		f[player_key(slot, &"outfit")] = d.outfit
	return f


## The value made safe for `key`, or null if it can't be used at all.
func _clean(key: StringName, value: Variant) -> Variant:
	var d: SettingsDefaults = DEFAULTS
	var fallback: Variant = _factory[key]
	var name := String(key).get_slice("/", 1)
	match typeof(fallback):
		TYPE_BOOL:
			return bool(value) if value is bool or value is int else null
		TYPE_FLOAT:
			if not (value is float or value is int):
				return null
			if name == "deadzone":
				return clampf(float(value), 0.1, 0.4)
			return clampf(float(value), 0.0, 1.0)
		TYPE_INT:
			# Weather was an on/off switch before it had Surprise: on is now
			# Surprise (the default), off stays off.
			if name == "weather" and value is bool:
				return 1 if value else 0  # WeatherDef.Mode.SURPRISE, OFF
			if not (value is int or value is float):
				return null
			var n := int(value)
			match name:
				"laps":
					return n if d.lap_choices.has(n) else _nearest(d.lap_choices, n)
				"ai_count":
					return clampi(n, 0, GAME.MAX_AI)
				"skin_tone":
					return clampi(n, 0, SKIN_TONE_COUNT - 1)
				"outfit":
					return clampi(n, 0, OUTFIT_COUNT - 1)
				_:
					return clampi(n, 0, 2)  # three-way choices
		TYPE_STRING:
			if name == "quality":
				return value if value is String and value in ["", "low", "medium", "high"] else null
			return value if value is String else null
		TYPE_DICTIONARY:
			return _clean_layout(key, value)
	return null


## A layout must name every action, with at least one binding of the right
## shape each; otherwise the whole layout is refused.
func _clean_layout(key: StringName, value: Variant) -> Variant:
	if not value is Dictionary:
		return null
	var gamepad := key == &"controls/gamepad"
	var clean := {}
	for action_name in ROUTER.ACTIONS:
		var bindings: Variant = value.get(action_name)
		if not bindings is Array or bindings.is_empty():
			return null
		var list := []
		for b: Variant in bindings:
			if gamepad:
				if not (b is Array and b.size() == 3 and b[0] in ["button", "axis"]):
					return null
				list.append([String(b[0]), int(b[1]), float(b[2])])
			else:
				if not (b is int or b is float) or int(b) <= 0:
					return null
				list.append(int(b))
		clean[action_name] = list
	return clean


static func _nearest(choices: Array[int], n: int) -> int:
	var best := choices[0]
	for c in choices:
		if absi(c - n) < absi(best - n):
			best = c
	return best


static func _copy(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return value.duplicate(true)
	return value
