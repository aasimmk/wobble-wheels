class_name AiDriver
extends Node
## Drives the Car it is a child of along the track's racing line.
##
## Steering aims at a point a little way ahead on the line (further ahead at
## speed). Speed comes from the tightest curve in the next stretch, so the
## car lifts and brakes before corners. Each AI car keeps its own lane offset,
## which drifts slowly, so they do not drive in single file. RaceManager sets
## `pace` from the gap to the leading human (rubber-banding); the car obeys
## the same physics and CarStats as a player's.

## Seconds of no progress, with the pedal down, before backing out.
const STUCK_SECONDS := 1.2
const BACK_OUT_SECONDS := 0.8
## Passing (review G1): another car this far ahead (plus 0.5 s of speed) and
## overlapping this car's path makes the driver move over to pass it, at
## PASS_SHIFT_RATE m/s sideways, and keep PASS_CLEARANCE beside it.
const PASS_LOOK := 5.0
const PASS_LOOK_MAX := 16.0
const PASS_CLEARANCE := 0.7
const PASS_SHIFT_RATE := 3.0
const PASS_RETURN_RATE := 1.0
## Seconds the driver keeps to the side it picked once nothing is in the way.
const PASS_HOLD := 0.8

## Fraction of the car's top speed the driver aims for; set by RaceManager.
var pace := 0.92
## Lateral acceleration the driver allows in corners (m/s²). Lower is more careful.
var corner_grip := 15.0
## Fixed sideways shift from the racing line for this car (metres).
var lane := 0.0

var _car: Car
var _track: Track
var _rng := RandomNumberGenerator.new()
var _lane_drift := 0.0
var _lane_target := 0.0
var _lane_timer := 0.0
var _stuck := 0.0
var _back_out := 0.0
## Extra lane offset for passing, the side picked (-1 left, 1 right) and how
## long to keep it.
var _pass_offset := 0.0
var _pass_side := 0.0
var _pass_hold := 0.0


func setup(track: Track, seed_value: int) -> void:
	_track = track
	_rng.seed = seed_value
	lane = _rng.randf_range(-1.6, 1.6)


func _ready() -> void:
	_car = get_parent() as Car
	assert(_car != null, "AiDriver must be a child of a Car")
	_car.player_slot = -1


func _physics_process(delta: float) -> void:
	if _track == null or _car.frozen:
		return
	_update_lane(delta)
	var pos := _car.ball.global_position
	var index := _track.tracked_index(_car)
	var n := _track.sample_count()

	if _back_out > 0.0:
		_back_out -= delta
		_car.throttle = 0.0
		_car.brake = 1.0
		_car.steer_input = -_steer_towards(pos, index, n)
		return

	var speed := maxf(_car.forward_speed, 0.0)
	var blocker := _update_pass(delta, pos, index, speed)
	var ahead := roundi((6.0 + speed * 0.45) / _track.sample_spacing)
	var target := _track.racing_point((index + ahead) % n, lane + _lane_drift + _pass_offset)
	var to_target := target - pos
	var diff := angle_difference(_car.heading, atan2(-to_target.x, -to_target.z))
	_car.steer_input = clampf(-diff * 2.2, -1.0, 1.0)

	var top := _car.get_max_speed() * _car.top_speed_scale * _car.catch_up_scale
	var wanted := top * _corner_limit(index, n, speed, top)
	# Still right behind a slower car while moving over: match its speed
	# rather than shove it.
	if blocker:
		wanted = minf(wanted, maxf(blocker.forward_speed, 0.0) + 0.5)
	if _car.forward_speed > wanted + 1.0:
		_car.throttle = 0.0
		_car.brake = clampf((_car.forward_speed - wanted) / 6.0, 0.2, 1.0)
	else:
		_car.brake = 0.0
		_car.throttle = clampf(wanted / maxf(top, 0.1) + 0.15, 0.3, 1.0)
	_car.top_speed_scale = pace

	# Wedged against a wall or another car: back out briefly, then go again.
	var pushing := _car.throttle > 0.3 and absf(_car.forward_speed) < 1.0
	_stuck = _stuck + delta if pushing else 0.0
	if _stuck > STUCK_SECONDS:
		_stuck = 0.0
		_back_out = BACK_OUT_SECONDS


