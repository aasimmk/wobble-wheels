extends Node
## Headless checks for the V4 effects and camera feel (roadmap step 12). Run:
##   godot --headless --fixed-fps 60 --path . res://tests/feel_smoke.tscn
## Exits 0 on success, 1 on failure. Plain headless style like race_smoke.
## Done when: shake decays to zero; no flash faster than three per second;
## Calm screen halves both; effects never move a car; pressing left or
## right never swings the camera faster than the car turns.
## Racers plan (A7, F5): a flyer leaves a sparkle streak and a jetpack hero a
## jet plume, which Calm screen halves and a boost fills out.
## Arena plan (A7): a truck through the tightest arena corner, the view
## turning no faster than the truck; and in 2-player split-screen over the
## tallest arena tabletop, each view stays above the dirt and behind its truck.

var _failures := 0
var _reached_end := false
var _calm_before := false


func _ready() -> void:
	_calm_before = bool(Settings.get_value(&"game/calm_screen"))
	Settings.set_value(&"game/calm_screen", false)
	await _check_shake_decays()
	await _check_calm_shake()
	await _check_squash_overlap()
	_check_flash_limit()
	await _check_screen_flash_node()
	await _check_no_shake_when_driving()
	await _check_camera_turn()
	# Racers plan A6, A8: the same with a lifted camera (test-only racers).
	await _check_camera_turn(_test_def("flyer"))
	await _check_camera_turn(_test_def("truck"))
	await _check_arena_corner()
	await _check_arena_tabletop()
	await _check_effects_leave_car_alone()
	await _check_effects_scale_knob()
	await _check_kind_trails()
	Settings.set_value(&"game/calm_screen", _calm_before)
	Feel.set_effects_scale(1.0)
	Feel.reset_flashes()
	_reached_end = true
	_expect(_reached_end, "reached the end")
	print("feel_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


## Two hits 30 ms apart: trauma adds up, then decays to exactly 0 within
## 1 / decay seconds, and the camera offset returns to exactly zero.
func _check_shake_decays() -> void:
	var main := await _load()
	print("  [shake decays]")
	var camera: ChaseCamera = main.camera
	camera.add_trauma(0.5)
	await _frames(2)  # about 30 ms at 60 fps
	camera.add_trauma(0.5)
	var peak := camera.trauma
	_expect(peak > 0.5, "a second hit adds to the shake (%.2f)" % peak)
	var budget := ceili(60.0 / camera.shake_decay) + 1
	var frames := 0
	var moved := false
	while camera.trauma > 0.0 and frames < budget * 3:
		await get_tree().process_frame
		moved = moved or camera.shake_offset != Vector3.ZERO
		frames += 1
	_expect(moved, "the camera shakes")
	_expect(camera.trauma == 0.0, "trauma reaches exactly 0")
	_expect(frames <= budget, "within 1 / decay seconds (%d frames, budget %d)" % [frames, budget])
	await get_tree().process_frame
	_expect(camera.shake_offset == Vector3.ZERO, "shake_offset is back to Vector3.ZERO")
	camera.dip(1.0)
	frames = 0
	while camera.shake_offset == Vector3.ZERO and frames < 5:
		await get_tree().process_frame
		frames += 1
	_expect(camera.shake_offset.y < 0.0, "a landing dips the camera")
	await _frames(ceili(camera.dip_seconds * 60.0) + 2)
	_expect(camera.shake_offset == Vector3.ZERO, "and the dip ends at exactly zero")
	await _unload(main)


## Calm screen halves the largest shake and the landing dip.
func _check_calm_shake() -> void:
	var main := await _load()
	print("  [calm shake]")
	var camera: ChaseCamera = main.camera
	var normal := await _max_shake(camera)
	Settings.set_value(&"game/calm_screen", true)
	var calm := await _max_shake(camera)
	Settings.set_value(&"game/calm_screen", false)
	_expect(normal > 0.01, "a full shake moves the camera (%.3f m)" % normal)
	_expect(normal <= camera.max_shake * 1.01, "and stays small (%.3f m, cap %.2f)" % [normal, camera.max_shake])
	_expect(absf(calm - normal * 0.5) < 0.002, "calm halves it (%.3f vs %.3f m)" % [calm, normal])
	await _unload(main)


func _max_shake(camera: ChaseCamera) -> float:
	camera.add_trauma(1.0)
	var biggest := 0.0
	for i in 90:
		await get_tree().process_frame
		biggest = maxf(biggest, camera.shake_offset.length())
	return biggest


## 20 flash requests in one second: at most three show; calm: at most one,
## at half strength.
func _check_flash_limit() -> void:
	print("  [flash limit]")
	Feel.reset_flashes()
	var shown := 0
	var strength := 0.0
	for i in 20:
		var s := Feel.request_flash(1.0, 100000 + i * 50)
		if s > 0.0:
			shown += 1
			strength = maxf(strength, s)
	_expect(shown <= 3 and shown > 0, "20 requests in 1 s show %d flashes (at most 3)" % shown)
	# Sliding window: any one-second span holds at most three.
	Feel.reset_flashes()
	var times: Array[int] = []
	for i in 60:
		var at := 200000 + i * 50
		if Feel.request_flash(1.0, at) > 0.0:
			times.append(at)
	var worst := 0
	for start in times:
		var count := 0
		for t in times:
			if t >= start and t < start + 1000:
				count += 1
		worst = maxi(worst, count)
	_expect(worst <= 3, "3 s of requests: never more than 3 in any second (%d)" % worst)
	Settings.set_value(&"game/calm_screen", true)
	Feel.reset_flashes()
	var calm_shown := 0
	var calm_strength := 0.0
	for i in 20:
		var s := Feel.request_flash(1.0, 300000 + i * 50)
		if s > 0.0:
			calm_shown += 1
			calm_strength = maxf(calm_strength, s)
	Settings.set_value(&"game/calm_screen", false)
	Feel.reset_flashes()
	_expect(calm_shown <= shown / 2.0, "calm: %d flashes, half or fewer of %d" % [calm_shown, shown])
	_expect(is_equal_approx(calm_strength, strength * 0.5), "calm: flash strength %.2f is half of %.2f" % [calm_strength, strength])


## The real flash node goes through the limiter.
func _check_screen_flash_node() -> void:
	print("  [screen flash node]")
	Feel.reset_flashes()
	var flash := ScreenFlash.new()
	add_child(flash)
	for i in 20:
		flash.flash(Color.WHITE, 1.0)
	_expect(flash.shown <= 3, "ScreenFlash showed %d of 20 calls (at most 3)" % flash.shown)
	_expect(flash.get_alpha() <= ScreenFlash.MAX_ALPHA + 0.001, "a soft flash, never a white-out (alpha %.2f)" % flash.get_alpha())
	await _frames(ceili(ScreenFlash.FADE_SECONDS * 60.0) + 3)
	_expect(flash.get_alpha() == 0.0, "the flash fades out completely")
	flash.queue_free()
	Feel.reset_flashes()


## Driving along the road at top speed, no jumps or bumps: no shake at all.
func _check_no_shake_when_driving() -> void:
	var main := await _load()
	print("  [no shake when driving]")
	var camera: ChaseCamera = main.camera
	var car: Car = main.car
	var track: Track = main.track
	car.player_slot = -1
	var top := 0.0
	var shook := false
	# Start past the ramp at 35 m: a jump is not normal driving.
	car.respawn(track.transform_at(track.index_at_distance(60.0)))
	var events: Array[StringName] = []
	car.fx.connect(func(id: StringName, s: float) -> void: events.append(StringName("%s@%.0fm,%.2f" % [id, track.progress_at(car.ball.global_position, track.tracked_index(car)), s])))
	for i in 60 * 4:
		_steer_along(car, track)
		await get_tree().physics_frame
		top = maxf(top, car.get_speed_ratio())
		shook = shook or camera.trauma != 0.0 or camera.shake_offset != Vector3.ZERO
	_expect(top > 0.9, "the car reached top speed (%.0f%%)" % (top * 100.0))
	_expect(not shook, "and the camera never shook (car events: %s)" % str(events))
	await _unload(main)


## Full steer at top speed on the open test area: the view eases into the
## turn (no jump in the first 0.15 s) and never turns faster than the car.
## Before the fix it turned 8° in the first 0.15 s and peaked at 1.2× the
## car's turn rate, because it aimed into the turn at once.
func _check_camera_turn(def: CarDef = null) -> void:
	Game.track_id = "test_area"
	Game.mode = Game.Mode.FREE_DRIVE
	Game.player_count = 1
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	var camera: ChaseCamera = main.camera
	var car: Car = main.car
	if def:
		car.apply_def(def)
		car.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 0, 30)))
	print("  [camera on steering: %s]" % car.kind)
	car.player_slot = -1
	await _frames(30)
	car.throttle = 1.0
	car.steer_input = 0.0
	await _frames(120)
	var dt := 1.0 / 60.0
	var prev_dir := -camera.global_basis.z
	var prev_heading := car.heading
	var early := 0.0
	var cam_peak := 0.0
	var car_peak := 0.0
	car.steer_input = 1.0
	for i in 60:
		await get_tree().process_frame
		var dir := -camera.global_basis.z
		var step := rad_to_deg(prev_dir.angle_to(dir))
		if i < 9:
			early += step
		cam_peak = maxf(cam_peak, step / dt)
		car_peak = maxf(car_peak, rad_to_deg(absf(angle_difference(prev_heading, car.heading))) / dt)
		prev_dir = dir
		prev_heading = car.heading
	car.steer_input = 0.0
	car.throttle = 0.0
	_expect(car_peak > 45.0, "the car turned hard (%.0f°/s)" % car_peak)
	_expect(early < 3.0, "the view turns only %.1f° in the first 0.15 s of steering" % early)
	_expect(cam_peak <= car_peak * 1.05, "the view turns no faster than the car (%.0f°/s vs %.0f°/s)" % [cam_peak, car_peak])
	await _unload(main)


