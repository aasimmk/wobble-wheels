extends Node
## Sound effects (audio and settings plan, part A). Plays sounds by id from
## game/audio/sound_bank.tres on pooled players, with per-sound voice caps, rate
## limits and a small random pitch shift.
##
## Each racer kind has its own engine voice (Car.engine_sound: a car's
## engine, a truck's big engine, a flyer's wind, a jetpack's jet) and its own
## boost and landing sounds (racers plan, A7).
##
## Split-screen listening (A2): nothing is a 3D sound, so two cameras never
## hear a sound twice. A player's own car plays at full level; anything else
## is faded by its distance to the nearest listener (the player cars, or the
## camera in a race with no players). Only the MAX_ENGINES nearest engines
## sound at once.
##
## Audio never changes the simulation.

const BANK: SoundBank = preload("res://game/audio/sound_bank.tres")
## Engines heard at once, nearest first (players' own always count).
const MAX_ENGINES := 4
## Distance fade for positional sounds: full level inside NEAR, silent past FAR.
const NEAR := 8.0
const FAR := 70.0
## Engine pitch at a standstill and at top speed.
const ENGINE_PITCH_IDLE := 0.7
const ENGINE_PITCH_TOP := 1.75
## Wind rush on a player's car: starts at this fraction of top speed, rises
## in pitch with speed, and swells by WIND_BOOST on a boost pad.
const WIND_FROM := 0.35
const WIND_PITCH_SLOW := 0.85
const WIND_PITCH_FAST := 1.2
const WIND_BOOST := 1.25
## Racers plan (A7): the engine loop each `Car.engine_sound` plays, and its
## pitch at a standstill and at top speed.
const ENGINE_LOOPS := {
	&"engine": [&"engine_loop", ENGINE_PITCH_IDLE, ENGINE_PITCH_TOP],
	&"big_engine": [&"big_engine_loop", 0.6, 1.35],
	&"wind": [&"wind_loop", 0.8, 1.3],
	&"jet": [&"jet_loop", 0.85, 1.25],
}
## Event sounds with a version per racer kind: "<id>_<suffix>" replaces the
## car's sound, so a child hears their own racer in split-screen.
const KIND_SUFFIX := {RacerKind.TRUCK: "truck", RacerKind.FLYER: "flyer", RacerKind.JETPACK: "jet"}
const KIND_EVENTS: Array[StringName] = [&"boost", &"land"]

## Where positional sounds are heard from.
var listeners: Array[Node3D] = []

var _voices: Dictionary[StringName, Array] = {}
var _last_played: Dictionary[StringName, float] = {}
var _engines: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for def in BANK.sounds:
		var pool: Array[AudioStreamPlayer] = []
		for i in def.max_voices:
			var player := AudioStreamPlayer.new()
			player.bus = def.bus
			add_child(player)
			pool.append(player)
		_voices[def.id] = pool


## Play a sound by id. `gain` is 0..1. With `at`, the sound fades with its
## distance from the nearest listener. Returns false if it was dropped (rate
## limit, every voice busy, too far, or an unknown id).
func play(id: StringName, gain := 1.0, at: Variant = null) -> bool:
	var def := BANK.find(id)
	if def == null or def.streams.is_empty():
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if def.cooldown > 0.0 and now - _last_played.get(id, -INF) < def.cooldown:
		return false
	if at is Vector3:
		gain *= distance_gain(at)
	if gain < 0.05:
		return false
	var player := _free_voice(id)
	if player == null:
		return false
	_last_played[id] = now
	player.stream = def.streams[randi() % def.streams.size()]
	player.volume_db = def.volume_db + linear_to_db(clampf(gain, 0.0, 1.0))
	player.pitch_scale = 1.0 + randf_range(-def.pitch_jitter, def.pitch_jitter)
	player.play()
	return true


## Menu sounds.
func play_ui(id: StringName) -> void:
	play(id)


