class_name FinishCelebration
extends Node3D
## Confetti and fireworks when a player crosses the finish line (visual
## polish plan V4), bigger for 1st place. The emitters are made once and
## reused: one confetti burst per player, a small pool of firework bursts
## fired one after another in the sky above the car. No screen flashes.

## Firework bursts for 1st place, and for any other place.
const BURSTS_FIRST := 6
const BURSTS_OTHER := 2
## Seconds between bursts.
const BURST_GAP := 0.45
const POOL := 3
const FIREWORK_COLORS: Array[Color] = [
	Color("ff4d6d"), Color("ffd23f"), Color("3ddc84"), Color("4cc9f0"), Color("c77dff"), Color("ff9f1c"),
]
const CONFETTI_COLORS: Array[Color] = [
	Color("ff4d6d"), Color("ffd23f"), Color("3ddc84"), Color("4cc9f0"), Color("c77dff"), Color("ffffff"),
]

var _confetti: Dictionary[Car, GPUParticles3D] = {}
var _fireworks: Array[GPUParticles3D] = []
var _next_firework := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(Feel.GROUP)
	_rng.seed = 2024
	for i in POOL:
		var particles := _make_firework(i)
		add_child(particles)
		_fireworks.append(particles)


## Celebrate `car` finishing in `place` (1 = first). Fireworks go up beyond
## the car as seen from `view` (that player's camera), or ahead of the car.
func celebrate(car: Car, place: int, view: Camera3D = null) -> void:
	var confetti: GPUParticles3D = _confetti.get(car)
	if confetti == null:
		confetti = _make_confetti()
		car.body.add_child(confetti)
		_confetti[car] = confetti
	confetti.amount_ratio = 1.0 if place == 1 else 0.5
	FxKit.burst(confetti)
	var bursts := BURSTS_FIRST if place == 1 else BURSTS_OTHER
	for i in bursts:
		get_tree().create_timer(0.3 + i * BURST_GAP).timeout.connect(_firework.bind(car, view))


func apply_effects_scale() -> void:
	for particles: GPUParticles3D in _fireworks + _confetti.values():
		FxKit.apply_scale(particles)


## One burst in the sky beyond the car, where the player's camera (chase or
## finish orbit) is looking.
func _firework(car: Car, view: Camera3D) -> void:
	if not is_instance_valid(car):
		return
	var particles := _fireworks[_next_firework]
	_next_firework = (_next_firework + 1) % _fireworks.size()
	var forward := car.get_forward()
	if is_instance_valid(view):
		var look := -view.global_basis.z
		look.y = 0.0
		if look.length() > 0.1:
			forward = look.normalized()
	var side := forward.cross(Vector3.UP)
	particles.global_position = car.body.global_position + forward * _rng.randf_range(12.0, 18.0) \
		+ side * _rng.randf_range(-7.0, 7.0) + Vector3.UP * _rng.randf_range(6.0, 9.0)
	var process := particles.process_material as ParticleProcessMaterial
	process.color = FIREWORK_COLORS[_rng.randi() % FIREWORK_COLORS.size()]
	FxKit.burst(particles)


func _make_firework(index: int) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 180.0
	process.initial_velocity_min = 9.0
	process.initial_velocity_max = 10.0
	process.gravity = Vector3(0, -3.0, 0)
	process.damping_min = 2.0
	process.damping_max = 2.5
	process.color_ramp = FxKit.fade(Color.WHITE, 0.55)
	process.scale_curve = FxKit.size_curve(1.0, 0.4)
	var particles := FxKit.emitter("Firework%d" % index, 70, 1.6, process, FxKit.quad(0.4), true)
	particles.visibility_aabb = AABB(Vector3(-15, -15, -15), Vector3(30, 30, 30))
	return particles


func _make_confetti() -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 45.0
	process.initial_velocity_min = 6.0
	process.initial_velocity_max = 10.0
	process.gravity = Vector3(0, -4.0, 0)
	process.damping_min = 2.5
	process.damping_max = 3.5
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.6
	process.color_initial_ramp = FxKit.palette(CONFETTI_COLORS)
	process.color_ramp = FxKit.fade(Color.WHITE, 0.75)
	process.scale_min = 0.7
	process.scale_max = 1.2
	process.angle_min = -180.0
	process.angle_max = 180.0
	process.angular_velocity_min = -360.0
	process.angular_velocity_max = 360.0
	var particles := FxKit.emitter("Confetti", 70, 2.6, process, FxKit.quad(0.22), true)
	particles.position = Vector3(0, 1.2, 0)
	particles.local_coords = true  # rides along on the lap of honour
	return particles