## Arena plan A7: the tightest corner of any arena, driven by a real truck
## along the racing line. The chase view never swings faster than the truck.
func _check_arena_corner() -> void:
	var best := ""
	var best_curve := 0.0
	var best_index := 0
	for id in Game.TRACKS:
		if not Game.is_arena(id):
			continue
		var track := (load("res://game/tracks/%s.tscn" % id) as PackedScene).instantiate() as Track
		add_child(track)
		for i in track.sample_count():
			var c := absf(track.curvature_at(i, 3))
			if c > best_curve:
				best_curve = c
				best = id
				best_index = i
		track.queue_free()
		await _frames(1)
	Game.track_id = best
	Game.mode = Game.Mode.FREE_DRIVE
	Game.player_count = 1
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	var camera: ChaseCamera = main.camera
	var car: Car = main.car
	var t: Track = main.track
	print("  [arena corner: %s, %.0f m radius, %s]" % [best, 1.0 / best_curve, car.racer_id])
	car.respawn(t.transform_at(posmod(best_index - roundi(35.0 / t.sample_spacing), t.sample_count())))
	car.player_slot = -1
	await _frames(10)
	var dt := 1.0 / 60.0
	var prev_dir := -camera.global_basis.z
	var prev_heading := car.heading
	var cam_peak := 0.0
	var car_peak := 0.0
	for i in 60 * 5:
		var index := t.nearest_index(car.ball.global_position)
		var target := t.racing_point((index + 5) % t.sample_count())
		var to_target := target - car.ball.global_position
		var diff := angle_difference(car.heading, atan2(-to_target.x, -to_target.z))
		car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
		car.throttle = 1.0
		await get_tree().process_frame
		var dir := -camera.global_basis.z
		cam_peak = maxf(cam_peak, absf(rad_to_deg(Vector2(prev_dir.x, prev_dir.z).angle_to(Vector2(dir.x, dir.z)))) / dt)
		car_peak = maxf(car_peak, rad_to_deg(absf(angle_difference(prev_heading, car.heading))) / dt)
		prev_dir = dir
		prev_heading = car.heading
	car.throttle = 0.0
	car.steer_input = 0.0
	_expect(car.kind == RacerKind.TRUCK, "the arena car is a truck (%s)" % car.kind)
	_expect(cam_peak > 0.0 and cam_peak <= car_peak * 1.05, "arena corner: the view turns no faster than the truck (%.0f°/s vs %.0f°/s)" % [cam_peak, car_peak])
	await _unload(main)


