extends Node
## Prints a car's height, speed and ground contact along a stretch of track at
## full throttle, for designing jumps and placing stars over them.
##   godot --headless --fixed-fps 60 --path . res://tests/jump_trace.tscn -- --track=greybox_01 --from=220 --to=310 [--offset=0]


func _ready() -> void:
	var args := DevTools.args
	Game.track_id = args.get("track", "greybox_01")
	var from := float(args.get("from", "0"))
	var to := float(args.get("to", "100"))
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	var car: Car = main.car
	var track: Track = main.track
	car.landed.connect(func(t): print("        landed after %.2f s in the air" % t))
	await get_tree().physics_frame
	car.respawn(track.transform_at(track.index_at_distance(from), float(args.get("offset", "0"))))
	print("  dist  height  speed")
	for i in 60 * 20:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		var p := car.ball.global_position
		var d := track.progress_at(p, track.nearest_index(p))
		if i % 3 == 0:
			print("  %5.1f  %5.2f  %5.1f  %s" % [d, p.y - Car.BALL_RADIUS, car.forward_speed, "" if car.grounded else "air"])
		if d > to and d < to + 20.0:
			break
	get_tree().quit()
