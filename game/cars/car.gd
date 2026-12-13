class_name Car
extends Node3D
## Arcade car on a rolling sphere.
##
## The Ball (a rotation-locked RigidBody3D sphere) handles collisions and
## gravity. Each physics tick this script rewrites the ball's velocity in the
## car's own frame: forward speed follows the pedals, sideways speed is bled
## off by grip. The visible Body follows the ball, faces `heading` and tilts to
## the ground. Because the heading is ours and the ball cannot roll over, the
## car can never end up on its roof.
##
## Inputs come from InputRouter when player_slot >= 0. An AI driver (item 5)
## sets player_slot = -1 and writes throttle / brake / steer_input itself.

signal respawned
## Emitted when the car touches down after at least 0.25 s in the air.
signal landed(air_time: float)
signal stars_changed(count: int)
## Something happened that sound, rumble and effects react to: boost, star,
## bonus_star, land, whoosh, wall_bump, car_bump, reset_poof, splash, boing,
## cobbles (repeating, while driving over a rumbly SurfaceZone).
## `strength` is 0..1. Never changes the simulation.
signal fx(id: StringName, strength: float)
## The car drove onto another surface (null: plain road or verge again).
signal surface_changed(surface: SurfaceDef)

## Seconds before the same bump sound can fire again on this car.
const BUMP_COOLDOWN := 0.35
## Seconds between "cobbles" rumble pulses on a rumbly surface.
const RUMBLE_PERIOD := 0.3
## A player's reset press is ignored while the car drives fine: on the road,
## on the ground, nose along the road and faster than this (m/s). Children
## press reset hoping for a jump or a boost, and it would stop them dead.
const RESET_IGNORE_SPEED := 4.0

const BALL_RADIUS := 0.5
const WHEEL_RADIUS := 0.32
## A toy car's rear axle, where effects start when a model names no anchor.
const DEFAULT_EFFECT_ANCHOR := Vector3(0.0, 0.12, 0.8)
## Hover mode (A2): bob period (s), glide and jetpack lean in the air
## (degrees) and the landing dip (m). Visual only.
const HOVER_BOB_PERIOD := 1.6
const HOVER_GLIDE_LEAN := 10.0
const HOVER_JETPACK_LEAN := 12.0
const HOVER_LAND_DIP := 0.18
## Car-to-car bumper (review G1). The ball is only 1 m across, so cars also
## keep apart with a flat capsule the size of the body, along `heading`. It is
## checked here rather than as a second physics shape, because this script
## rewrites the ball's velocity every tick and a rigid shape would fight it.
## Overlapping bumpers get an opening speed of BUMPER_PUSH_RATE m/s per metre
## of overlap, at most BUMPER_MAX_PUSH: a gentle shove, never a launch.
## Footprint (width, length) when a model names none: a toy car's shadow.
const DEFAULT_BUMPER_SIZE := Vector2(1.8, 2.8)
const BUMPER_PUSH_RATE := 6.0
const BUMPER_MAX_PUSH := 2.5
## Cars further apart in height than this (one over the other in a jump) pass.
const BUMPER_HEIGHT := 1.4
## Physics layer bit of every car's ball (game/cars/car.tscn); pickups look for it.
const CAR_LAYER := 2
## Steering help levels (low, medium, high) a player picks in settings.
const ASSIST_LEVELS: AssistLevels = preload("res://game/cars/stats/assist_levels.tres")

@export var stats: CarStats
@export var player_slot := 0
## Body paint, e.g. the racer's colour.
@export var paint := Color("e63946"):
	set(value):
		paint = value
		if is_node_ready() and model.has_method("set_paint"):
			model.set_paint(value)
## Skin colour of a character racer (racers plan, A5). Alpha 0 keeps the
## character's own tone; cars ignore it.
var skin := Color(0, 0, 0, 0):
	set(value):
		skin = value
		if is_node_ready():
			_apply_skin()
## Outfit of a character racer (racers plan, phase 3), below
## CharacterModel.OUTFIT_COUNT; cars ignore it.
var outfit := 0:
	set(value):
		outfit = value
		if is_node_ready():
			_apply_skin()

## Held still on the grid and during the countdown: no input, no movement.
var frozen := false
## Multiplies top speed. The AI's rubber-banding sets it; 1 for players.
var top_speed_scale := 1.0
## Multiplies top speed too: the split-screen catch-up lift for a player far
## behind the other player (review G2), set by RaceManager. 1 otherwise.
var catch_up_scale := 1.0
## A ghost car (review M2, a finished player's lap of honour) passes through
## every other car: no bumper push, off the car layer, and other cars' AI
## ignores it. It still drives on the road and against walls, and no longer
## sets off pickups or pads (they look for the car layer).
var ghost := false:
	set(value):
		ghost = value
		if is_node_ready():
			_apply_ghost()