## Arena plan A7: 2-player split-screen over the tallest tabletop; both
## trucks take it side by side. Each view stays above the dirt (the jump
## included) and keeps its truck in front of it.
func _check_arena_tabletop() -> void:
	var best := ""
	var jump: TrackDirtJump = null
	for id in Game.TRACKS:
		if not Game.is_arena(id):
			continue
		var packed := load("res://game/tracks/%s.tscn" % id) as PackedScene
		var track := packed.instantiate() as Track
		for f in track.features:
			if f is TrackDirtJump and (jump == null or (f as TrackDirtJump).height > jump.height):
				jump = f
				best = id
		track.free()
	Game.track_id = best
	Game.mode = Game.Mode.RACE
	Game.player_count = 2
	Game.ai_count = 0
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	(main.race as RaceManager).start_now()
	var t: Track = main.track
	print("  [arena tabletop: %s at %.0f m, %.1f m tall, split-screen]" % [best, jump.distance, jump.height])
	var cars: Array[Car] = main.player_cars
	for k in cars.size():
		var start := t.index_at_distance(jump.distance - 30.0)
		cars[k].respawn(t.transform_at(start, jump.offset + (k * 2 - 1) * 1.5))
		cars[k].player_slot = -1
	await _frames(5)
	var lowest := INF
	var behind := 1.0
	for i in 60 * 4:
		for car in cars:
			car.throttle = 1.0
			car.steer_input = 0.0
		await get_tree().process_frame
		for k in cars.size():
			var cam: ChaseCamera = main.cameras[k]
			var at := cam.global_position
			var index := t.nearest_index(at)
			var ground := t.surface_point(index, clampf(t.lateral_offset(at, index), -t.road_width, t.road_width)).y
			var foot := t.feature_transform(jump)
			var along := (at - foot.origin).dot(-foot.basis.z)
			var side := absf((at - foot.origin).dot(foot.basis.x))
			if along > 0.0 and along < jump.footprint() and side < jump.width / 2.0:
				ground = maxf(ground, foot.origin.y + jump.height)
			lowest = minf(lowest, at.y - ground)
			var to_car := (cars[k].ball.global_position - at).normalized()
			behind = minf(behind, to_car.dot(-cam.global_basis.z))
	for car in cars:
		car.throttle = 0.0
	_expect(lowest > 0.3, "arena tabletop: both views stay above the dirt (lowest %.2f m)" % lowest)
	_expect(behind > 0.5, "arena tabletop: each view keeps its truck in front (worst %.2f)" % behind)
	Game.player_count = 1
	Game.ai_count = 4
	Game.mode = Game.Mode.FREE_DRIVE
	await _unload(main)