## Fraction of top speed that the tightest curve in the next stretch allows.
func _corner_limit(index: int, n: int, speed: float, top: float) -> float:
	var look := roundi((12.0 + speed * 1.6) / _track.sample_spacing)
	var worst := 0.0
	for k in range(2, look, 2):
		worst = maxf(worst, absf(_track.curvature_at((index + k) % n)))
	if worst < 0.001:
		return 1.0
	var corner_speed := sqrt(corner_grip / worst)
	return clampf(corner_speed / maxf(top, 0.1), 0.45, 1.0)


func _steer_towards(pos: Vector3, index: int, n: int) -> float:
	var target := _track.racing_point((index + 4) % n)
	var to_target := target - pos
	var diff := angle_difference(_car.heading, atan2(-to_target.x, -to_target.z))
	return clampf(-diff * 2.0, -1.0, 1.0)


## Looks for the nearest car ahead in this car's path. If there is one, picks
## the side with more road (and keeps it while passing) and moves the pass
## offset so the car goes by with PASS_CLEARANCE to spare, clamped to the
## road. Returns that car when it is less than a car length ahead and still
## in the way, so the driver slows to its speed instead of ramming it.
func _update_pass(delta: float, pos: Vector3, index: int, speed: float) -> Car:
	var forward := _car.get_forward()
	var right := forward.cross(Vector3.UP)
	var reach := minf(PASS_LOOK + speed * 0.5, PASS_LOOK_MAX)
	var my_radius := _car.get_bumper_radius()
	var nearest: Car = null
	var nearest_ahead := INF
	for other in Car.all_cars():
		if other == _car or other.ghost or _car.ghost or not other.is_node_ready():
			continue
		var rel := other.ball.global_position - pos
		if absf(rel.y) > Car.BUMPER_HEIGHT:
			continue
		var along := rel.dot(forward)
		var width := my_radius + other.get_bumper_radius() + PASS_CLEARANCE * 0.5
		if along <= 0.5 or along > reach or absf(rel.dot(right)) > width:
			continue
		# Only cars we are catching, or that are already close.
		if other.forward_speed > speed - 0.5 and along > 4.0:
			continue
		if along < nearest_ahead:
			nearest_ahead = along
			nearest = other

	var limit := _track.road_width / 2.0 - 1.5
	var mine := _track.lateral_offset(pos, index)
	var base := _track.racing_line[index] + lane + _lane_drift
	if nearest:
		var theirs := _track.lateral_offset(nearest.ball.global_position, index)
		var gap := my_radius + nearest.get_bumper_radius() + PASS_CLEARANCE
		if _pass_hold <= 0.0 or _pass_side == 0.0:
			var room_left := theirs - gap + limit
			var room_right := limit - (theirs + gap)
			if room_left >= 0.0 and room_right >= 0.0:
				_pass_side = -1.0 if mine < theirs else 1.0
			else:
				_pass_side = -1.0 if room_left > room_right else 1.0
		_pass_hold = PASS_HOLD
		var wanted := clampf(theirs + gap * _pass_side, -limit, limit)
		_pass_offset = move_toward(_pass_offset, wanted - base, PASS_SHIFT_RATE * delta)
	else:
		_pass_hold -= delta
		if _pass_hold <= 0.0:
			_pass_side = 0.0
			_pass_offset = move_toward(_pass_offset, 0.0, PASS_RETURN_RATE * delta)
	if nearest and nearest_ahead < _car.get_bumper_radius() * 2.0 + 2.5:
		var theirs := _track.lateral_offset(nearest.ball.global_position, index)
		if absf(theirs - mine) < my_radius + nearest.get_bumper_radius():
			return nearest
	return null


func _update_lane(delta: float) -> void:
	_lane_timer -= delta
	if _lane_timer <= 0.0:
		_lane_timer = _rng.randf_range(2.0, 5.0)
		_lane_target = _rng.randf_range(-1.0, 1.0)
	_lane_drift = move_toward(_lane_drift, _lane_target, 0.4 * delta)
