class_name ChaseCamera
extends Camera3D
## Third-person camera behind a Car. It swings around smoothly when the car
## turns, looks a little into the turn, and pulls back as speed rises.

@export var car_path: NodePath
## Set instead of car_path when the camera is made in code (split-screen).
var car: Car
## True in a wide split-screen half: the field of view is kept across the
## width, so the half shows as much of the road ahead as the full screen does,
## just less sky and ground.
var keep_width := false
## Added to the camera position last, after the follow (written by game feel).
var shake_offset := Vector3.ZERO
## Shake: 0..1, raised by hits and landings, decays in real time to exactly 0.
## The camera moves by trauma² × max_shake, so light knocks barely show.
var trauma := 0.0
## True once the race is over: the camera circles its car slowly.
var orbiting := false
@export var distance := 5.5
## Extra distance added at top speed. Kept small: a camera that falls far
## back as the car speeds up hides the speed it is meant to show.
@export var speed_distance := 1.6
@export var height := 2.3
## How far the camera drops toward the road at top speed, so the ground
## rushes past closer to the lens.
@export var speed_height_drop := 0.3
@export var look_height := 0.9
## How far ahead of the car the camera aims at top speed.
@export var look_ahead := 4.0
## How far into a turn the camera aims at top speed. Eased in slowly
## (turn_look_rate), so pressing left or right never jerks the view.
@export var turn_look := 0.6
@export var turn_look_rate := 2.5
## How quickly the camera swings behind the car (per second).
@export var follow_rate := 7.0
@export var fov_slow := 68.0
@export var fov_fast := 86.0
## Extra field of view while boosting, for a rush of speed.
@export var fov_boost := 10.0
## The camera keeps this far in front of anything between it and the car.
@export var wall_margin := 0.3
## Shake (visual polish plan V4; kept small for 6–9 year olds). Calm screen
## halves the amplitude (Feel.calm_factor()).
## Trauma lost per real second: a full shake is gone in 1 / shake_decay s.
@export var shake_decay := 1.8
## Camera movement at trauma 1, metres.
@export var max_shake := 0.18
## Camera roll at trauma 1, radians (about 0.7°).
@export var max_shake_roll := 0.012
## How far a big landing dips the camera, metres, and for how long.
@export var land_dip := 0.3
@export var dip_seconds := 0.35
## Finish orbit: radians per second, distance and height above the car.
@export var orbit_speed := 0.35
@export var orbit_distance := 7.0
@export var orbit_height := 2.6
## Aspect the fov_* values are tuned for (vertical field of view at 16:9).
const DESIGN_ASPECT := 16.0 / 9.0

var _car: Car
var _yaw := 0.0
var _height := 0.0
## Smoothed steer × speed for the look into a turn.
var _lean := 0.0
var _shake_time := 0.0
var _shake_roll := 0.0
var _dip_depth := 0.0
var _dip_time := 0.0
var _orbit_angle := 0.0
## Camera position relative to the car during the orbit.
var _orbit_offset := Vector3.ZERO


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_car = car if car else get_node(car_path)
	if keep_width:
		keep_aspect = Camera3D.KEEP_WIDTH
	_car.respawned.connect(snap)
	_car.fx.connect(_on_car_fx)
	snap()


## Jump straight to the resting position, e.g. after a respawn.
func snap() -> void:
	_yaw = _car.heading
	_height = _car.body.global_position.y
	_lean = 0.0
	_place(0.0)


func _process(delta: float) -> void:
	_update_shake(delta / maxf(Engine.time_scale, 0.0001))
	_place(delta)


## Add shake (0..1). Hits add up; they never reset it.
func add_trauma(amount: float) -> void:
	if trauma <= 0.0:
		_shake_time = 0.0  # every shake starts from the same phase
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Dip the camera down and back up, e.g. on landing. `strength` 0..1.
func dip(strength: float) -> void:
	_dip_depth = maxf(_dip_depth if _dip_time < dip_seconds else 0.0, land_dip * clampf(strength, 0.0, 1.0))
	_dip_time = 0.0


## Circle the car slowly (the finish screen).
func start_orbit() -> void:
	if orbiting:
		return
	orbiting = true
	_orbit_offset = global_position - shake_offset - _car.body.global_position
	_orbit_angle = atan2(_orbit_offset.x, _orbit_offset.z)


## Shake from the car's bumps and landings, scaled by how hard. Normal
## driving sends none of these, so it never shakes.
func _on_car_fx(id: StringName, strength: float) -> void:
	match id:
		&"wall_bump":
			add_trauma(0.25 + 0.45 * strength)
		&"car_bump":
			add_trauma(0.15 + 0.3 * strength)
		&"boing":
			add_trauma(0.2 * strength)
		&"cobbles":
			add_trauma(strength)
		&"land":
			add_trauma(0.15 + 0.35 * strength)
			dip(strength)