## A racer of `kind` for tests only: the starter's stats, the placeholder model.
func _test_def(kind: String) -> CarDef:
	var def := CarDef.new()
	def.id = "test_" + kind
	def.kind = kind
	def.stats = load("res://game/cars/stats/starter.tres")
	def.model_script = load("res://game/cars/placeholder_model.gd")
	return def


## Effects never change the simulation: the same drive with effects and a
## shaking camera ends where it does with effects off.
func _check_effects_leave_car_alone() -> void:
	print("  [effects leave the car alone]")
	Feel.set_effects_scale(1.0)
	var with_fx := await _scripted_drive(true)
	Feel.set_effects_scale(0.0)
	var without := await _scripted_drive(false)
	Feel.set_effects_scale(1.0)
	_expect(with_fx.distance_to(without) < 0.01, "same end position with and without effects (%.4f m apart)" % with_fx.distance_to(without))


func _scripted_drive(shake: bool) -> Vector3:
	var main := await _load()
	var camera: ChaseCamera = main.camera
	var car: Car = main.car
	car.player_slot = -1
	var effects := car.body.get_node_or_null("Effects") as CarEffects
	_expect(effects != null, "the car has its effects node")
	for i in 60 * 4:
		car.throttle = 1.0
		car.steer_input = 0.6 if (i / 60) % 2 == 0 else -0.6
		if shake and i % 20 == 0:
			camera.add_trauma(1.0)
			camera.dip(1.0)
			car.fx.emit(&"land", 1.0)
			car.fx.emit(&"star", 1.0)
			car.fx.emit(&"wall_bump", 1.0)
		await get_tree().physics_frame
	var end := car.ball.global_position
	await _unload(main)
	return end


