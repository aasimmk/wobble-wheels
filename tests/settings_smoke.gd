extends Node
## Headless checks for the Settings store (audio and settings plan, S1, C1).
## Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/settings_smoke.tscn
## Uses its own file under user:// and puts the real settings back after.
## Also checks the settings screen's grouping: every setting has a control
## on exactly one page, the page it belongs to, and every row has a name.
## "Reset everything" on the Grown-ups page also empties the star bank (its
## own test file) and turns "Unlock all cars" off.

const TEST_PATH := "user://settings_smoke.cfg"
const BANK_TEST_PATH := "user://settings_smoke_stars.cfg"
const TROPHY_TEST_PATH := "user://settings_smoke_trophies.cfg"
## Which page of the settings screen each setting lives on.
const PAGE_KEYS := {
	SettingsScreen.SOUND: [&"sound/music_volume", &"sound/effects_volume", &"sound/mute_in_background"],
	SettingsScreen.RACE: [&"game/laps", &"game/ai_count", &"game/opponent_speed", &"game/race_speed"],
	SettingsScreen.PLAYERS: [&"player1/easy_drive", &"player1/steering_help", &"player1/rumble",
		&"player2/easy_drive", &"player2/steering_help", &"player2/rumble",
		&"player1/skin_tone", &"player2/skin_tone", &"player1/outfit", &"player2/outfit", &"game/split_vertical"],
	SettingsScreen.GROWN_UPS: [&"game/quality", &"system/window_mode", &"game/calm_screen", &"system/check_updates",
		&"game/unlock_all_cars", &"game/catch_up", &"game/weather"],
	SettingsScreen.KEYS: [&"controls/deadzone", &"controls/keyboard_left", &"controls/keyboard_right", &"controls/gamepad"],
}

var _failures := 0


