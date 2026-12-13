class_name CarEffects
extends Node3D
## One car's particle effects (visual polish plan, phase V4). Lives under the
## car's Body, so it follows the car's interpolated position; particles are
## left behind in the world (local_coords off). Every emitter is made once
## here and reused, so nothing is created or freed while racing.
##
##   dust      rear wheels on the verge (grass clippings and dirt)
##   smoke     rear wheels while drifting (skid marks are game/tracks/skid_marks.gd)
##   sparks    while scraping along a wall, plus a burst on a wall hit
##   puff      a ring of dust on landing
##   sparkle   a gold burst when a star is collected
##   spray     a pale mist behind the wheels on a wet road in rain
##             (weather and laps plan, A5); off on Low
##
## In snow the verge dust turns white: snow puffs instead of grass and dirt.
##
## Racer kinds (racers plan, A7, F9), by `Car.trail_effect`:
##   sparkle_streak  a flyer leaves a soft trail of pale sparkles at speed
##   jet_plume       a jetpack hero leaves warm soft puffs below the pack,
##                   more under boost; halved under Calm screen
##   dust            a truck's dust is wider and fuller, from the big tyres
##   downdraft       a hovering racer over a surface zone (mud, sand, ice,
##                   jelly) or the verge stirs it up from under the body, so
##                   the slowdown reads as the ground pulling at it
## Trails are soft gradients that never pulse, so they add no flashes (F5).
##
## Visual only: reads the car, never writes to it.

## Rear axle, in Body space (nose faces -Z).
const REAR := Vector3(0.0, 0.12, 0.8)
## No dust below this speed (m/s).
const MIN_SPEED := 3.0
## No tyre spray below this speed (m/s).
const SPRAY_SPEED := 8.0
## Spray fades out between these distances from the camera, metres (the
## chase camera sits about 5.5 m behind the car).
const SPRAY_FADE := Vector2(3.0, 6.0)

var car: Car

var _dust: GPUParticles3D
var _smoke: GPUParticles3D
var _sparks: GPUParticles3D
var _spark_burst: GPUParticles3D
var _puff: GPUParticles3D
var _sparkle: GPUParticles3D
## The racer kind's trail (sparkle streak or jet plume), or null.
var _trail: GPUParticles3D
var _trail_kind: StringName = &""
var _downdraft: GPUParticles3D
var _dust_kind: StringName = &""
var _spray: GPUParticles3D
## The dust's grass-and-dirt colours, and white for snow puffs.
var _dust_colors: GradientTexture1D
var _snow_colors: GradientTexture1D
var _snowy := false


## Make the effects for `for_car` and hang them under its Body.
static func attach(for_car: Car) -> CarEffects:
	var effects := CarEffects.new()
	effects.name = "Effects"
	effects.car = for_car
	for_car.body.add_child(effects)
	return effects


func _ready() -> void:
	add_to_group(Feel.GROUP)
	_build()
	car.fx.connect(_on_fx)


func _physics_process(_delta: float) -> void:
	var speed := absf(car.forward_speed)
	var anchor := car.get_effect_anchor()
	if not _dust.position.is_equal_approx(anchor):
		_dust.position = anchor
		_smoke.position = anchor
		_downdraft.position = anchor
		_spray.position = anchor
	if car.trail_effect != _trail_kind:
		_make_trail(car.trail_effect)
	if car.trail_effect != _dust_kind:
		_dust_kind = car.trail_effect
		var big := _dust_kind == &"dust"
		var dust_process := _dust.process_material as ParticleProcessMaterial
		dust_process.emission_box_extents = Vector3(1.0 if big else 0.7, 0.05, 0.15 if big else 0.1)
		dust_process.scale_min = 1.0 if big else 0.7
		dust_process.scale_max = 1.8 if big else 1.3
	var hovering := car.hover_height > 0.0
	var dusty := car.off_track or (car.surface_mods != null and car.surface_mods.dust)
	var weather := WeatherFx.falling
	var snowy := weather != null and weather.kind == WeatherDef.Kind.SNOW
	if snowy != _snowy:
		_snowy = snowy
		(_dust.process_material as ParticleProcessMaterial).color_initial_ramp = _snow_colors if snowy else _dust_colors
	_set_on(_dust, dusty and car.grounded and speed > MIN_SPEED and not hovering)
	var wet := weather != null and WeatherFx.sprays and Quality.spray_enabled()
	if wet:
		_spray.amount_ratio = Feel.calm_factor()
	_set_on(_spray, wet and car.grounded and not car.off_track and speed > SPRAY_SPEED and not hovering)
	_update_downdraft(hovering, speed)
	if _trail:
		var moving := speed > car.get_max_speed() * 0.3
		if _trail_kind == &"jet_plume":
			# Always a little plume while moving, more on a boost; half under Calm.
			_trail.amount_ratio = (1.0 if car.is_boosting() else 0.5) * Feel.calm_factor()
			_set_on(_trail, speed > MIN_SPEED or car.is_boosting())
		else:
			_trail.amount_ratio = Feel.calm_factor()
			_set_on(_trail, moving)
	_set_on(_smoke, car.is_drifting() and not car.off_track)
	var scraping := car.is_scraping()
	if scraping:
		_place_at_wall(_sparks)
	_set_on(_sparks, scraping)