## Advance the shake and dip by real (unscaled) time and write shake_offset.
func _update_shake(real_delta: float) -> void:
	if trauma <= 0.0 and _dip_depth <= 0.0:
		return
	trauma = maxf(trauma - shake_decay * real_delta, 0.0)
	_shake_time += real_delta
	var calm := Feel.calm_factor()
	var shake := trauma * trauma * calm
	# Summed sines at unrelated rates: smooth sway, never a per-frame buzz.
	var t := _shake_time * 30.0
	var back := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var right := Vector3.UP.cross(back)
	shake_offset = right * (max_shake * shake * (0.7 * sin(t * 1.7) + 0.3 * sin(t * 3.1))) \
		+ Vector3.UP * (max_shake * 0.7 * shake * (0.6 * sin(t * 2.3) + 0.4 * sin(t * 4.2)))
	_shake_roll = max_shake_roll * shake * sin(t * 1.1)
	if _dip_depth > 0.0:
		_dip_time += real_delta
		if _dip_time >= dip_seconds:
			_dip_depth = 0.0
		else:
			shake_offset += Vector3.DOWN * _dip_depth * calm * sin(PI * _dip_time / dip_seconds)
	if trauma == 0.0 and _dip_depth == 0.0:
		shake_offset = Vector3.ZERO
		_shake_roll = 0.0


func _place(delta: float) -> void:
	var target := _car.body.get_global_transform_interpolated()
	var ratio := _car.get_speed_ratio()
	if delta > 0.0:
		_yaw = lerp_angle(_yaw, _car.heading, 1.0 - exp(-follow_rate * delta))
		_height = lerpf(_height, target.origin.y, 1.0 - exp(-5.0 * delta))
		_lean = lerpf(_lean, _car.get_steer() * ratio, 1.0 - exp(-turn_look_rate * delta))

	var back := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var origin := Vector3(target.origin.x, _height, target.origin.z)
	if orbiting:
		_orbit(target.origin, origin, delta)
		return
	# A racer's camera_lift (racers plan, A6) raises both the camera and its aim,
	# so a hovering hero sits in the middle of the view; trucks also sit back.
	var lift := minf(_car.camera_lift, RacerKind.MAX_CAMERA_LIFT)
	var wanted := origin + back * (distance + _car.camera_distance + speed_distance * ratio) \
		+ Vector3.UP * (height - speed_height_drop * ratio + lift)
	global_position = _clear_of_walls(target.origin + Vector3.UP * (look_height + lift), wanted) + shake_offset

	# Aim along the camera's own smoothed heading, not the car's, so the view
	# turns no faster than the camera swings round.
	var forward := -back
	var right := forward.cross(Vector3.UP)
	var aim := target.origin + Vector3.UP * (look_height + lift) \
		+ forward * look_ahead * ratio \
		+ right * _lean * turn_look
	look_at(aim)
	if _shake_roll != 0.0:
		rotate_object_local(Vector3.BACK, _shake_roll)
	var target_fov := lerpf(fov_slow, fov_fast, ratio) + (fov_boost if _car.is_boosting() else 0.0)
	if keep_width:
		target_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(target_fov) / 2.0) * DESIGN_ASPECT))
	fov = target_fov if delta == 0.0 else lerpf(fov, target_fov, 1.0 - exp(-4.0 * delta))


## The finish orbit: swing round the car, easing in from wherever the
## camera was, and look at it. The offset is eased relative to the car, so
## the orbit keeps up with a car still rolling on its lap of honour.
func _orbit(car_at: Vector3, ground: Vector3, delta: float) -> void:
	_orbit_angle = wrapf(_orbit_angle + orbit_speed * delta, -PI, PI)
	var wanted := Vector3(sin(_orbit_angle), 0.0, cos(_orbit_angle)) * orbit_distance \
		+ Vector3.UP * orbit_height + (ground - car_at)
	var blend := 1.0 if delta == 0.0 else 1.0 - exp(-2.5 * delta)
	_orbit_offset = _orbit_offset.lerp(wanted, blend)
	var focus := car_at + Vector3.UP * look_height
	global_position = _clear_of_walls(focus, car_at + _orbit_offset) + shake_offset
	look_at(focus)
	var target_fov := fov_slow
	if keep_width:
		target_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(target_fov) / 2.0) * DESIGN_ASPECT))
	fov = target_fov if delta == 0.0 else lerpf(fov, target_fov, 1.0 - exp(-2.0 * delta))


## Pull the camera in toward the car if a wall stands between them, so it
## never shows the far side of a wall or the inside of one.
func _clear_of_walls(from: Vector3, to: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	if space == null:
		return to
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = [_car.ball.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty() or not (hit["collider"] as Node).is_in_group("walls"):
		return to
	var point: Vector3 = hit["position"]
	return point + (from - point).normalized() * wall_margin
