extends Node
## Frame time of a race, from the performance-optimization skill (Pattern 3),
## extended to run with the real renderer so GPU work counts too.
##
## Run uncapped, with a window (not headless), on this Mac:
##   godot --path . --disable-vsync --max-fps 0 res://tools/frame_stats.tscn -- \
##       --track=greybox_04 --players=2 --ai=4 --frames=900 --budget=16.6
## A scene rather than a --script runner, because the game's scripts need the
## autoloads, which --script does not register. Both player cars are driven
## by the AI so the run needs no hands. Prints
## average, p95, p99 and worst frame in ms, draw calls and primitives, and
## exits 1 when p95 is over the budget.
## `--cars=wren,boulder` picks the players' racers (racers plan, A8: one
## player on a flyer, one on a truck); the AI field mixes every kind.
## `--no-life=1` runs without the ambient life, `--drop=Sounds,Leap_*` without
## the named parts of it, and `--spikes=20` prints every frame over 20 ms
## with the life clock (ambient life plan, frame-time cost).


func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			var parts := arg.trim_prefix("--").split("=", true, 1)
			args[parts[0]] = parts[1]
	var frames := int(args.get("frames", "900"))
	var budget := float(args.get("budget", "16.6"))
	OS.low_processor_usage_mode = false
	Game.track_id = args.get("track", "greybox_04")
	Game.mode = Game.Mode.RACE
	Game.player_count = int(args.get("players", "2"))
	Game.ai_count = int(args.get("ai", "4"))
	Game.laps = 9
	var picks: PackedStringArray = String(args.get("cars", "")).split(",", false)
	for i in mini(picks.size(), Game.car_ids.size()):
		Game.car_ids[i] = picks[i]
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	for car: Car in main.player_cars:
		var driver := AiDriver.new()
		driver.name = "AiDriver"
		driver.setup(main.track, car.get_index())
		car.add_child(driver)
	# --no-life=1 takes the ambient life out, for the life plan's cost check
	# (a world's frame time with and without it).
	if args.get("no-life", "0") == "1":
		for node in main.track.find_children("Life", "", true, false):
			node.queue_free()
	# --drop=Sounds,Leap* removes the life nodes matching any of the names
	# (find_children patterns), to find which part of the life costs what.
	for pattern in String(args.get("drop", "")).split(",", false):
		for life in main.track.find_children("Life", "", true, false):
			for node in life.find_children(pattern, "", true, false):
				node.queue_free()
	main.race.start_now()
	for i in 120:  # skip loading and first-use shader compiles
		await get_tree().process_frame

	var ms := PackedFloat64Array()
	var draws := 0.0
	var prims := 0.0
	var last := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		# --spikes=MS lists every frame longer than MS, with the life clock,
		# to match a hitch to whatever first appeared on screen then.
		if args.has("spikes") and ms[-1] > float(args["spikes"]):
			print("SPIKE frame=%d ms=%.1f life_clock=%.2f" % [i, ms[-1], Life.clock])
		last = now
		draws = maxf(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		prims = maxf(prims, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	ms.sort()
	var avg := 0.0
	for v in ms:
		avg += v / ms.size()
	var p95 := ms[int(ms.size() * 0.95)]
	var p99 := ms[int(ms.size() * 0.99)]
	print("FRAME %s players=%s ai=%s: avg=%.2fms p95=%.2fms p99=%.2fms max=%.2fms (%.0f fps avg) draw_calls<=%d primitives<=%d" % [
		Game.track_id, Game.player_count, Game.ai_count, avg, p95, p99, ms[-1], 1000.0 / avg, draws, prims])
	get_tree().quit(1 if p95 > budget else 0)