## Roster id of the CarDef last applied ("" before apply_def).
var racer_id := ""
## Racer kind and its look, from the CarDef (racers plan, A1). All visual or
## sound only: the ball, grip and gravity come from `stats` alone.
var kind: StringName = RacerKind.CAR
## Metres the model floats above the road, on HoverPivot (never on Body, so
## the chase camera does not bob).
var hover_height := 0.0
## Idle bob amplitude (m), faded out with speed, off under Calm screen.
var hover_bob := 0.0
## Metres the chase camera rises, and the extra distance it keeps.
var camera_lift := 0.0
var camera_distance := 0.0
var engine_sound: StringName = &"engine"
var trail_effect: StringName = &"exhaust_flame"
var leaves_skid_marks := true

var throttle := 0.0
var brake := 0.0
var steer_input := 0.0
## Yaw in radians. 0 faces -Z.
var heading := 0.0
## Signed speed along the car's nose, m/s.
var forward_speed := 0.0
var grounded := false
## Direction of the road here, set by the track. Zero means none.
var road_direction := Vector3.ZERO
## True on grass or sand, set by the track.
var off_track := false
## Seconds the car has been off the road without a break, set by the track
## (the HUD shows the reset button after a while).
var off_track_time := 0.0
## The surface under the car (a SurfaceZone's ice, sand, mud...), set by the
## track every tick and null on plain road and verge. Its multipliers apply
## to grip and top speed; driving onto one sends its entry effect and bounce.
var surface_mods: SurfaceDef:
	set(value):
		if value == surface_mods:
			return
		surface_mods = value
		_rumble_time = 0.0
		if value:
			if value.bounce > 0.0 and grounded and is_node_ready():
				ball.linear_velocity += Vector3.UP * value.bounce
			if value.enter_fx != &"":
				fx.emit(value.enter_fx, clampf(absf(forward_speed) / maxf(get_max_speed(), 0.1), 0.3, 1.0))
		surface_changed.emit(value)
## World handling from the track's WorldTheme: multiplies stats.gravity_scale.
var world_gravity_scale := 1.0
## World handling: multiplies top speed and acceleration (WorldTheme.speed_scale).
var world_speed_scale := 1.0
## World handling: verge top speed (fraction of max_speed) and verge drag.
## Negative uses the CarStats values.
var world_verge_speed := -1.0
var world_verge_drag := -1.0
## If set, called with this car when reset is pressed (the track uses it to
## put the car back on the road). Otherwise the car returns to its spawn.
var reset_handler: Callable
## Stars collected (see TrackStars).
var stars := 0:
	set(value):
		stars = value
		stars_changed.emit(stars)

var _steer := 0.0
var _on_wall := false
var _wall_contact := Vector3.ZERO
var _bump_cooldown := 0.0
var _ground_normal := Vector3.UP
var _body_up := Vector3.UP
var _roll := 0.0
var _pitch := 0.0
var _last_forward_speed := 0.0
var _stopped_time := 0.0
var _wall_drag_factor := 1.0
var _boost_time := 0.0
var _boost_multiplier := 1.0
var _boost_kick := false
var _speed_scale := 1.0
var _squash_tween: Tween
var _knock_time := 0.0
var _air_time := 0.0
var _spawn: Transform3D
var _rumble_time := 0.0
var _hover_time := 0.0
var _hover_dip := 0.0
var _hover_lean := 0.0
var _hover_shadow: MeshInstance3D
## Bumper capsule: radius and half the length of its middle segment (m).
var _bumper_radius := DEFAULT_BUMPER_SIZE.x / 2.0
var _bumper_half := DEFAULT_BUMPER_SIZE.y / 2.0 - DEFAULT_BUMPER_SIZE.x / 2.0
var _bumper_dirty := true
var _ball_layer := CAR_LAYER
var _ball_mask := 7

## Every car in the tree, for the bumper pass and the AI's look ahead.
static var _all: Array[Car] = []
static var _bumper_frame := -1

@onready var ball: RigidBody3D = $Ball
@onready var body: Node3D = $Body
## Visual-only offset between Body and Model: hover height, bob, glide lean.
@onready var hover_pivot: Node3D = $Body/HoverPivot
@onready var model: Node3D = $Body/HoverPivot/Model
@onready var _ground_ray: RayCast3D = $Ball/GroundRay