## The quality knob: 0 hides every emitter; 1 brings them back.
func _check_effects_scale_knob() -> void:
	var main := await _load()
	print("  [effects_scale knob]")
	var car: Car = main.car
	var effects := car.body.get_node("Effects") as CarEffects
	Feel.set_effects_scale(0.0, get_tree())
	var all_off := true
	for child in effects.get_children():
		all_off = all_off and not (child as GPUParticles3D).visible
	_expect(all_off, "effects_scale 0 turns every car emitter off")
	Feel.set_effects_scale(0.5, get_tree())
	var dust := effects.get_node("Dust") as GPUParticles3D
	_expect(dust.visible and dust.amount == Feel.particle_count(24), "effects_scale 0.5 halves the counts (%d)" % dust.amount)
	Feel.set_effects_scale(1.0, get_tree())
	await _unload(main)


## Each kind's trail follows its racer: a sparkle streak behind Wren at
## speed, a jet plume under Jet Juno, halved under Calm screen.
func _check_kind_trails() -> void:
	var main := await _load()
	print("  [kind trails]")
	var car: Car = main.car
	car.player_slot = -1
	var effects := car.body.get_node("Effects") as CarEffects
	car.apply_def(Game.car_def("wren"))
	car.throttle = 1.0
	await _frames(150)
	var streak := effects.get_node_or_null("SparkleStreak") as GPUParticles3D
	_expect(streak != null and streak.emitting, "a flyer at speed leaves a sparkle streak")
	car.apply_def(Game.car_def("jet_juno"))
	await _frames(10)
	var plume := effects.get_node_or_null("JetPlume") as GPUParticles3D
	_expect(plume != null and plume.emitting and effects.get_node_or_null("SparkleStreak") == null,
		"a jetpack hero's plume replaces the streak")
	var normal := plume.amount_ratio if plume else 0.0
	Settings.set_value(&"game/calm_screen", true)
	await _frames(3)
	var calm := plume.amount_ratio if plume else 0.0
	Settings.set_value(&"game/calm_screen", false)
	_expect(normal > 0.0 and is_equal_approx(calm, normal * 0.5), "Calm screen halves the plume (%.2f -> %.2f)" % [normal, calm])
	car.boost(1.3, 1.0)
	await _frames(3)
	_expect(plume != null and plume.amount_ratio > normal, "a boost fills the plume out (%.2f)" % (plume.amount_ratio if plume else 0.0))
	car.throttle = 0.0
	await _unload(main)


## Review M6: two squashes 30 ms apart do not fight; the model ends at
## exactly scale one.
func _check_squash_overlap() -> void:
	var main := await _load()
	print("  [squash overlap]")
	var car: Car = main.car
	car.squash()
	var first: Tween = car.get("_squash_tween")
	await _frames(2)  # about 30 ms at 60 fps
	car.squash()
	_expect(first != null and not first.is_valid(), "a second squash stops the first one")
	await get_tree().create_timer(0.8).timeout
	_expect(car.model.scale == Vector3.ONE, "two squashes end at exactly scale one (%s)" % car.model.scale)
	await _unload(main)


# --- Helpers ---------------------------------------------------------------

func _load() -> Node:
	Game.track_id = "greybox_01"
	Game.mode = Game.Mode.FREE_DRIVE
	Game.player_count = 1
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	return main


func _unload(main: Node) -> void:
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _steer_along(car: Car, track: Track) -> void:
	var index := track.tracked_index(car)
	var target := track.samples[(index + 6) % track.sample_count()]
	var to_target := target - car.ball.global_position
	var diff := angle_difference(car.heading, atan2(-to_target.x, -to_target.z))
	car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
	car.throttle = 0.65 if absf(diff) > 0.35 else 1.0
	car.brake = 0.0


func _expect(ok: bool, what: String) -> void:
	print("    %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
