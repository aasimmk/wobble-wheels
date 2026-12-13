extends Node
## Headless driving check for the car controller on the test area. Run with:
##   godot --headless --path . res://tests/drive_smoke.tscn
## Exits 0 on success, 1 on failure. Checks behaviour, not feel.

var _failures := 0
var _car: Car
var _area: Node3D


func _ready() -> void:
	Game.track_id = "test_area"
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	_car = main.car
	_area = main.track
	Game.player_count = 1
	await _seconds(0.5)

	_expect(_car.grounded, "car settles on the ground")
	var start := _car.ball.global_position

	await _hold(["p1_accelerate"], 2.0)
	_expect(_car.forward_speed > _car.stats.max_speed * 0.9, "reaches top speed in 2 s (%.1f m/s)" % _car.forward_speed)
	_expect(start.z - _car.ball.global_position.z > 15.0, "drives forward (north)")
	_expect(absf(_car.ball.global_position.x - start.x) < 0.5, "drives straight with no steering")

	var heading_before := _car.heading
	await _hold(["p1_accelerate", "p1_right"], 0.8)
	_expect(_car.heading < heading_before - 0.5, "steering right turns right")
	_expect(_car.grounded, "stays on the ground in a hard turn")
	_expect(_car.body.global_basis.y.dot(Vector3.UP) > 0.95, "body stays upright in a hard turn")

	await _hold(["p1_brake"], 0.8)
	_expect(absf(_car.forward_speed) < 0.5, "brakes to a stop in 0.8 s, then waits (%.1f m/s)" % _car.forward_speed)

	await _hold(["p1_brake"], 1.5)
	_expect(_car.forward_speed < -2.0, "holding brake when stopped reverses")

	await _hold(["p1_reset"], 0.1)
	await _seconds(0.3)
	_expect(_car.ball.global_position.distance_to(Vector3(0, 0.5, 30)) < 0.6, "reset returns to spawn")

	# Ramp straight ahead of spawn: drive over it and check the landing.
	var was_airborne := false
	for i in 300:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		was_airborne = was_airborne or not _car.grounded
	Input.action_release("p1_accelerate")
	await _seconds(1.5)
	_expect(was_airborne, "ramp launches the car")
	_expect(_car.grounded, "car lands back on its wheels")
	_expect(_car.body.global_basis.y.dot(Vector3.UP) > 0.95, "body upright after landing")

	# Point the car at the red cone and drive into it.
	var touched := []
	_area.target_touched.connect(func(target_name): touched.append(target_name))
	var red: Vector3 = _area.TARGETS["red"]["at"]
	var from := red + Vector3(0, 0, 15)
	_car.respawn(Transform3D(Basis.IDENTITY, from))
	await _hold(["p1_accelerate"], 3.0)
	_expect(touched.has("red"), "touching the red cone is detected")

	# Body motion (V2): after a squash and a hard stop, the visible
	# body returns exactly to rest once the car sits still.
	var toy := _car.model as ToyCarModel
	_expect(toy != null, "the car uses the toy car model")
	if toy:
		_car.squash()
		await _hold(["p1_brake"], 0.5)
		await _seconds(3.0)
		var pivot := toy.get_node("BodyPivot") as Node3D
		_expect(_car.model.scale.is_equal_approx(Vector3.ONE), "squash returns to scale 1 (%s)" % _car.model.scale)
		_expect(pivot.rotation.length() < 0.002, "nose dip and roll return to rest (%s)" % pivot.rotation)
		_expect(absf(pivot.position.y - ToyCarModel.PIVOT_Y) < 0.002, "body height returns to rest (%.4f)" % pivot.position.y)

	await _check_air_slow()

	await _check_bumpers(main)

	await _check_hover(main.camera as ChaseCamera)

	print("drive_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


## Review M5: a puddle slowdown while airborne takes the speed at once and
## is not applied again on landing.
func _check_air_slow() -> void:
	print("  [air slow]")
	_car.respawn(Transform3D(Basis.IDENTITY, Vector3(20, 4, 30)))
	await get_tree().physics_frame
	_car.ball.linear_velocity = Vector3(0, 0, -10)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_expect(not _car.grounded, "the car is in the air")
	var before := Vector2(_car.ball.linear_velocity.x, _car.ball.linear_velocity.z).length()
	_car.slow(0.5)
	var after := Vector2(_car.ball.linear_velocity.x, _car.ball.linear_velocity.z).length()
	_expect(absf(after - before * 0.5) < 0.05, "slowed in the air loses the speed at once (%.2f -> %.2f m/s)" % [before, after])
	var last_air_speed := after
	var frames := 0
	while not _car.grounded and frames < 120:
		last_air_speed = Vector2(_car.ball.linear_velocity.x, _car.ball.linear_velocity.z).length()
		await get_tree().physics_frame
		frames += 1
	_expect(_car.grounded, "the car lands")
	await get_tree().physics_frame
	var landed := absf(_car.forward_speed)
	_expect(landed > last_air_speed * 0.9, "no second slowdown on landing (%.2f -> %.2f m/s)" % [last_air_speed, landed])
	_car.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 0, 30)))
	await _seconds(0.3)