func _ready() -> void:
	ball.body_entered.connect(_on_ball_body_entered)
	_ball_layer = ball.collision_layer
	_ball_mask = ball.collision_mask
	if ghost:
		_apply_ghost()
	if model.has_method("set_paint"):
		model.set_paint(paint)
	_spawn = global_transform
	heading = global_rotation.y
	body.top_level = true
	_update_body(0.0)


## Ball physics for `ghost`: off the car layer (2) and not colliding with
## it, so cars pass through; ground and walls are kept.
func _apply_ghost() -> void:
	if ghost:
		ball.collision_layer = 0
		ball.collision_mask = _ball_mask & ~CAR_LAYER
	else:
		ball.collision_layer = _ball_layer
		ball.collision_mask = _ball_mask


func _enter_tree() -> void:
	if not _all.has(self):
		_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


func _physics_process(delta: float) -> void:
	# The first car to tick in a physics frame keeps every pair apart, so all
	# cars then read their pushed velocity in their own update.
	var frame := Engine.get_physics_frames()
	if _bumper_frame != frame:
		_bumper_frame = frame
		_resolve_bumpers()
	if frozen:
		throttle = 0.0
		brake = 0.0
		steer_input = 0.0
		forward_speed = 0.0
		ball.linear_velocity = Vector3(0.0, minf(ball.linear_velocity.y, 0.0), 0.0)
		grounded = _ground_ray.is_colliding()
		_update_body(delta)
		return
	if player_slot >= 0:
		_read_input()
		if Input.is_action_just_pressed(InputRouter.action(player_slot, "reset")) \
				and not is_driving_fine():
			request_reset()
			return

	ball.gravity_scale = stats.gravity_scale * world_gravity_scale
	grounded = _ground_ray.is_colliding()
	_ground_normal = _ground_ray.get_collision_normal() if grounded else Vector3.UP
	if not grounded:
		if _air_time == 0.0 and ball.linear_velocity.y > 2.0 and absf(forward_speed) > 6.0:
			fx.emit(&"whoosh", clampf(ball.linear_velocity.y / 8.0, 0.3, 1.0))
		_air_time += delta
	elif _air_time > 0.0:
		if _air_time > 0.25:
			landed.emit(_air_time)
			fx.emit(&"land", clampf(_air_time / 1.2, 0.2, 1.0))
			if hover_height > 0.0:
				_hover_dip = -HOVER_LAND_DIP * clampf(_air_time / 1.2, 0.3, 1.0)
		_air_time = 0.0
	_bump_cooldown = maxf(_bump_cooldown - delta, 0.0)
	_update_surface_rumble(delta)

	_update_heading(delta)
	_update_velocity(delta)
	_update_body(delta)
	_boost_time = maxf(_boost_time - delta, 0.0)
	_knock_time = maxf(_knock_time - delta, 0.0)


## Drive as the car `def` describes: its CarStats and its model. A model of
## the same kind is kept as it is. Paint stays as set.
func apply_def(def: CarDef) -> void:
	if def == null:
		return
	if def.stats:
		stats = def.stats
	racer_id = def.id
	kind = def.get_kind()
	hover_height = minf(def.get_hover_height(), RacerKind.MAX_HOVER_HEIGHT)
	hover_bob = def.get_hover_bob()
	camera_lift = def.get_camera_lift()
	camera_distance = def.get_camera_distance()
	engine_sound = def.get_engine_sound()
	trail_effect = def.get_trail_effect()
	leaves_skid_marks = def.get_leaves_skid_marks()
	if not is_node_ready():
		return
	if not def.is_model(model):
		var fresh := def.make_model()
		if fresh != null:
			hover_pivot.remove_child(model)
			model.queue_free()
			fresh.name = "Model"
			if fresh.has_method("set_outfit"):
				fresh.call("set_outfit", outfit)  # before it builds its meshes
			hover_pivot.add_child(fresh)
			model = fresh
			if model.has_method("set_paint"):
				model.set_paint(paint)
			_apply_skin()
	_update_hover_shadow()
	_update_hover(0.0)
	_bumper_dirty = true


func _apply_skin() -> void:
	if skin.a > 0.0 and model.has_method("set_skin"):
		model.call("set_skin", skin)
	if model.has_method("set_outfit"):
		model.call("set_outfit", outfit)


