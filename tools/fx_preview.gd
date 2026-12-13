extends Node
## Stills of the V4 effects, one moment each, for checking them by eye:
##   godot --path . res://tools/fx_preview.tscn -- --out=/absolute/dir [--players=2] [--calm]
## Writes fx_boost.png, fx_drift.png, fx_dust.png, fx_sparks.png,
## fx_landing.png, fx_star.png and fx_finish.png into --out, then quits.
## Free drive on greybox_01 (race mode with AI for the finish shot); the car
## is driven by script, so the run needs no hands.

var _out := ""
var _main: Node


func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	_out = args.get("out", OS.get_user_data_dir())
	if args.has("calm"):
		Settings.set_value(&"game/calm_screen", true)
	await _shot_free("fx_boost", 150.0, 0.0, 140, func(car: Car, t: int) -> void:
		if t == 90:
			car.boost(1.35, 2.0))
	await _shot_free("fx_drift", 150.0, 0.0, 125, func(car: Car, t: int) -> void:
		if t > 100:
			car.steer_input = 1.0)
	await _shot_free("fx_dust", 150.0, 7.5, 90, func(car: Car, _t: int) -> void:
		car.steer_input = 0.0)
	await _shot_free("fx_sparks", 150.0, 9.0, -2, func(car: Car, _t: int) -> void:
		car.steer_input = 0.2 if car.get_wall_contact() != Vector3.ZERO else 0.5)
	await _shot_free("fx_landing", 10.0, -3.0, -1, func(car: Car, _t: int) -> void:
		car.steer_input = 0.0)
	await _shot_free("fx_star", 150.0, 0.0, 80, func(car: Car, t: int) -> void:
		if t == 70:
			car.add_star())
	await _shot_finish(int(args.get("players", "1")))
	get_tree().quit()


## Drive from `distance` m round the lap at `offset` m across, call `drive`
## each physics tick, and save a still at tick `at` (or 8 ticks after the car
## lands when `at` is -1, or after 12 ticks scraping a wall when it is -2).
func _shot_free(shot: String, distance: float, offset: float, at: int, drive: Callable) -> void:
	Game.track_id = "greybox_01"
	Game.mode = Game.Mode.FREE_DRIVE
	_main = load("res://game/race/main.tscn").instantiate()
	add_child(_main)
	await get_tree().process_frame
	var car: Car = _main.car
	var track: Track = _main.track
	car.player_slot = -1
	var start := track.transform_at(track.index_at_distance(distance))
	start.origin += start.basis.x * offset
	car.respawn(start)
	var landed: Array[bool] = [false]
	var landed_at := -1
	car.landed.connect(func(_air: float) -> void: landed[0] = true)
	var scraping := 0
	var t := 0
	while true:
		car.throttle = 1.0
		drive.call(car, t)
		await get_tree().physics_frame
		t += 1
		if landed[0]:
			landed_at += 1
		if car.is_scraping():
			scraping += 1
		if (at >= 0 and t >= at) or landed_at >= 7 or (at == -2 and scraping >= 12) or t > 600:
			break
	await _save(shot)
	_main.queue_free()
	await get_tree().process_frame


## A short race, then the finish: celebration and the orbit camera.
func _shot_finish(players: int) -> void:
	Game.track_id = "greybox_01"
	Game.mode = Game.Mode.RACE
	Game.player_count = players
	Game.ai_count = 3
	_main = load("res://game/race/main.tscn").instantiate()
	add_child(_main)
	await get_tree().process_frame
	var race: RaceManager = _main.race
	race.start_now()
	for car: Car in _main.player_cars:
		var driver := AiDriver.new()
		driver.setup(_main.track, 3)
		car.add_child(driver)
	for i in 180:
		await get_tree().physics_frame
	for slot in _main.player_cars.size():
		_main.celebration.celebrate(_main.player_cars[slot], slot + 1, _main.cameras[slot])
	for view_camera: ChaseCamera in _main.cameras:
		view_camera.start_orbit()
	for i in 100:
		await get_tree().physics_frame
	for view_camera: ChaseCamera in _main.cameras:
		print("[fx] orbit camera %.1f m from its car" % view_camera.global_position.distance_to(view_camera.car.body.global_position if view_camera.car else _main.car.body.global_position))
	await _save("fx_finish")
	_main.queue_free()
	await get_tree().process_frame


func _save(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join(shot + ".png")
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("[fx] %s: %s" % [path, error_string(err)])
