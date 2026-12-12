extends Node
## Headless checks for sound (audio and settings plan, A1–A4 and M). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/audio_smoke.tscn
## Headless uses the Dummy audio driver: players "play" and report it, but
## loudness and peaks need a windowed run.
## Racers plan (A7): every kind's engine loop loads and loops, trucks,
## flyers and jetpack heroes get their own boost and landing sounds, and in
## a race of each kind (every race is one kind) each racer plays that kind's
## engine.

const BUSES: Array[StringName] = [&"Master", &"Music", &"Effects", &"Engines", &"UI", &"Tunnel"]

var _failures := 0
var _race_checked := false


func _ready() -> void:
	_check_bank()
	_check_buses()
	_check_limits()
	_race_checked = false
	await _check_race_voices()
	_expect(_race_checked, "the 6-car race check ran to the end")
	await _check_music()
	print("audio_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


## Every id resolves to a stream; every sound named in the manifest is used.
func _check_bank() -> void:
	print("  [bank]")
	var ok := true
	for def in Sfx.BANK.sounds:
		ok = ok and not def.streams.is_empty() and def.streams.all(func(s: AudioStream) -> bool: return s != null)
		ok = ok and AudioServer.get_bus_index(def.bus) >= 0
	_expect(ok, "%d sounds, every one with a stream and a real bus" % Sfx.BANK.sounds.size())
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/manifest.json"))
	var missing: Array[String] = []
	for entry: Dictionary in manifest["sounds"]:
		var id := StringName(entry["id"])
		if String(id).begins_with("music_") or String(id).begins_with("ambient_"):
			continue
		if Sfx.BANK.find(id) == null:
			missing.append(id)
	_expect(missing.is_empty(), "every effect in the manifest is in the bank %s" % [missing])
	var loops := true
	for id: StringName in [&"engine_loop", &"skid_loop", &"wind_loop"]:
		var wav := Sfx.BANK.find(id).streams[0] as AudioStreamWAV
		loops = loops and wav != null and wav.loop_mode != AudioStreamWAV.LOOP_DISABLED
	_expect(loops, "engine, skid and wind sounds loop")
	var kind_loops := true
	for engine_sound: StringName in Sfx.ENGINE_LOOPS:
		var def := Sfx.BANK.find(Sfx.engine_loop_id(engine_sound))
		var wav := def.streams[0] as AudioStreamWAV if def else null
		kind_loops = kind_loops and wav != null and wav.loop_mode != AudioStreamWAV.LOOP_DISABLED
	_expect(kind_loops, "an engine loop for every racer kind's sound %s" % [Sfx.ENGINE_LOOPS.keys()])
	var own := true
	for kind: StringName in [RacerKind.TRUCK, RacerKind.FLYER, RacerKind.JETPACK]:
		for id: StringName in Sfx.KIND_EVENTS:
			var picked := Sfx.event_id(id, kind)
			own = own and picked != id and Sfx.BANK.find(picked) != null
	_expect(own and Sfx.event_id(&"boost", RacerKind.CAR) == &"boost" and Sfx.event_id(&"star", RacerKind.TRUCK) == &"star",
		"trucks, flyers and jetpacks have their own boost and landing sounds; cars keep theirs")
	# The wind rush: silent when slow, full at top speed, a little more on a boost.
	_expect(Sfx.wind_gain(0.3, false) == 0.0 and is_equal_approx(Sfx.wind_gain(1.0, false), 1.0)
		and Sfx.wind_gain(1.0, true) > 1.0 and Sfx.wind_gain(0.7, false) > 0.2,
		"wind rises with speed (0 at 30%%, %.2f at 70%%, 1 at top, %.2f boosting)" % [Sfx.wind_gain(0.7, false), Sfx.wind_gain(1.0, true)])


func _check_buses() -> void:
	print("  [buses]")
	var ok := true
	for bus in BUSES:
		ok = ok and AudioServer.get_bus_index(bus) >= 0
	_expect(ok, "buses %s exist" % [BUSES])
	_expect(AudioServer.get_bus_send(AudioServer.get_bus_index(&"Engines")) == &"Effects", "engines go through effects")
	_expect(AudioServer.get_bus_effect_count(0) > 0 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "master has a limiter")
	Settings.set_value(&"sound/effects_volume", 0.4)
	_expect(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"UI")), 0.4), "UI follows the effects slider")
	Settings.set_value(&"sound/effects_volume", Settings.factory(&"sound/effects_volume"))


## Voice caps and rate limits hold under spam.
func _check_limits() -> void:
	print("  [limits]")
	var played := 0
	for i in 20:
		played += 1 if Sfx.play(&"star") else 0
	_expect(played == 1, "a burst of stars is rate-limited (%d played)" % played)
	var def := Sfx.BANK.find(&"car_bump")
	_expect(Sfx.voices_playing(&"car_bump") <= def.max_voices, "voices never pass the cap")
	_expect(not Sfx.play(&"no_such_sound"), "an unknown id is ignored")
	Sfx.listeners = [Node3D.new()]
	add_child(Sfx.listeners[0])
	_expect(Sfx.distance_gain(Vector3(0, 0, 5)) == 1.0 and Sfx.distance_gain(Vector3(0, 0, 200)) == 0.0, "positional sounds fade with distance")
	Sfx.listeners[0].queue_free()
	Sfx.listeners = []
	_check_life_sounds()


