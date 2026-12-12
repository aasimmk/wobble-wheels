extends Node
## Developer command-line switches, passed after a lone "--":
##   godot --path . -- --screenshot=/abs/path.png [--hold=p1_accelerate,p1_right] [--wait=3]
##   godot --path . -- --track=test_area
##   godot --path . -- --at=230     start the car 230 m round the lap
##       (--offset=2.5 starts it 2.5 m right of the centre line, as a
##       feature's offset counts)
##   godot --path . -- --screenshot=... --after=splash --wait=0.3  count
##       --wait from the player car's first fx of that id (splash, land,
##       wall_bump...), to catch an effect mid-flight
##   godot --path . -- --race [--players=2] [--ai=4] [--laps=1] [--go]
##       straight into a race; --go skips the countdown, --autopilot lets
##       the AI drive the player cars (for screenshots and demos)
##   godot --path . -- --race --kind=flyer  a race of one racer kind (car,
##       truck, flyer, jetpack): the players get the kind's first racer
##       unless --car names one, and the AI field is that kind
##   godot --path . -- --quality=low  try a quality preset for this run only
##       (not saved; pair low with --rendering-method gl_compatibility)
##   godot --path . -- --benchmark  run the first-launch quality benchmark on
##       the title screen, print what it would pick (without saving) and quit
##   godot --path . -- --stars=15   start this run with 15 stars in a
##       throwaway bank (user://stars_dev.cfg, never the real one); a race
##       still adds to it, so --stars=19 and a race shows the new-car card
##   godot --path . -- --trophies=greybox_01:1,paris:2  start this run with
##       those trophies (track:place) in a throwaway case
##       (user://trophies_dev.cfg, never the real one); --trophies= starts
##       it empty, so a race shows the new-trophy pop
##   godot --path . -- --race-speed=2  every car at the Fast race speed for this
##       run only (0 slow, 1 normal; not saved)
##   godot --path . -- --page=cars --car=corsaro_v  open the car pick on
##       that car, even when it is locked
##   godot --path . -- --outfit=1   both players' character racers in their
##       alternate suit and helmet for this run only (not saved)
##   godot --path . -- --weather=rain  force rain (or snow, or clear) on
##       any track for this run, whatever the world and the Weather setting
##       say (weather and laps plan, A7)
##   godot --path . -- --page=worlds --backdrop=jungle  the menu with that
##       track behind it and its tile in focus, without starting a race
## --hold presses the listed actions for the whole run, --wait is the delay in
## seconds before the screenshot, and the game quits once it is saved. The
## ambient life clock is pinned for a screenshot (at 30 s, or --life-clock=T),
## so stills compare run to run.
## Does nothing when no switches are given.


## Parsed switches, e.g. {"track": "greybox_02", "at": "230"}.
var args := {}


func _ready() -> void:
	args = _parse(OS.get_cmdline_user_args())
	if args.has("quality") and args["quality"] in Quality.LEVELS:
		Quality.forced_level = args["quality"]
		Quality.apply(get_tree())
	if args.has("benchmark"):
		_run_benchmark.call_deferred()
	if args.has("track"):
		Game.track_id = args["track"]
	if args.has("car"):
		Game.car_id = args["car"]
	if args.has("kind") and RacerKind.is_kind(StringName(args["kind"])):
		Game.race_kind = StringName(args["kind"])
		if not args.has("car"):
			Game.car_id = Game.racers_of(Game.race_kind)[0]
	if args.has("outfit"):
		var outfit := clampi(int(args["outfit"]), 0, CharacterModel.OUTFIT_COUNT - 1)
		Game.outfits = [outfit, outfit] as Array[int]
	if args.has("race-speed"):
		Game.race_speed = Settings.DEFAULTS.race_speed_scales[clampi(int(args["race-speed"]), 0, 2)]
	if args.has("stars"):
		StarBank.path = StarBank.DEV_PATH
		StarBank.set_unsaved(int(args["stars"]))
	if args.has("trophies"):
		Trophies.path = Trophies.DEV_PATH
		Trophies.best.clear()
		for pair: String in String(args["trophies"]).split(",", false):
			var bits := pair.split(":")
			if bits.size() == 2 and bits[1].is_valid_int():
				Trophies.best[bits[0]] = clampi(int(bits[1]), 1, Trophies.PODIUM)
		Trophies.changed.emit()
	if args.has("race"):
		Game.mode = Game.Mode.RACE
	if args.has("players"):
		Game.player_count = int(args["players"])
	if args.has("ai"):
		Game.ai_count = int(args["ai"])
	if args.has("laps"):
		Game.laps = maxi(int(args["laps"]), 1)
	if args.has("hold"):
		_hold.call_deferred(args["hold"].split(","))
	if args.has("screenshot"):
		# Background life holds still at one moment, so stills compare.
		Life.pin_clock(float(args.get("life-clock", "30")))
		var wait := float(args.get("wait", "2"))
		if args.has("after"):
			await _player_fx(StringName(args["after"]))
		await get_tree().create_timer(wait).timeout
		await RenderingServer.frame_post_draw
		var camera := get_viewport().get_camera_3d()
		if camera:
			print("[dev] camera at %s looking %s" % [camera.global_position.snapped(Vector3.ONE * 0.1), (-camera.global_basis.z).snapped(Vector3.ONE * 0.01)])
		var image := get_viewport().get_texture().get_image()
		var err := image.save_png(args["screenshot"])
		print("[dev] screenshot %s: %s" % [args["screenshot"], error_string(err)])
		get_tree().quit()


## Wait for the first player car's fx `id` (the main scene's player_cars[0]).
## Never returns if the car never fires it, so run with a timeout.
func _player_fx(id: StringName) -> void:
	var car: Car = null
	while car == null:
		await get_tree().process_frame
		var main := get_tree().current_scene
		var cars: Variant = main.get("player_cars") if main else null
		if cars is Array and not (cars as Array).is_empty():
			car = (cars as Array)[0]
	while true:
		var got: Array = await car.fx
		if got[0] == id:
			return


func _hold(actions: PackedStringArray) -> void:
	for action_name in actions:
		if InputMap.has_action(action_name):
			Input.action_press(action_name)


func _parse(raw: PackedStringArray) -> Dictionary:
	var out := {}
	for arg in raw:
		if arg.begins_with("--") and "=" in arg:
			var parts := arg.trim_prefix("--").split("=", true, 1)
			out[parts[0]] = parts[1]
		elif arg.begins_with("--"):
			out[arg.trim_prefix("--")] = "1"
	return out


func _run_benchmark() -> void:
	var bench := QualityBenchmark.new()
	bench.save = false
	bench.picked.connect(func(_level: String) -> void: get_tree().quit())
	get_tree().root.add_child(bench)