func respawn(at: Transform3D) -> void:
	ball.global_position = at.origin + Vector3.UP * BALL_RADIUS
	ball.linear_velocity = Vector3.ZERO
	heading = at.basis.get_euler().y
	forward_speed = 0.0
	_boost_time = 0.0
	_knock_time = 0.0
	_air_time = 0.0
	_last_forward_speed = 0.0
	_steer = 0.0
	_body_up = Vector3.UP
	_hover_dip = 0.0
	_hover_lean = 0.0
	_update_body(0.0)
	_update_hover(0.0)
	ball.reset_physics_interpolation()
	body.reset_physics_interpolation()
	respawned.emit()


## Speed boost: raises top speed by `multiplier` for `seconds` and kicks the
## car up to that speed, even if the player is not pressing accelerate.
func boost(multiplier: float, seconds: float) -> void:
	_boost_multiplier = multiplier
	_boost_time = seconds
	_boost_kick = true
	fx.emit(&"boost", 1.0)


func is_boosting() -> bool:
	return _boost_time > 0.0


## Multiply the current speed once, e.g. 0.8 when driving through water.
## On the ground the next velocity update applies it; in the air it scales
## the horizontal velocity at once, so it never waits for the landing.
func slow(factor: float) -> void:
	if grounded:
		_speed_scale *= factor
	else:
		_scale_air_speed(factor)


func _scale_air_speed(factor: float) -> void:
	var v := ball.linear_velocity
	ball.linear_velocity = Vector3(v.x * factor, v.y, v.z * factor)


## Push the car (m/s), loosening grip for `seconds` so it slides with the push.
func knock(push: Vector3, seconds: float) -> void:
	ball.linear_velocity += push
	_knock_time = seconds