## Ambient life plan, L3: the plane drone, splash and gull call are in the
## bank, quieter than every racer sound, heard only within 40 m, and only one
## of them plays at a time.
func _check_life_sounds() -> void:
	var loudest_racer := INF
	for def in Sfx.BANK.sounds:
		if def.bus == &"Effects" and not String(def.id).begins_with("life_") and not String(def.id).begins_with("ui_") \
				and def.id not in [&"slider_tick", &"pause", &"unpause"]:
			loudest_racer = minf(loudest_racer, def.volume_db)
	var quiet := true
	for id in LifeSounds.SOUNDS:
		var def := Sfx.BANK.find(id)
		if def == null or def.streams.is_empty() or def.max_voices != 1 or def.volume_db >= loudest_racer or def.bus != &"Effects":
			quiet = false
	_expect(quiet, "life sounds in the bank, one voice each, below every racer sound (quietest racer %.0f dB)" % loudest_racer)
	_expect(LifeSounds.gain_at(5.0) == 1.0 and LifeSounds.gain_at(40.0) == 0.0 and LifeSounds.gain_at(60.0) == 0.0,
		"life sounds full within 10 m, silent from 40 m")
	var first := LifeSounds.try_play(&"life_plane", 5.0)
	var second := LifeSounds.try_play(&"life_gull", 5.0)
	var far := LifeSounds.try_play(&"life_splash", 45.0)
	_expect(first and not second and not far, "one life sound at a time (plane %s, then gull %s), none from 45 m (%s)" % [first, second, far])


## A 6-car race: at most MAX_ENGINES engines sound, voices stay under caps.
func _check_race_voices() -> void:
	print("  [race]")
	Game.mode = Game.Mode.RACE
	Game.player_count = 1
	Game.ai_count = 5
	Game.laps = 1
	Game.track_id = "greybox_01"
	Game.race_kind = RacerKind.CAR
	Game.car_ids[0] = ""
	await get_tree().process_frame  # root is busy while _ready() runs
	var main: Node = load(Game.RACE_SCENE).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	(main.race as RaceManager).start_now()
	var over := false
	var most := 0
	for i in 60 * 12:
		await get_tree().physics_frame
		most = maxi(most, Sfx.audible_engines())
		for def in Sfx.BANK.sounds:
			over = over or Sfx.voices_playing(def.id) > def.max_voices
	_expect(most >= 1 and most <= Sfx.MAX_ENGINES, "engines heard at once: at most %d (%d)" % [Sfx.MAX_ENGINES, most])
	_expect(not over, "no sound passes its voice cap in a 6-car race")
	var winds := 0
	for e: Dictionary in Sfx._engines:
		winds += 1 if e["wind"] != null else 0
	_expect(winds == 1, "only the player's own car has a wind voice (%d of %d cars)" % [winds, Sfx._engines.size()])
	main.queue_free()
	await get_tree().process_frame
	for kind in RacerKind.ALL:
		Game.race_kind = kind
		Game.car_ids[0] = Game.racers_of(kind)[0]
		# Trucks race only in arenas (arena plan).
		Game.track_id = "arena_ranch" if kind == RacerKind.TRUCK else "greybox_01"
		main = load(Game.RACE_SCENE).instantiate()
		get_tree().root.add_child(main)
		for i in 10:
			await get_tree().physics_frame
		var matched := 0
		var same_kind := 0
		for e: Dictionary in Sfx._engines:
			var car: Car = e["car"]
			same_kind += 1 if car.kind == kind else 0
			var want := Sfx.BANK.find(Sfx.engine_loop_id(car.engine_sound)).streams[0]
			matched += 1 if (e["engine"] as AudioStreamPlayer).stream == want else 0
		_expect(Sfx._engines.size() == 6 and matched == 6 and same_kind == 6,
			"%s race: every racer plays the %s engine (%d of %d)" % [kind, kind, matched, Sfx._engines.size()])
		main.queue_free()
		await get_tree().process_frame
	Game.race_kind = &""
	Game.car_ids[0] = ""
	Game.track_id = "greybox_01"
	_race_checked = true
	Game.mode = Game.Mode.FREE_DRIVE
	Game.ai_count = Settings.get_value(&"game/ai_count")
	Game.laps = Settings.get_value(&"game/laps")
	await get_tree().process_frame


func _check_music() -> void:
	if not has_node("/root/Music"):
		return
	print("  [music]")
	var music: Node = get_node("/root/Music")
	music.play_theme(&"menu")
	await get_tree().create_timer(1.2).timeout
	_expect(music.current_theme() == &"menu" and music.playing_count() == 1, "menu music plays alone")
	music.play_theme(&"race")
	await get_tree().create_timer(1.3).timeout
	_expect(music.current_theme() == &"race" and music.playing_count() == 1, "crossfade leaves only the race music")
	music.play_theme(&"race")
	_expect(music.playing_count() == 1, "asking for the same theme doesn't double it")
	music.set_final_lap(true)
	await get_tree().create_timer(1.2).timeout
	_expect(music.layer_level() > 0.9, "final lap brings in the extra layer")
	music.set_duck(true)
	_expect(music.is_ducked(), "the countdown ducks the music")
	music.set_duck(false)
	music.stop_all()


func _expect(ok: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		_failures += 1
