class_name LifeSounds
extends Node
## Far-off sounds of the background life (ambient life plan, phase L3): a
## plane's drone as a flypast goes over, a splash as a dolphin or fish drops
## back into the water, a gull call from a flock overhead.
##
## They follow the game's split-screen rule (Sfx): nothing is a 3D sound;
## each plays once through the Effects bus at a level set by its distance to
## the nearest player, silent beyond MAX_RANGE. At most one life sound plays
## at a time, and the bank keeps them 10 dB under the racer sounds.

const SOUNDS: Array[StringName] = [&"life_plane", &"life_splash", &"life_gull"]
## Heard within this many metres of a player, full level inside FULL_RANGE.
const MAX_RANGE := 40.0
const FULL_RANGE := 10.0
## Seconds between looks round for something to hear.
const CHECK_EVERY := 0.25
## Chance per look that a gull flock in range calls.
const GULL_CHANCE := 0.08
const GULLS: Array[String] = ["gull", "seabird", "tern", "cockatoo"]

var _life: Life
var _wait := 0.0
var _last_y := {}
var _rng := RandomNumberGenerator.new()


func setup(life: Life) -> void:
	_life = life
	_rng.seed = 4242


## Level for a sound `distance` metres from the nearest player: 1 near, 0 past MAX_RANGE.
static func gain_at(distance: float) -> float:
	return 1.0 - smoothstep(FULL_RANGE, MAX_RANGE, distance)


## Whether a life sound is playing now (only one may).
static func any_playing() -> bool:
	for id in SOUNDS:
		if Sfx.voices_playing(id) > 0:
			return true
	return false


## Plays `id` for something `distance` metres away, unless another life
## sound is playing or it is out of range. Returns whether it started.
static func try_play(id: StringName, distance: float) -> bool:
	if any_playing():
		return false
	var gain := gain_at(distance)
	if gain <= 0.05:
		return false
	return Sfx.play(id, gain)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _life == null:
		return
	_wait = CHECK_EVERY
	var ears := _listeners()
	if ears.is_empty():
		return
	var t := Life.clock
	var best_id := &""
	var best_d := INF
	for r in _life.records.size():
		var rec := _life.records[r]
		var motion: String = rec["motion"]
		if motion == "flypast":
			if LifeMotion.is_shown(rec, 0, t):
				var d := _nearest(ears, LifeMotion.position(rec, 0, t))
				if d < best_d and d <= MAX_RANGE:
					best_d = d
					best_id = &"life_plane"
		elif motion == "leap":
			for i in rec["count"]:
				var p := LifeMotion.position(rec, i, t)
				var key := Vector2i(r, i)
				var was: float = _last_y.get(key, p.y)
				_last_y[key] = p.y
				# Dropping back through the surface.
				if was > 0.2 and p.y <= 0.2:
					var d := _nearest(ears, p)
					if d < best_d and d <= MAX_RANGE:
						best_d = d
						best_id = &"life_splash"
		elif motion == "circle" and String(rec["kind"]) in GULLS:
			if _rng.randf() < GULL_CHANCE:
				for i in rec["count"]:
					var d := _nearest(ears, LifeMotion.position(rec, i, t))
					if d < best_d and d <= MAX_RANGE:
						best_d = d
						best_id = &"life_gull"
	if best_id != &"":
		try_play(best_id, best_d)


func _listeners() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for node in Sfx.listeners:
		if is_instance_valid(node) and node.is_inside_tree():
			out.append(node.global_position)
	if out.is_empty() and is_inside_tree():
		var camera := get_viewport().get_camera_3d()
		if camera:
			out.append(camera.global_position)
	return out


func _nearest(ears: Array[Vector3], p: Vector3) -> float:
	var best := INF
	var world := p
	if _life.is_inside_tree():
		world = _life.global_transform * p
	for e in ears:
		best = minf(best, e.distance_to(world))
	return best