## A quick squash-and-stretch of the body, e.g. on a big landing.
## A new squash replaces one still playing, and the model always ends at
## exactly scale one.
func squash() -> void:
	if _squash_tween:
		_squash_tween.kill()
	var target := model
	_squash_tween = create_tween()
	_squash_tween.tween_property(target, "scale", Vector3(1.18, 0.75, 1.18), 0.07)
	_squash_tween.tween_property(target, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_callback(func() -> void:
		if is_instance_valid(target):
			target.scale = Vector3.ONE)


## Sliding through a fast turn (the tyres would squeal). On a slippery
## surface (ice) a gentler, slower turn is enough.
func is_drifting() -> bool:
	if surface_mods and surface_mods.slippery:
		return grounded and get_speed_ratio() > stats.drift_threshold * 0.5 and absf(_steer) > 0.25
	return grounded and get_speed_ratio() > stats.drift_threshold and absf(_steer) > 0.5


## Where dust, smoke and downdraft start, in Body space (A3): the model's
## `effect_anchor` when it has one, else a toy car's rear axle.
func get_effect_anchor() -> Vector3:
	if "effect_anchor" in model:
		return model.get("effect_anchor")
	return DEFAULT_EFFECT_ANCHOR


## Horizontal normal of the wall the car touches (pointing away from it),
## or zero. For effects such as sparks.
func get_wall_contact() -> Vector3:
	return _wall_contact


## Grinding along a wall at speed (sparks). Visual only.
func is_scraping() -> bool:
	return _wall_contact != Vector3.ZERO and absf(forward_speed) > 3.0


## One more star; `bonus` for the big-jump reward.
func add_star(bonus := false) -> void:
	stars += 1
	fx.emit(&"bonus_star" if bonus else &"star", 1.0)


func request_reset() -> void:
	fx.emit(&"reset_poof", 1.0)
	if reset_handler.is_valid():
		reset_handler.call(self)
	else:
		respawn(_spawn)


## True while a reset press would only cost the car its speed: on the road,
## grounded, moving forwards above RESET_IGNORE_SPEED with the nose along the
## road. Stuck, off the road, outside the walls, in the air or facing the
## wrong way, it is false and reset works.
func is_driving_fine() -> bool:
	if off_track or not grounded or forward_speed <= RESET_IGNORE_SPEED:
		return false
	return road_direction == Vector3.ZERO or get_forward().dot(road_direction) > 0.0


func set_spawn(at: Transform3D) -> void:
	_spawn = at


## Top speed on plain road with no boost: the CarStats value times pace().
## The AI's rubber-band scale goes on top.
func get_max_speed() -> float:
	return stats.max_speed * pace()


## How much faster than its CarStats the car runs: the race speed setting
## (Game.race_speed) times the world's speed_scale, but never past the
## fastest race speed choice, the pace every layout is tested at (a fast
## world on Fast would outrun its jumps and star rows). Scales top speed,
## acceleration and braking alike, so top speed takes as long to reach.
func pace() -> float:
	var fastest: float = Settings.DEFAULTS.race_speed_scales.max()
	return minf(Game.race_speed * world_speed_scale, maxf(Game.race_speed, fastest))


## 0 when stopped, 1 at top speed (forwards or backwards).
func get_speed_ratio() -> float:
	return clampf(absf(forward_speed) / get_max_speed(), 0.0, 1.0)


func get_forward() -> Vector3:
	return Vector3(-sin(heading), 0.0, -cos(heading))


## The steering help a player's car drives with (their setting), or null
## for an AI car, which uses its CarStats as they are.
func get_assist() -> AssistSet:
	if player_slot < 0:
		return null
	var level: int = Settings.player(player_slot, &"steering_help")
	return ASSIST_LEVELS.levels[level]


## Smoothed steering in -1..1 (right is positive), for the camera and HUD.
func get_steer() -> float:
	return _steer


func _read_input() -> void:
	throttle = InputRouter.throttle(player_slot)
	brake = InputRouter.brake(player_slot)
	steer_input = InputRouter.steer(player_slot)


func _update_heading(delta: float) -> void:
	_steer = move_toward(_steer, steer_input, stats.steer_response * delta)
	_wall_drag_factor = 1.0
	_wall_contact = Vector3.ZERO
	if not grounded:
		return

	var assist := get_assist()
	var rate := deg_to_rad(lerpf(stats.steer_rate_slow, stats.steer_rate_fast, get_speed_ratio()))
	if assist:
		rate *= assist.steer_rate_scale
	var low_speed_fade := clampf(absf(forward_speed) / stats.full_steer_speed, 0.0, 1.0)
	var direction := 1.0 if forward_speed >= 0.0 else -1.0
	heading -= _steer * rate * low_speed_fade * direction * delta

	# Steering assist: with no steering input, ease the nose toward the road.
	if absf(steer_input) < 0.1 and road_direction != Vector3.ZERO and forward_speed > 1.0:
		var road_heading := atan2(-road_direction.x, -road_direction.z)
		if absf(angle_difference(heading, road_heading)) < deg_to_rad(60.0):
			var align := assist.road_align if assist else stats.road_align
			heading = rotate_toward(heading, road_heading, align * delta)

	# Wall assist: when the nose points into a wall, turn it to run along the
	# wall so the car glances off and keeps going instead of grinding to a stop.
	var wall := _wall_normal()
	var into := get_forward().dot(wall)
	var touching := wall != Vector3.ZERO
	_wall_contact = wall
	if touching and not _on_wall and _knock_time <= 0.0:
		_bump(&"wall_bump", -into * absf(forward_speed) / get_max_speed())
	_on_wall = touching
	if wall != Vector3.ZERO and into < -0.05 and forward_speed > 0.5:
		var along := get_forward() - wall * into
		if along.length() < 0.2:
			along = wall.cross(Vector3.UP) * (1.0 if _steer >= 0.0 else -1.0)
		var deflect := assist.wall_deflect if assist else stats.wall_deflect
		heading = rotate_toward(heading, atan2(-along.x, -along.z), deflect * delta)
		_wall_drag_factor = 1.0 - stats.wall_drag * delta
	heading = wrapf(heading, -PI, PI)


func _update_velocity(delta: float) -> void:
	if not grounded:
		# A slowdown left pending from the tick the car left the ground
		# applies now, not on landing.
		if _speed_scale != 1.0:
			_scale_air_speed(_speed_scale)
			_speed_scale = 1.0
		forward_speed = ball.linear_velocity.dot(get_forward())
		return
	var velocity := ball.linear_velocity

	var n := _ground_normal
	var flat_forward := get_forward()
	var forward := (flat_forward - n * flat_forward.dot(n)).normalized()
	var right := forward.cross(n)

	var f := velocity.dot(forward) * _wall_drag_factor * _speed_scale
	_speed_scale = 1.0
	var lateral := velocity.dot(right)
	# Moving into the surface would make the ball bounce off slope changes (the
	# foot of a ramp, a landing). On the ground the car follows the surface;
	# only motion away from it, like leaving a ramp's lip, is kept.
	var normal := maxf(velocity.dot(n), 0.0)

	if brake <= 0.05:
		_stopped_time = 0.0
	var verge_speed := world_verge_speed if world_verge_speed >= 0.0 else stats.off_track_speed
	var verge_drag := world_verge_drag if world_verge_drag >= 0.0 else stats.off_track_drag
	var top := get_max_speed() * top_speed_scale * catch_up_scale * (verge_speed if off_track else 1.0)
	if surface_mods:
		top *= surface_factor(surface_mods.top_speed)
	if is_boosting():
		top *= _boost_multiplier
		if _boost_kick:
			f = maxf(f, top * 0.9)
			_boost_kick = false
	if throttle > 0.05:
		var target := top * throttle
		# Pace scales acceleration too, so top speed takes as long to reach.
		var rate := stats.acceleration * pace() * (2.0 if is_boosting() else 1.0)
		if f < -0.5:
			rate = stats.brake_deceleration * pace()
		elif f > target:
			rate = verge_drag if off_track else stats.coast_deceleration
		f = move_toward(f, target, rate * delta)
	elif brake > 0.05:
		if f > 0.5:
			f = move_toward(f, 0.0, stats.brake_deceleration * pace() * brake * delta)
			_stopped_time = 0.0
		elif f > -0.5 and _stopped_time < stats.reverse_delay:
			f = move_toward(f, 0.0, stats.brake_deceleration * delta)
			_stopped_time += delta
		else:
			f = move_toward(f, -stats.reverse_max_speed * brake, stats.acceleration * 0.6 * delta)
	elif not is_boosting():
		f = move_toward(f, 0.0, stats.coast_deceleration * (2.5 if off_track else 1.0) * delta)
	if (off_track or surface_mods) and f > top:
		f = move_toward(f, top, verge_drag * delta)

	var grip := stats.grip
	if get_speed_ratio() > stats.drift_threshold and absf(_steer) > 0.5:
		grip = stats.drift_grip
	if surface_mods:
		grip *= surface_factor(surface_mods.grip)
	if _knock_time > 0.0:
		grip = 1.5
	lateral *= exp(-grip * delta)

	forward_speed = f
	ball.linear_velocity = forward * f + right * lateral + n * normal


## A surface multiplier (top speed or grip) as this car feels it: an off-road
## car ignores `stats.rough_ground` of the loss on rough ground (mud, sand).
func surface_factor(multiplier: float) -> float:
	return felt_factor(multiplier, surface_mods, stats)


## surface_factor() for any surface and stats, so tests can check it.
static func felt_factor(multiplier: float, surface: SurfaceDef, car_stats: CarStats) -> float:
	if surface and surface.rough and multiplier < 1.0:
		return lerpf(multiplier, 1.0, car_stats.rough_ground)
	return multiplier


func _update_body(delta: float) -> void:
	var smooth := 1.0 - exp(-(10.0 if grounded else 3.0) * delta) if delta > 0.0 else 1.0
	_body_up = _body_up.lerp(_ground_normal if grounded else Vector3.UP, smooth).normalized()

	var forward := get_forward()
	forward = (forward - _body_up * forward.dot(_body_up)).normalized()
	var right := forward.cross(_body_up)
	var basis := Basis(right, _body_up, -forward)

	if delta > 0.0:
		var accel := (forward_speed - _last_forward_speed) / delta
		_last_forward_speed = forward_speed
		var target_pitch := clampf(accel / (stats.acceleration * pace()), -1.0, 1.0) * deg_to_rad(stats.body_pitch)
		var target_roll := _steer * get_speed_ratio() * deg_to_rad(stats.body_roll)
		_pitch = lerpf(_pitch, target_pitch, 1.0 - exp(-6.0 * delta))
		_roll = lerpf(_roll, target_roll if grounded else 0.0, 1.0 - exp(-6.0 * delta))
		# The model contract (A3): any model may animate from these three calls.
		if model.has_method("drive"):
			model.call("drive", delta, get_speed_ratio(), clampf(accel / (stats.acceleration * pace()), -1.0, 1.0), _steer, grounded)
		if model.has_method("set_braking"):
			model.call("set_braking", brake > 0.1 or accel < -stats.acceleration * pace() * 0.5)
		if model.has_method("set_boosting"):
			model.call("set_boosting", is_boosting())
		_update_hover(delta)
	basis = basis * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll)

	body.global_transform = Transform3D(basis, ball.global_position - Vector3.UP * BALL_RADIUS)

	if "front_wheels" in model:
		for wheel: Node3D in model.front_wheels:
			wheel.rotation.y = -_steer * 0.45
		var spin := float(model.get("spin_radius")) if "spin_radius" in model else WHEEL_RADIUS
		for spinner: Node3D in model.wheel_spinners:
			spinner.rotation.x = wrapf(spinner.rotation.x - forward_speed / spin * delta, -PI, PI)