## Re-read Feel.effects_scale (the quality knob).
func apply_effects_scale() -> void:
	for particles: GPUParticles3D in [_dust, _smoke, _sparks, _spark_burst, _puff, _sparkle, _downdraft, _spray, _trail]:
		if particles:
			FxKit.apply_scale(particles)


## A hovering racer over a surface zone or the verge kicks it up from under
## its body (F9): sand spray, mud spatter, ice glitter, grass and dirt.
func _update_downdraft(hovering: bool, speed: float) -> void:
	var surface := car.surface_mods
	var on := hovering and car.grounded and speed > MIN_SPEED and (car.off_track or surface != null)
	if on:
		var color := Color("80602f") if surface == null else surface.color
		if surface != null and surface.splash:
			color = Color("d8ecf5")
		var process := _downdraft.process_material as ParticleProcessMaterial
		if not process.color.is_equal_approx(color):
			process.color = color
	_set_on(_downdraft, on)


## Build (or drop) the trail for `kind`: a sparkle streak or a jet plume.
func _make_trail(kind: StringName) -> void:
	_trail_kind = kind
	if _trail:
		_trail.queue_free()
		_trail = null
	match kind:
		&"sparkle_streak":
			# Pale sparkles left hanging in the air behind a flyer, fading out.
			var streak := _make_process(Vector3(0, 0.2, 1), 25.0, 0.4, 1.0, 0.0)
			streak.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			streak.emission_box_extents = Vector3(0.35, 0.15, 0.1)
			streak.color_initial_ramp = FxKit.palette([Color("ffffff"), Color("fff3c4"), Color("d8f3ff")])
			streak.color_ramp = FxKit.fade(Color(1, 1, 1, 0.8), 0.2)
			streak.scale_curve = FxKit.size_curve(1.0, 0.2)
			streak.damping_min = 1.5
			streak.damping_max = 2.5
			_trail = FxKit.emitter("SparkleStreak", 26, 0.9, streak, FxKit.quad(0.14), false)
			_trail.position = Vector3(0.0, car.hover_height + 0.55, 0.55)
		&"jet_plume":
			# Warm soft puffs drifting down and back from the pack's nozzles.
			var plume := _make_process(Vector3(0, -1, 0.5), 15.0, 1.0, 2.0, 0.5)
			plume.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			plume.emission_box_extents = Vector3(0.12, 0.03, 0.04)
			plume.color_initial_ramp = FxKit.palette([Color("ffd9a0"), Color("ffc078"), Color("fff0d8")])
			plume.color_ramp = FxKit.fade(Color(1, 1, 1, 0.55), 0.1)
			plume.scale_curve = FxKit.size_curve(0.5, 1.6)
			plume.damping_min = 2.0
			plume.damping_max = 3.0
			_trail = FxKit.emitter("JetPlume", 20, 0.6, plume, FxKit.quad(0.4), false)
			_trail.position = Vector3(0.0, car.hover_height + 0.6, 0.45)
	if _trail:
		add_child(_trail)