## How many copies of a sound are playing now.
func voices_playing(id: StringName) -> int:
	var count := 0
	for player: AudioStreamPlayer in _voices.get(id, []):
		count += 1 if player.playing else 0
	return count


## 1 near a listener, fading to 0 at FAR metres. 1 with no listeners.
func distance_gain(at: Vector3) -> float:
	var nearest := INF
	for listener in listeners:
		if is_instance_valid(listener) and listener.is_inside_tree():
			nearest = minf(nearest, listener.global_position.distance_to(at))
	if nearest == INF:
		return 1.0
	return 1.0 - smoothstep(NEAR, FAR, nearest)


## Give a car its engine and skid voices and its event sounds. A player's own
## car plays at full level; others by distance.
func attach_car(car: Car) -> void:
	car.fx.connect(_on_car_fx.bind(car))
	var engine := AudioStreamPlayer.new()
	engine.bus = &"Engines"
	engine.stream = BANK.find(engine_loop_id(car.engine_sound)).streams[0]
	engine.volume_db = -80.0
	car.add_child(engine)
	engine.play()
	var skid := AudioStreamPlayer.new()
	skid.bus = &"Effects"
	skid.stream = BANK.find(&"skid_loop").streams[0]
	skid.volume_db = -80.0
	car.add_child(skid)
	skid.play()
	# Air rushing past: only on a player's own car, rising with speed, so a
	# fast car sounds fast. AI cars stay as they were.
	var wind: AudioStreamPlayer = null
	var voices: Array = [engine, skid]
	if car.player_slot >= 0:
		wind = AudioStreamPlayer.new()
		wind.bus = &"Effects"
		wind.stream = BANK.find(&"wind_loop").streams[0]
		wind.volume_db = -80.0
		car.add_child(wind)
		wind.play()
		voices.append(wind)
	_engines.append({"car": car, "engine": engine, "skid": skid, "wind": wind, "sound": car.engine_sound})
	car.tree_exiting.connect(_release_players.bind(voices))


## Countdown beeps, GO, lap, final lap, finish and wrong-way sounds for the
## players' own events.
func watch_race(race: RaceManager) -> void:
	race.countdown_tick.connect(func(n: int) -> void: play(&"countdown_beep" if n > 0 else &"go"))
	race.lap_started.connect(func(r: Racer, lap: int) -> void:
		if r.is_human() and lap > 1:
			play(&"lap"))
	race.final_lap.connect(func(r: Racer) -> void:
		if r.is_human():
			play(&"final_lap"))
	race.racer_finished.connect(func(r: Racer) -> void:
		if r.is_human():
			play(&"finish_jingle"))
	race.wrong_way_changed.connect(func(r: Racer) -> void:
		if r.is_human() and r.wrong_way:
			play(&"wrong_way"))


## Engines currently allowed to sound (for tests).
func audible_engines() -> int:
	var count := 0
	for e in _engines:
		count += 1 if (e["engine"] as AudioStreamPlayer).volume_db > -60.0 else 0
	return count



## Let go of every stream at exit so none is reported as leaked.
func _exit_tree() -> void:
	silence()


## Stop every effect, engine and skid voice and drop their streams.
func silence() -> void:
	for player in find_children("*", "AudioStreamPlayer", true, false):
		(player as AudioStreamPlayer).stop()
		(player as AudioStreamPlayer).stream = null
	for e in _engines:
		_release_players([e["engine"], e["skid"], e["wind"]])


## Stop a car's loops when it leaves the tree so no playback outlives it.
func _release_players(players: Array) -> void:
	for player: AudioStreamPlayer in players:
		if player != null and is_instance_valid(player):
			player.stop()
			player.stream = null