## Hover mode (A2): float the model `hover_height` above the road on
## HoverPivot, with a gentle idle bob, a lean in the air (a flyer glides nose
## down, a jetpack hero leans back) and a soft dip on landing. Visual only.
func _update_hover(delta: float) -> void:
	if hover_pivot == null:
		return
	if hover_height <= 0.0:
		hover_pivot.transform = Transform3D.IDENTITY
		return
	var ratio := get_speed_ratio()
	var bob := 0.0
	if hover_bob > 0.0 and grounded and not Feel.is_calm():
		_hover_time = wrapf(_hover_time + delta, 0.0, HOVER_BOB_PERIOD)
		bob = hover_bob * clampf(1.0 - ratio * 2.0, 0.0, 1.0) * sin(TAU * _hover_time / HOVER_BOB_PERIOD)
	var lean_target := 0.0
	if not grounded:
		lean_target = deg_to_rad(HOVER_JETPACK_LEAN if kind == RacerKind.JETPACK else -HOVER_GLIDE_LEAN)
	if delta > 0.0:
		_hover_lean = lerpf(_hover_lean, lean_target, 1.0 - exp(-4.0 * delta))
		_hover_dip = lerpf(_hover_dip, 0.0, 1.0 - exp(-6.0 * delta))
		if absf(_hover_dip) < 0.0005:
			_hover_dip = 0.0
	# Hovering racers bank half the car's body roll again on top (F5: x1.5).
	var bank := _steer * ratio * deg_to_rad(stats.body_roll) * 0.5 if grounded else 0.0
	hover_pivot.position = Vector3(0.0, hover_height + bob + _hover_dip, 0.0)
	hover_pivot.rotation = Vector3(_hover_lean, 0.0, bank)