func _on_fx(id: StringName, strength: float) -> void:
	match id:
		&"land":
			_puff.amount_ratio = clampf(0.4 + strength, 0.4, 1.0)
			FxKit.burst(_puff)
		&"star", &"bonus_star":
			FxKit.burst(_sparkle)
		&"wall_bump":
			_place_at_wall(_spark_burst)
			_spark_burst.amount_ratio = clampf(0.3 + strength, 0.3, 1.0)
			FxKit.burst(_spark_burst)


func _set_on(particles: GPUParticles3D, on: bool) -> void:
	on = on and particles.visible
	if particles.emitting != on:
		particles.emitting = on


## Put an emitter where the car touches the wall, low on the body side, and
## spray its sparks back and away from the wall.
func _place_at_wall(particles: GPUParticles3D) -> void:
	var normal := car.get_wall_contact()
	if normal == Vector3.ZERO:
		particles.position = Vector3(0.0, 0.3, 0.0)
		return
	var local := global_basis.inverse() * -normal
	particles.position = Vector3(local.x * 0.6, 0.3, local.z * 0.6)
	var process := particles.process_material as ParticleProcessMaterial
	var spray := Vector3(-signf(local.x) * 0.6, 0.7, 1.0).normalized()
	if not process.direction.is_equal_approx(spray):
		process.direction = spray