func _process(_delta: float) -> void:
	# A car that has left the tree (race torn down, not yet freed) has no
	# position to read; its voices were already released on tree_exiting.
	_engines = _engines.filter(func(e: Dictionary) -> bool:
		return is_instance_valid(e["car"]) and (e["car"] as Car).is_inside_tree())
	if _engines.is_empty():
		return
	var paused := get_tree().paused
	var order: Array[Dictionary] = _engines.duplicate()
	var keys := {}
	for e in order:
		var car: Car = e["car"]
		keys[car] = -1.0 if car.player_slot >= 0 else _listener_distance(car.ball.global_position)
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return keys[a["car"]] < keys[b["car"]])
	for i in order.size():
		var e := order[i]
		var car: Car = e["car"]
		var engine: AudioStreamPlayer = e["engine"]
		var skid: AudioStreamPlayer = e["skid"]
		var gain := 0.0
		if not paused and i < MAX_ENGINES:
			gain = 1.0 if car.player_slot >= 0 else distance_gain(car.ball.global_position)
		var speed := car.get_speed_ratio()
		if e["sound"] != car.engine_sound:
			# The racer changed (apply_def after attach): swap its engine voice.
			e["sound"] = car.engine_sound
			engine.stream = BANK.find(engine_loop_id(car.engine_sound)).streams[0]
			engine.play()
		var loop: Array = ENGINE_LOOPS.get(car.engine_sound, ENGINE_LOOPS[&"engine"])
		engine.pitch_scale = lerpf(loop[1], loop[2], speed) + 0.08 * car.throttle
		var engine_gain := gain * (0.55 + 0.45 * speed)
		engine.volume_db = BANK.find(loop[0]).volume_db + linear_to_db(engine_gain) if engine_gain > 0.01 else -80.0
		var skid_gain := gain * (1.0 if car.is_drifting() else 0.0)
		skid.volume_db = move_toward(skid.volume_db, linear_to_db(skid_gain) - 6.0 if skid_gain > 0.01 else -80.0, 4.0)
		var wind: AudioStreamPlayer = e["wind"]
		if wind:
			# A flyer's engine already is the wind: no second rush on top.
			var rush := 0.0 if car.engine_sound == &"wind" else wind_gain(speed, car.is_boosting()) * gain
			wind.pitch_scale = lerpf(WIND_PITCH_SLOW, WIND_PITCH_FAST, speed)
			wind.volume_db = move_toward(wind.volume_db,
				BANK.find(&"wind_loop").volume_db + linear_to_db(rush) if rush > 0.01 else -80.0, 3.0)


## How loud a player's wind rush is at `speed_ratio` (0..1): silent below
## WIND_FROM, full at top speed, a little more while boosting.
static func wind_gain(speed_ratio: float, boosting: bool) -> float:
	var rush := smoothstep(WIND_FROM, 1.0, speed_ratio)
	return minf(rush * (WIND_BOOST if boosting else 1.0), WIND_BOOST)


func _listener_distance(at: Vector3) -> float:
	var nearest := INF
	for listener in listeners:
		if is_instance_valid(listener) and listener.is_inside_tree():
			nearest = minf(nearest, listener.global_position.distance_to(at))
	return nearest if nearest < INF else 0.0


## The sound bank id of the engine loop for an engine sound name.
static func engine_loop_id(engine_sound: StringName) -> StringName:
	var loop: Array = ENGINE_LOOPS.get(engine_sound, ENGINE_LOOPS[&"engine"])
	return loop[0]


## The sound `id` makes for a racer of `kind`: its own boost or landing
## sound when it has one, else the shared sound.
static func event_id(id: StringName, kind: StringName) -> StringName:
	if KIND_EVENTS.has(id) and KIND_SUFFIX.has(kind):
		var own := StringName("%s_%s" % [id, KIND_SUFFIX[kind]])
		if BANK.find(own) != null:
			return own
	return id


func _on_car_fx(id: StringName, strength: float, car: Car) -> void:
	id = event_id(id, car.kind)
	var gain := 0.5 + 0.5 * strength
	if car.player_slot >= 0:
		play(id, gain)
	else:
		play(id, gain, car.ball.global_position)


func _free_voice(id: StringName) -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _voices.get(id, []):
		if not player.playing:
			return player
	return null