## A hovering model's soft shadow stays on the road (A2): it hangs on Body,
## below HoverPivot, and a model's own ContactShadow is hidden while hovering.
func _update_hover_shadow() -> void:
	var own := model.find_child("ContactShadow", true, false) as GeometryInstance3D
	if own:
		own.visible = hover_height <= 0.0
	if hover_height <= 0.0:
		if _hover_shadow:
			_hover_shadow.queue_free()
			_hover_shadow = null
		return
	if _hover_shadow:
		return
	var quad := PlaneMesh.new()
	quad.size = Vector2(1.6, 1.9)
	var material := ShaderMaterial.new()
	material.shader = ToyCarModel.SHADOW_SHADER
	_hover_shadow = MeshInstance3D.new()
	_hover_shadow.name = "HoverShadow"
	_hover_shadow.mesh = quad
	_hover_shadow.material_override = material
	_hover_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hover_shadow.position = Vector3(0.0, 0.02, 0.0)
	body.add_child(_hover_shadow)


## A rumbly surface (cobblestones) sends a small "cobbles" pulse every
## RUMBLE_PERIOD while the car rolls over it, for camera and pad rumble.
func _update_surface_rumble(delta: float) -> void:
	if surface_mods == null or surface_mods.rumble <= 0.0 or not grounded or absf(forward_speed) < 3.0:
		return
	_rumble_time -= delta
	if _rumble_time <= 0.0:
		_rumble_time = RUMBLE_PERIOD
		fx.emit(&"cobbles", surface_mods.rumble * get_speed_ratio())


## Every car in the tree (cars, trucks and characters alike).
static func all_cars() -> Array[Car]:
	return _all


## Bumper footprint: radius of the capsule (half the body's width).
func get_bumper_radius() -> float:
	_measure_bumper()
	return _bumper_radius


## Ends of the bumper capsule's middle segment, at ball height.
func get_bumper_segment() -> PackedVector3Array:
	_measure_bumper()
	var centre := ball.global_position
	var along := get_forward() * _bumper_half
	return PackedVector3Array([centre + along, centre - along])


## Clearance between two cars' bumpers in metres, flat on the ground:
## negative while they overlap.
static func bumper_gap(a: Car, b: Car) -> float:
	var sa := a.get_bumper_segment()
	var sb := b.get_bumper_segment()
	var closest := Geometry3D.get_closest_points_between_segments(sa[0], sa[1], sb[0], sb[1])
	var d := closest[0] - closest[1]
	d.y = 0.0
	return d.length() - a.get_bumper_radius() - b.get_bumper_radius()