## Hover mode (racers plan A2, A6, A8) with a test-only flyer: a placeholder
## model of kind flyer on the starter's stats. The model floats on HoverPivot
## while Body and the camera stay put, the soft shadow stays on the road, the
## camera rises by the kind's lift, no skid marks are laid, the glide lean and
## landing dip return to rest, and going back to a car undoes all of it.
func _check_hover(camera: ChaseCamera) -> void:
	print("  [hover]")
	var calm_before := bool(Settings.get_value(&"game/calm_screen"))
	Settings.set_value(&"game/calm_screen", false)
	var spawn := Transform3D(Basis.IDENTITY, Vector3(0, 0, 30))
	var car_def := Game.car_def()

	_car.respawn(spawn)
	await _seconds(1.0)
	var car_view := camera.global_position.y - _car.body.global_position.y
	var skids := SkidMarks.new()
	_car.brake = 1.0
	_car.forward_speed = SkidMarks.BRAKE_SPEED + 3.0
	_expect(_car.leaves_skid_marks and skids.call("_is_skidding", _car), "a car braking hard leaves skid marks")

	var flyer := CarDef.new()
	flyer.id = "test_flyer"
	flyer.kind = "flyer"
	flyer.stats = _car.stats
	flyer.model_script = load("res://game/cars/placeholder_model.gd")
	_car.apply_def(flyer)
	_car.respawn(spawn)
	_expect(_car.kind == RacerKind.FLYER and is_equal_approx(_car.hover_height, 0.5), "a flyer floats 0.5 m (%.2f)" % _car.hover_height)
	_car.brake = 1.0
	_car.forward_speed = SkidMarks.BRAKE_SPEED + 3.0
	_expect(not _car.leaves_skid_marks and not skids.call("_is_skidding", _car), "a flyer braking hard leaves no skid marks")
	skids.free()
	await _seconds(1.0)

	# Idle for two bob periods: the model bobs, Body and the camera do not.
	var pivot_lo := INF
	var pivot_hi := -INF
	var cam_lo := INF
	var cam_hi := -INF
	for i in roundi(Car.HOVER_BOB_PERIOD * 2.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		pivot_lo = minf(pivot_lo, _car.hover_pivot.position.y)
		pivot_hi = maxf(pivot_hi, _car.hover_pivot.position.y)
		cam_lo = minf(cam_lo, camera.global_position.y)
		cam_hi = maxf(cam_hi, camera.global_position.y)
	_expect(pivot_hi - pivot_lo > 0.1 and absf((pivot_hi + pivot_lo) * 0.5 - 0.5) < 0.02,
		"the model bobs around 0.5 m on HoverPivot (%.3f..%.3f m)" % [pivot_lo, pivot_hi])
	_expect(cam_hi - cam_lo < 0.005, "the camera does not bob (moved %.4f m)" % (cam_hi - cam_lo))
	var flyer_view := camera.global_position.y - _car.body.global_position.y
	_expect(absf(flyer_view - car_view - 0.6) < 0.08, "the camera rises by the flyer's 0.6 m lift (%.2f m)" % (flyer_view - car_view))
	var shadow := _car.body.get_node_or_null("HoverShadow") as Node3D
	_expect(shadow != null and shadow.get_parent() == _car.body and absf(shadow.position.y) < 0.05,
		"the soft shadow hangs on Body, on the road")

	# Calm screen: no bob at all.
	Settings.set_value(&"game/calm_screen", true)
	await _seconds(0.3)
	var calm_lo := INF
	var calm_hi := -INF
	for i in 40:
		await get_tree().physics_frame
		calm_lo = minf(calm_lo, _car.hover_pivot.position.y)
		calm_hi = maxf(calm_hi, _car.hover_pivot.position.y)
	_expect(calm_hi - calm_lo < 0.001, "Calm screen stops the bob (%.4f m)" % (calm_hi - calm_lo))

	# Over the ramp: a nose-down glide in the air, then back to rest.
	_car.respawn(spawn)
	var lean := 0.0
	var airborne := false
	for i in 300:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		if not _car.grounded:
			airborne = true
			lean = minf(lean, _car.hover_pivot.rotation.x)
	Input.action_release("p1_accelerate")
	_expect(airborne and lean < -0.08, "a flyer glides nose down off the ramp (%.1f°)" % rad_to_deg(lean))
	await _hold(["p1_brake"], 1.0)
	await _seconds(2.0)
	_expect(_car.hover_pivot.rotation.length() < 0.002 and absf(_car.hover_pivot.position.y - 0.5) < 0.002,
		"lean and landing dip return to rest (%s, %.4f m)" % [_car.hover_pivot.rotation, _car.hover_pivot.position.y])
	_expect(_car.body.global_basis.y.dot(Vector3.UP) > 0.95, "Body stays upright under a hovering model")
	Settings.set_value(&"game/calm_screen", calm_before)

	# Back to the car: no hover, no hover shadow, its own shadow visible again.
	_car.apply_def(car_def)
	_car.respawn(spawn)
	await _seconds(0.5)
	_expect(_car.kind == RacerKind.CAR and _car.hover_pivot.transform == Transform3D.IDENTITY,
		"back on a car, the model sits on the road again")
	var own := _car.model.find_child("ContactShadow", true, false) as Node3D
	_expect(_car.body.get_node_or_null("HoverShadow") == null and (own == null or own.visible),
		"the hover shadow is gone and the car's own shadow shows")


## Car-to-car bumper (review G1), for a car, a truck and a jetpack hero: two
## racers that steer into each other side by side, and one that runs into the
## back of a slower one, never sink into each other by more than 0.35 m (the
## 1 m ball alone let them overlap by nearly a metre side by side and two nose
## to tail), and the push never launches either one. The pair parks first so
## nothing else is near.
func _check_bumpers(main: Node) -> void:
	print("  [bumpers]")
	var other: Car = load("res://game/cars/car.tscn").instantiate()
	other.name = "BumperCar"
	other.player_slot = -1
	main.add_child(other)
	_car.player_slot = -1
	for id in ["pip", "boulder", "zip_zola"]:
		var def: CarDef = load("res://game/cars/roster/%s.tres" % id)
		_car.apply_def(def)
		other.apply_def(def)
		await get_tree().physics_frame
		# Side by side, 3 m apart, nosing 15 degrees towards each other.
		_car.respawn(Transform3D(Basis(Vector3.UP, deg_to_rad(-15.0)), Vector3(70, 0, 80)))
		other.respawn(Transform3D(Basis(Vector3.UP, deg_to_rad(15.0)), Vector3(73, 0, 80)))
		var side := await _bump_run(other, 1.0, 1.0, 2.0)
		_expect(side.x > -0.35, "%s: side by side, bumpers overlap at most 0.35 m (%.2f m)" % [id, side.x])
		_expect(side.y < 3.0, "%s: side by side, no launch (%.1f m/s up)" % [id, side.y])
		# Nose to tail: the back car at full throttle, the front one at a third.
		_car.respawn(Transform3D(Basis.IDENTITY, Vector3(80, 0, 80)))
		other.respawn(Transform3D(Basis.IDENTITY, Vector3(80, 0, 92)))
		var tail := await _bump_run(other, 0.3, 1.0, 3.0)
		_expect(tail.x > -0.35, "%s: nose to tail, bumpers overlap at most 0.35 m (%.2f m)" % [id, tail.x])
		_expect(tail.y < 3.0, "%s: nose to tail, no launch (%.1f m/s up)" % [id, tail.y])
		_expect(_car.grounded and other.grounded, "%s: both still on the ground" % id)
	_car.throttle = 0.0
	other.queue_free()
	_car.apply_def(Game.car_def(Game.CARS[0]))
	_car.player_slot = 0
	_car.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 0, 30)))
	await _seconds(0.5)


## Drives `_car` at throttle `front` and `other` at `back` for `seconds`, the
## other steering straight. Returns (smallest bumper gap, fastest rise).
func _bump_run(other: Car, front: float, back: float, seconds: float) -> Vector2:
	var smallest := INF
	var rise := 0.0
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		_car.throttle = front
		_car.steer_input = 0.0
		other.throttle = back
		other.steer_input = 0.0
		await get_tree().physics_frame
		smallest = minf(smallest, Car.bumper_gap(_car, other))
		rise = maxf(rise, maxf(_car.ball.linear_velocity.y, other.ball.linear_velocity.y))
	_car.throttle = 0.0
	other.throttle = 0.0
	return Vector2(smallest, rise)


func _hold(actions: Array, seconds: float) -> void:
	var frames := roundi(seconds * Engine.physics_ticks_per_second)
	for i in frames:
		for a in actions:
			Input.action_press(a)
		await get_tree().physics_frame
	for a in actions:
		Input.action_release(a)


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func _expect(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1