func _ready() -> void:
	var real_path := Settings.path
	Settings.path = TEST_PATH
	_remove_test_file()
	_check_defaults()
	_check_round_trip()
	_check_clamping()
	_check_bad_files()
	_check_effects()
	await _check_easy_drive()
	await _check_screen()
	_remove_test_file()
	Settings.path = real_path
	Settings.load_file()
	print("settings_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


## No file: every key holds its factory value.
func _check_defaults() -> void:
	print("  [defaults]")
	Settings.load_file()
	var same := true
	for key in Settings.keys():
		same = same and Settings.get_value(key) == Settings.factory(key)
	_expect(same, "a missing file gives every default (%d keys)" % Settings.keys().size())
	_expect(is_equal_approx(Settings.get_value(&"sound/music_volume"), 0.6), "music 60%")
	_expect(is_equal_approx(Settings.get_value(&"sound/effects_volume"), 0.8), "effects 80%")
	_expect(Settings.get_value(&"game/laps") == 3 and Settings.get_value(&"game/ai_count") == 4, "3 laps, 4 AI cars")
	_expect(Settings.player(1, &"steering_help") == 1 and Settings.player(1, &"rumble") == 1, "medium help, gentle rumble")
	_expect(Settings.get_value(&"controls/keyboard_left") == InputRouter.KEYBOARD_LAYOUTS["keyboard_left"], "factory key layout")
	_expect(Settings.get_value(&"game/catch_up") == true, "split-screen catch-up on by default")
	_expect(Settings.get_value(&"game/weather") == WeatherDef.Mode.SURPRISE, "weather on Surprise by default")


## Values survive save and load; set_value emits changed once.
func _check_round_trip() -> void:
	print("  [round trip]")
	var seen: Array[StringName] = []
	var listener := func(key: StringName) -> void: seen.append(key)
	Settings.changed.connect(listener)
	Settings.set_value(&"sound/music_volume", 0.25)
	Settings.set_value(&"sound/music_volume", 0.25)
	Settings.changed.disconnect(listener)
	_expect(seen.size() == 1 and seen[0] == &"sound/music_volume", "changed fires once per real change")
	Settings.set_value(&"game/laps", 5)
	Settings.set_value(&"player2/easy_drive", true)
	Settings.set_value(&"game/split_vertical", true)
	Settings.set_value(&"game/catch_up", false)
	InputRouter.rebind_key("keyboard_left", "accelerate", KEY_I)
	_expect(Settings.save() == OK, "save writes the file")
	Settings.reset_all()
	_expect(Settings.get_value(&"game/laps") == 3, "reset_all restores defaults")
	Settings.load_file()
	_expect(is_equal_approx(Settings.get_value(&"sound/music_volume"), 0.25), "music volume reloads")
	_expect(Settings.get_value(&"game/laps") == 5, "laps reload")
	_expect(Settings.player(1, &"easy_drive") == true and Settings.player(0, &"easy_drive") == false, "per-player values reload separately")
	_expect(Settings.get_value(&"controls/keyboard_left")["accelerate"] == [KEY_I], "a rebound key reloads")
	_expect(Settings.get_value(&"game/catch_up") == false, "catch-up off reloads")
	Settings.reset_all()


## Out-of-range values are clamped, wrong types refused.
func _check_clamping() -> void:
	print("  [clamping]")
	Settings.set_value(&"sound/music_volume", 4.0)
	_expect(Settings.get_value(&"sound/music_volume") == 1.0, "volume 400% clamps to 100%")
	Settings.set_value(&"game/laps", 0)
	_expect(Settings.get_value(&"game/laps") == 1, "laps 0 becomes 1")
	Settings.set_value(&"game/laps", 4)
	_expect(Settings.DEFAULTS.lap_choices.has(Settings.get_value(&"game/laps")), "laps 4 snaps to an offered choice")
	Settings.set_value(&"player2/skin_tone", 9)
	_expect(Settings.player(1, &"skin_tone") == Settings.SKIN_TONE_COUNT - 1, "skin tone 9 clamps to the darkest offered")
	_expect(Game.skin_tones[1] == Settings.SKIN_TONE_COUNT - 1, "Game follows the saved skin tone")
	Settings.set_value(&"player2/skin_tone", Settings.factory(&"player2/skin_tone"))
	Settings.set_value(&"game/ai_count", 99)
	_expect(Settings.get_value(&"game/ai_count") == Game.MAX_AI, "AI count capped at %d" % Game.MAX_AI)
	Settings.set_value(&"controls/deadzone", 0.9)
	_expect(Settings.get_value(&"controls/deadzone") == 0.4, "deadzone capped at 0.4")
	Settings.set_value(&"player1/rumble", -3)
	_expect(Settings.player(0, &"rumble") == 0, "rumble -3 becomes off")
	Settings.set_value(&"sound/music_volume", "loud")
	_expect(Settings.get_value(&"sound/music_volume") == 1.0, "a string volume is refused")
	Settings.set_value(&"game/weather", 7)
	_expect(Settings.get_value(&"game/weather") == WeatherDef.Mode.ALWAYS, "weather 7 clamps to Always")
	Settings.set_value(&"controls/gamepad", {"accelerate": []})
	_expect(Settings.get_value(&"controls/gamepad") == InputRouter.GAMEPAD_LAYOUT, "a layout missing actions is refused")
	Settings.reset_all()


## Hand-edited, corrupt and older or newer files never error.
func _check_bad_files() -> void:
	print("  [bad files]")
	# A file from before Surprise saved weather as on or off.
	_write("[meta]\nversion=1\n[game]\nweather=false\n")
	Settings.load_file()
	_expect(Settings.get_value(&"game/weather") == WeatherDef.Mode.OFF, "an old weather=false loads as Off")
	_write("[meta]\nversion=1\n[game]\nweather=true\n")
	Settings.load_file()
	_expect(Settings.get_value(&"game/weather") == WeatherDef.Mode.SURPRISE, "an old weather=true loads as Surprise")
	_write("[meta]\nversion=1\n[sound]\nmusic_volume=4.0\n[game]\nlaps=0\nai_count=\"many\"\n")
	Settings.load_file()
	_expect(Settings.get_value(&"sound/music_volume") == 1.0, "hand-edited 400% volume loads as 100%")
	_expect(Settings.get_value(&"game/laps") == 1, "hand-edited 0 laps loads as 1")
	_expect(Settings.get_value(&"game/ai_count") == 4, "a nonsense AI count falls back to the default")
	_write("this is { not a config file ]]]")
	Settings.load_file()
	_expect(Settings.get_value(&"game/laps") == 3, "a corrupt file gives defaults")
	_write("[sound]\nmusic_volume=0.3\n")
	Settings.load_file()
	_expect(is_equal_approx(Settings.get_value(&"sound/music_volume"), 0.3), "a file with no version keeps what fits")
	_expect(Settings.get_value(&"game/laps") == 3, "and defaults what it lacks")
	_write("[meta]\nversion=99\n[sound]\nmusic_volume=0.3\n")
	Settings.load_file()
	_expect(is_equal_approx(Settings.get_value(&"sound/music_volume"), 0.6), "a file from a newer version is ignored")
	Settings.reset_all()


## Each setting reaches what it controls.
func _check_effects() -> void:
	print("  [effects]")
	Settings.set_value(&"game/laps", 2)
	Settings.set_value(&"game/ai_count", 1)
	Settings.set_value(&"game/opponent_speed", 0)
	Settings.set_value(&"game/split_vertical", true)
	_expect(Game.laps == 2 and Game.ai_count == 1 and Game.split_vertical, "laps, AI count and split reach Game")
	_expect(is_equal_approx(Game.ai_speed, Settings.DEFAULTS.opponent_speed_scales[0]), "slow opponents scale the AI (%.2f)" % Game.ai_speed)
	Settings.set_value(&"player1/rumble", 0)
	Settings.set_value(&"player2/rumble", 2)
	_expect(InputRouter.rumble_scale(0) == 0.0 and InputRouter.rumble_scale(1) == 1.0, "rumble off and strong per player")
	Settings.set_value(&"player1/steering_help", 2)
	var car: Car = preload("res://game/cars/car.tscn").instantiate()
	car.player_slot = 0
	_expect(car.get_assist() == Car.ASSIST_LEVELS.levels[2], "high steering help picks the high assist set")
	car.player_slot = -1
	_expect(car.get_assist() == null, "AI cars ignore steering help")
	Settings.set_value(&"game/race_speed", 2)
	var fast: float = Settings.DEFAULTS.race_speed_scales[2]
	_expect(is_equal_approx(Game.race_speed, fast) and is_equal_approx(car.get_max_speed(), car.stats.max_speed * fast),
		"fast race speed raises every car's top speed (x%.2f, %.1f m/s)" % [Game.race_speed, car.get_max_speed()])
	# A fast world (the arenas) on Fast stays at the Fast pace.
	car.world_speed_scale = 1.2
	_expect(is_equal_approx(car.get_max_speed(), car.stats.max_speed * fast),
		"a fast world on Fast is capped at the Fast pace (%.1f m/s)" % car.get_max_speed())
	Settings.set_value(&"game/race_speed", 1)
	_expect(is_equal_approx(car.get_max_speed(), car.stats.max_speed * 1.2),
		"a fast world on Normal runs at its own scale (%.1f m/s)" % car.get_max_speed())
	car.world_speed_scale = 1.0
	Settings.set_value(&"game/race_speed", 0)
	_expect(Game.race_speed < 1.0 and car.get_max_speed() < car.stats.max_speed, "slow race speed lowers it (x%.2f)" % Game.race_speed)
	Settings.set_value(&"game/race_speed", 7)
	_expect(Settings.get_value(&"game/race_speed") == 2, "race speed clamps to the three choices")
	car.free()
	for bus: StringName in [&"Music", &"Effects"]:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			Settings.set_value(&"sound/music_volume" if bus == &"Music" else &"sound/effects_volume", 0.5)
			_expect(is_equal_approx(AudioServer.get_bus_volume_linear(index), 0.5), "%s bus follows its slider" % bus)
	Settings.reset_all()


## Easy drive: the car accelerates by itself and stops for the brake.
func _check_easy_drive() -> void:
	print("  [easy drive]")
	Game.player_count = 1
	_expect(InputRouter.throttle(0) == 0.0, "off: no throttle without a key")
	Settings.set_value(&"player1/easy_drive", true)
	_expect(InputRouter.throttle(0) == 1.0, "on: full throttle with no key")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_S
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	_expect(InputRouter.throttle(0) == 0.0 and InputRouter.brake(0) == 1.0, "on: braking stops the throttle")
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame
	Settings.reset_all()
	_expect(not Settings.player(0, &"easy_drive") and not Settings.player(1, &"easy_drive"), "off by default for both players")
	# Split-screen: each player's own choice, never the other's.
	Game.player_count = 2
	InputRouter.use_versus_defaults()
	Settings.set_value(&"player2/easy_drive", true)
	_expect(InputRouter.throttle(1) == 1.0 and InputRouter.throttle(0) == 0.0, "2P: P2's easy drive leaves P1 alone")
	ev = InputEventKey.new()
	ev.physical_keycode = KEY_DOWN
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	_expect(InputRouter.throttle(1) == 0.0 and InputRouter.brake(1) == 1.0, "2P: P2's brake (Down) overrides easy drive")
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame
	_expect(InputRouter.throttle(1) == 1.0, "2P: letting go of the brake drives on")
	Settings.reset_all()
	# The Players page: one On/Off tile per player, and a press flips only
	# that player's setting and its picture.
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	screen.show_page(SettingsScreen.PLAYERS)
	await get_tree().process_frame
	var toggles: Array[BigButton] = []
	for node in screen.find_children("*", "BigButton", true, false):
		var b := node as BigButton
		if b.is_visible_in_tree() and b.icon_kind in [&"check", &"cross"]:
			toggles.append(b)
	_expect(toggles.size() == 2 and toggles.all(func(b: BigButton) -> bool: return b.icon_kind == &"cross"),
		"Players page: two easy drive tiles, both showing off (%d)" % toggles.size())
	if toggles.size() == 2:
		toggles[1].pressed.emit()
		await get_tree().process_frame
		_expect(Settings.player(1, &"easy_drive") and not Settings.player(0, &"easy_drive"), "P2's tile turns on only P2's easy drive")
		_expect(toggles[1].icon_kind == &"check" and toggles[0].icon_kind == &"cross", "P2's tile shows a tick, P1's still a cross")
		toggles[1].pressed.emit()
		_expect(not Settings.player(1, &"easy_drive"), "a second press turns it off again")
	screen.queue_free()
	await get_tree().process_frame
	Game.player_count = 1
	InputRouter.use_solo_defaults()
	Settings.reset_all()


## The settings screen groups every setting on one page, and every row
## carries a plain name a grown-up can read.
func _check_screen() -> void:
	print("  [screen]")
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	_expect(screen.page_count() == PAGE_KEYS.size(), "settings has %d pages" % PAGE_KEYS.size())
	var found: Dictionary[StringName, int] = {}
	for page in screen.page_count():
		var shown := screen.keys_on_page(page)
		var wanted: Array = PAGE_KEYS[page]
		var same := shown.size() == wanted.size()
		for key in wanted:
			same = same and shown.has(key)
		_expect(same, "page %d shows %s (has %s)" % [page, wanted, shown])
		for key in shown:
			found[key] = found.get(key, 0) + 1
		var names := screen.row_names(page)
		var named := not names.is_empty()
		for label in names:
			named = named and label.text.strip_edges() != ""
		_expect(named, "page %d: all %d rows have a name" % [page, names.size()])
	var missing: Array[StringName] = []
	for key in Settings.keys():
		if found.get(key, 0) != 1:
			missing.append(key)
	_expect(missing.is_empty(), "every setting is on exactly one page%s" % ("" if missing.is_empty() else " (not: %s)" % [missing]))
	var captions := true
	for tab in screen.tabs():
		captions = captions and tab.caption != ""
	_expect(captions, "every tab has a name")

	# Grown-ups: the catch-up row is a picture and an on/off tile.
	screen.show_page(SettingsScreen.GROWN_UPS)
	await get_tree().process_frame
	var catch_tile: BigButton = null
	for node in screen.find_children("*", "Icon", true, false):
		var icon := node as Icon
		if icon.kind == &"catch_up" and icon.is_visible_in_tree():
			var head := icon.get_parent()
			catch_tile = head.get_parent().get_child(head.get_index() + 1) as BigButton
	_expect(catch_tile != null and catch_tile.icon_kind == &"check" and catch_tile.focus_mode == Control.FOCUS_ALL,
		"Grown-ups: the catch-up picture has an on tile a pad can reach")
	if catch_tile:
		catch_tile.pressed.emit()
		await get_tree().process_frame
		_expect(not Settings.get_value(&"game/catch_up") and catch_tile.icon_kind == &"cross",
			"pressing it turns catch-up off and shows a cross")
	Settings.reset_all()

	var bank_path := StarBank.path
	StarBank.path = BANK_TEST_PATH
	StarBank.add(42)
	var trophy_path := Trophies.path
	Trophies.path = TROPHY_TEST_PATH
	Trophies.record("greybox_01", 1)
	Trophies.record("paris", 3)
	Settings.set_value(&"game/unlock_all_cars", true)
	screen.reset_everything()
	_expect(StarBank.total == 0 and not Settings.get_value(&"game/unlock_all_cars"),
		"Reset everything empties the star bank and turns Unlock all cars off")
	_expect(Trophies.place("greybox_01") == 0 and Trophies.place("paris") == 0,
		"Reset everything clears the trophies (review G5)")
	StarBank.load_file()
	_expect(StarBank.total == 0, "the emptied bank is saved")
	Trophies.load_file()
	_expect(Trophies.best.is_empty(), "the emptied trophy case is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BANK_TEST_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TROPHY_TEST_PATH))
	StarBank.path = bank_path
	StarBank.load_file()
	Trophies.path = trophy_path
	Trophies.load_file()
	screen.free()


func _write(text: String) -> void:
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func _expect(ok: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		_failures += 1