## The bumper fits the model: width and length of its meshes (its contact
## shadow left out), clamped so wings and rotors do not make it huge.
func _measure_bumper() -> void:
	if not _bumper_dirty or model == null or not model.is_inside_tree():
		return
	_bumper_dirty = false
	var size := DEFAULT_BUMPER_SIZE
	var box := AABB()
	var found := false
	var to_model := model.global_transform.affine_inverse()
	for node in model.find_children("*", "VisualInstance3D", true, false):
		var mesh := node as VisualInstance3D
		if mesh.name.contains("Shadow"):
			continue
		var part := to_model * mesh.global_transform * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	if found:
		size = Vector2(clampf(box.size.x, 1.0, 2.4), clampf(box.size.z, 1.2, 3.0))
	_bumper_radius = minf(size.x, size.y) / 2.0
	_bumper_half = maxf(size.y / 2.0 - _bumper_radius, 0.0)


## Pushes overlapping bumpers apart: each pair gets an opening speed that
## grows with the overlap (BUMPER_PUSH_RATE, at most BUMPER_MAX_PUSH), shared
## equally, flat on the ground. Closing speed is taken away, so a car that
## runs into another stops sinking into it and nudges it on a little. The
## first contact sends car_bump (with its cooldown) to both.
static func _resolve_bumpers() -> void:
	var count := _all.size()
	for c in _all:
		c._measure_bumper()
	for i in count:
		var a := _all[i]
		if a.frozen or a.ghost or not a.is_node_ready():
			continue
		for j in range(i + 1, count):
			var b := _all[j]
			if b.frozen or b.ghost or not b.is_node_ready():
				continue
			var pa := a.ball.global_position
			var pb := b.ball.global_position
			if absf(pa.y - pb.y) > BUMPER_HEIGHT:
				continue
			var reach := a._bumper_radius + a._bumper_half + b._bumper_radius + b._bumper_half
			if Vector2(pa.x - pb.x, pa.z - pb.z).length_squared() > reach * reach:
				continue
			var sa := a.get_bumper_segment()
			var sb := b.get_bumper_segment()
			var closest := Geometry3D.get_closest_points_between_segments(sa[0], sa[1], sb[0], sb[1])
			var n := closest[0] - closest[1]
			n.y = 0.0
			var overlap := a._bumper_radius + b._bumper_radius - n.length()
			if overlap <= 0.0:
				continue
			if n.length_squared() < 0.0001:
				n = Vector3(pa.x - pb.x, 0.0, pa.z - pb.z)
				if n.length_squared() < 0.0001:
					n = a.get_forward().cross(Vector3.UP)
			n = n.normalized()
			var opening := (a.ball.linear_velocity - b.ball.linear_velocity).dot(n)
			var wanted := minf(overlap * BUMPER_PUSH_RATE, BUMPER_MAX_PUSH)
			if opening >= wanted:
				continue
			var share := n * (wanted - opening) * 0.5
			a.ball.linear_velocity += share
			b.ball.linear_velocity -= share
			if opening < 0.0:
				a._bump(&"car_bump", -opening / 10.0)
				b._bump(&"car_bump", -opening / 10.0)


func _on_ball_body_entered(other: Node) -> void:
	var car := TrackFeature.car_from(other)
	if car and car != self:
		_bump(&"car_bump", (ball.linear_velocity - car.ball.linear_velocity).length() / 10.0)


func _bump(id: StringName, strength: float) -> void:
	if strength < 0.15 or _bump_cooldown > 0.0:
		return
	_bump_cooldown = BUMP_COOLDOWN
	fx.emit(id, clampf(strength, 0.0, 1.0))


## Horizontal normal of a wall the ball is touching (pointing away from the
## wall), or zero. Only bodies in the "walls" group count.
func _wall_normal() -> Vector3:
	var state := PhysicsServer3D.body_get_direct_state(ball.get_rid())
	if state == null:
		return Vector3.ZERO
	var result := Vector3.ZERO
	for i in state.get_contact_count():
		var collider := state.get_contact_collider_object(i)
		if not (collider is Node and (collider as Node).is_in_group("walls")):
			continue
		var offset := state.get_contact_local_position(i) - ball.global_position
		if offset.length() > 1.0:
			offset = state.get_contact_local_position(i)  # reported relative to the body
		offset.y = 0.0
		if offset.length() > BALL_RADIUS * 0.4:
			result -= offset.normalized()
	return result.normalized() if result != Vector3.ZERO else Vector3.ZERO