func _build() -> void:
	# Dust and grass clippings: a mix of tan dust and green bits, kicked up
	# and back from the rear wheels.
	var dust := _make_process(Vector3(0, 0.6, 1), 35.0, 1.5, 3.5, -5.0)
	dust.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.7, 0.05, 0.1)
	_dust_colors = FxKit.palette([Color("9c7444"), Color("80602f"), Color("4f8a26"), Color("b58f57")])
	_snow_colors = FxKit.palette([Color("ffffff"), Color("eef4fb"), Color("dde8f4")])
	dust.color_initial_ramp = _dust_colors
	dust.color_ramp = FxKit.fade(Color(1, 1, 1, 1), 0.4)
	dust.scale_curve = FxKit.size_curve(0.5, 1.0)
	dust.scale_min = 0.7
	dust.scale_max = 1.3
	dust.damping_min = 2.0
	dust.damping_max = 3.0
	_dust = FxKit.emitter("Dust", 24, 0.7, dust, FxKit.quad(0.6), false)
	_dust.position = REAR

	# Tyre smoke: pale grey, slow, growing as it rises.
	var smoke := _make_process(Vector3(0, 1, 0.6), 40.0, 0.6, 1.6, 0.6)
	smoke.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.7, 0.05, 0.1)
	smoke.color_ramp = FxKit.fade(Color(0.93, 0.93, 0.95, 0.55), 0.15)
	smoke.scale_curve = FxKit.size_curve(0.4, 1.0)
	smoke.scale_min = 0.8
	smoke.scale_max = 1.4
	smoke.damping_min = 1.0
	smoke.damping_max = 1.5
	_smoke = FxKit.emitter("Smoke", 16, 1.0, smoke, FxKit.quad(0.9), false)
	_smoke.position = REAR

	# Sparks: small bright orange dots flying back and up, falling fast.
	var sparks := _make_process(Vector3(0, 0.8, 1), 40.0, 3.0, 6.0, -14.0)
	sparks.color_initial_ramp = FxKit.palette([Color("ff9500"), Color("ff6a00"), Color("ffd000")])
	sparks.color_ramp = FxKit.fade(Color.WHITE, 0.5)
	sparks.scale_curve = FxKit.size_curve(1.0, 0.2)
	_sparks = FxKit.emitter("Sparks", 28, 0.35, sparks, FxKit.quad(0.26), false)
	var burst := sparks.duplicate() as ParticleProcessMaterial
	burst.spread = 70.0
	burst.initial_velocity_max = 7.0
	_spark_burst = FxKit.emitter("SparkBurst", 18, 0.4, burst, FxKit.quad(0.26), true)

	# Landing puff: a flat ring of dust spreading out from under the car.
	var puff := _make_process(Vector3(1, 0, 0), 180.0, 3.0, 4.5, 0.0)
	puff.flatness = 1.0
	puff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	puff.emission_ring_axis = Vector3.UP
	puff.emission_ring_radius = 0.7
	puff.emission_ring_inner_radius = 0.5
	puff.emission_ring_height = 0.0
	puff.color_ramp = FxKit.fade(Color(0.92, 0.86, 0.74, 0.8), 0.2)
	puff.scale_curve = FxKit.size_curve(0.5, 1.0)
	puff.damping_min = 5.0
	puff.damping_max = 6.0
	_puff = FxKit.emitter("Puff", 14, 0.6, puff, FxKit.quad(0.8), true)
	_puff.position = Vector3(0, 0.15, 0)

	# Star sparkle: gold and white dots bursting up and out of the car.
	var sparkle := _make_process(Vector3.UP, 75.0, 3.0, 5.0, -4.0)
	sparkle.color_initial_ramp = FxKit.palette([Color("ffc800"), Color("ffe680"), Color("ffb000")])
	sparkle.color_ramp = FxKit.fade(Color.WHITE, 0.6)
	sparkle.scale_curve = FxKit.size_curve(1.0, 0.3)
	sparkle.damping_min = 2.0
	sparkle.damping_max = 3.0
	_sparkle = FxKit.emitter("Sparkle", 14, 0.6, sparkle, FxKit.quad(0.16), true)
	_sparkle.position = Vector3(0, 0.9, 0)
	_sparkle.local_coords = true  # the sparkle rides along with the car

	# Downdraft: a low flat spray blown out from under a hovering racer.
	var downdraft := _make_process(Vector3(0, 0.35, 1), 70.0, 2.0, 3.5, -6.0)
	downdraft.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	downdraft.emission_ring_axis = Vector3.UP
	downdraft.emission_ring_radius = 0.5
	downdraft.emission_ring_inner_radius = 0.2
	downdraft.emission_ring_height = 0.0
	downdraft.color_ramp = FxKit.fade(Color(1, 1, 1, 0.8), 0.3)
	downdraft.scale_curve = FxKit.size_curve(0.5, 1.0)
	downdraft.damping_min = 2.0
	downdraft.damping_max = 3.0
	_downdraft = FxKit.emitter("Downdraft", 18, 0.5, downdraft, FxKit.quad(0.3), false)
	_downdraft.position = REAR

	# Tyre spray: a low pale mist thrown back from the wheels on a wet road,
	# wide and soft, gone within half a second.
	var spray := _make_process(Vector3(0, 0.35, 1), 25.0, 2.0, 4.0, -3.0)
	spray.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.75, 0.05, 0.1)
	spray.color_ramp = FxKit.fade(Color(0.88, 0.92, 0.97, 0.45), 0.2)
	spray.scale_curve = FxKit.size_curve(0.5, 1.0)
	spray.scale_min = 0.8
	spray.scale_max = 1.4
	spray.damping_min = 2.0
	spray.damping_max = 3.0
	_spray = FxKit.emitter("Spray", 20, 0.5, spray, _spray_quad(), false)
	_spray.position = REAR

	for particles: GPUParticles3D in [_dust, _smoke, _sparks, _spark_burst, _puff, _sparkle, _downdraft, _spray]:
		add_child(particles)


## The spray's quad: the shared particle look, but faded out before it
## reaches the chase camera. The car drives on and leaves its spray hanging
## in the air, so the camera passes through it; nothing may come at the lens.
static func _spray_quad() -> QuadMesh:
	var quad := FxKit.quad(0.7).duplicate() as QuadMesh
	var mat := quad.material.duplicate() as StandardMaterial3D
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = SPRAY_FADE.x
	mat.distance_fade_max_distance = SPRAY_FADE.y
	quad.material = mat
	return quad


## A process material with the usual settings. Direction is in the emitter's
## own space; the emitters turn with the car.
func _make_process(direction: Vector3, spread: float, speed_min: float, speed_max: float,
		gravity_y: float) -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.direction = direction.normalized()
	process.spread = spread
	process.initial_velocity_min = speed_min
	process.initial_velocity_max = speed_max
	process.gravity = Vector3(0, gravity_y, 0)
	process.particle_flag_disable_z = false
	return process
