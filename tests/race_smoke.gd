extends Node
## Headless checks for the race loop (build plan item 4). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/race_smoke.tscn
## Exits 0 on success, 1 on failure. Plain headless style like the other
## smoke tests (no gdUnit4), so the suite needs no add-ons.

var _failures := 0


func _ready() -> void:
	for track_id in Game.TRACKS:
		await _check_gates(track_id)
	await _check_reverse_cheat()
	await _check_countdown_and_finish()
	await _check_shortcut_lap()
	await _check_positions_and_wrong_way()
	await _check_catch_up(true)
	await _check_catch_up(false)
	await _check_finished_car_ghost()
	await _check_pause_banks_stars()
	await _check_finish_bonus_and_trophy()
	Settings.reset_all()
	Game.player_count = 1
	Game.mode = Game.Mode.FREE_DRIVE
	Game.laps = 3
	print("race_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


## Gates: start line first, in order, none on a stretch a shortcut skips, and
## each only sees its own level.
func _check_gates(track_id: String) -> void:
	var main := await _load(track_id, Game.Mode.FREE_DRIVE)
	var track: Track = main.track
	print("  [%s gates]" % track_id)
	var gates := track.checkpoints
	_expect(gates.size() >= 6 and gates[0] == 0, "%d gates, the first on the start line" % gates.size())
	var ordered := true
	for i in range(1, gates.size()):
		ordered = ordered and gates[i] > gates[i - 1]
	_expect(ordered, "gates are in racing order")
	for cut in track.features_of(TrackShortcut):
		var shortcut := cut as TrackShortcut
		var inside := 0
		var before := false
		var after := false
		for g in gates:
			var d := track.distances[g]
			if fposmod(d - shortcut.distance, track.length) < fposmod(shortcut.end_distance - shortcut.distance, track.length):
				inside += 1
			var lead := fposmod(shortcut.distance - d, track.length)
			var trail := fposmod(d - shortcut.end_distance, track.length)
			before = before or lead < 30.0
			after = after or trail < 30.0
		_expect(inside == 0, "no gate on the %.0f–%.0f m stretch the shortcut skips" % [shortcut.distance, shortcut.end_distance])
		_expect(before and after, "a gate just before the shortcut leaves and just after it rejoins")
	var levels_ok := true
	var reverse_ok := true
	for g in gates.size():
		var index := gates[g]
		var p := track.samples[index]
		var t := track.tangents[index]
		var lift := Vector3.UP * 0.5
		if not track.crossed_gate(g, p - t + lift, p + t + lift):
			levels_ok = false
		if track.crossed_gate(g, p - t + Vector3.UP * 5.5, p + t + Vector3.UP * 5.5) \
				or track.crossed_gate(g, p - t - Vector3.UP * 5.0, p + t - Vector3.UP * 5.0):
			levels_ok = false
		if track.crossed_gate(g, p + t + lift, p - t + lift):
			reverse_ok = false
	_expect(levels_ok, "every gate counts a car on its road and ignores one 5 m above or below")
	_expect(reverse_ok, "no gate counts a car crossing it backwards")
	await _unload(main)


## Driving backwards over the start line and forwards again never earns a lap.
func _check_reverse_cheat() -> void:
	Game.laps = 3
	var main := await _load("greybox_01", Game.Mode.RACE, 0)
	print("  [reverse cheat]")
	var race: RaceManager = main.race
	race.start_now()
	var racer: Racer = race.racers[0]
	var track: Track = main.track
	var car: Car = racer.car
	car.player_slot = -1
	await _drive_to(car, track, 20.0)
	_expect(racer.lap == 1, "crossing the start line starts lap 1 (lap %d)" % racer.lap)
	for i in 3:
		car.respawn(track.transform_at(track.index_at_distance(6.0)))
		await _ticks(2)
		car.respawn(track.transform_at(track.index_at_distance(track.length - 6.0)))
		await _ticks(2)
		car.respawn(track.transform_at(track.index_at_distance(6.0)))
		await _ticks(2)
	_expect(racer.lap == 1 and racer.next_gate == 1, "back and forth over the line: still lap 1 (lap %d, next gate %d)" % [racer.lap, racer.next_gate])
	await _unload(main)


## Countdown holds the cars, GO releases them, a 1-lap race reaches the
## finish screen with every car ranked.
func _check_countdown_and_finish() -> void:
	Game.laps = 1
	var main := await _load("greybox_01", Game.Mode.RACE, 3)
	print("  [countdown and finish]")
	var race: RaceManager = main.race
	var track: Track = main.track
	var ticks: Array[int] = []
	race.countdown_tick.connect(func(n: int) -> void: ticks.append(n))
	var finished: Array = []
	race.race_finished.connect(func(order: Array[Racer]) -> void: finished.append(order))
	var car: Car = main.car
	var start := car.ball.global_position
	while race.state != RaceManager.State.RACING:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
	Input.action_release("p1_accelerate")
	_expect(ticks == [3, 2, 1, 0], "countdown goes 3, 2, 1, GO (%s)" % str(ticks))
	_expect(car.ball.global_position.distance_to(start) < 0.3, "accelerate does nothing before GO")
	_expect(main.racers.size() == 4, "player and 3 AI cars on the grid")
	var human: Racer = race.humans()[0]
	_expect(race.progress(human) == 0.0, "progress strip: 0 at GO")
	car.player_slot = -1
	var frames := 0
	# The progress strip's value only creeps forward along the lap (a small
	# dip is allowed near the line, where the start-line wrap is resolved).
	var last := 0.0
	var steady := true
	var halfway := false
	while finished.is_empty() and frames < 60 * 150:
		_steer_along(car, track)
		await get_tree().physics_frame
		frames += 1
		if not human.finished:
			var p := race.progress(human)
			steady = steady and p >= last - 0.01 and p >= 0.0 and p <= 1.0
			halfway = halfway or absf(p - 0.5) < 0.05
			last = maxf(last, p)
	_expect(steady and halfway, "progress strip: rises steadily through the race, past halfway (best %.2f)" % last)
	_expect(race.progress(human) == 1.0, "progress strip: 1 once finished")
	_expect(human.finished, "the player finishes the lap (%.1f s)" % human.finish_time)
	_expect(not finished.is_empty(), "the race ends after the player finishes")
	if not finished.is_empty():
		var order: Array[Racer] = finished[0]
		_expect(order.size() == 4, "results list every car")
		var places_ok := true
		for i in order.size():
			places_ok = places_ok and order[i].position == i + 1
		_expect(places_ok, "results are in place order")
	await _ticks(5)
	var screen := main.get_node_or_null("FinishScreen")
	_expect(screen != null, "the finish screen appears")
	var owner := main.get_viewport().gui_get_focus_owner() as BaseButton
	_expect(owner == null or owner.disabled, "the buttons ignore presses for the first moment")
	await _ticks(int(FinishScreen.INPUT_DELAY * 60.0) + 5)
	owner = main.get_viewport().gui_get_focus_owner() as BaseButton
	_expect(owner != null and not owner.disabled, "then play again has focus and works")
	await _unload(main)


## On greybox_04, a lap that takes the dirt shortcut still counts.
func _check_shortcut_lap() -> void:
	Game.laps = 1
	var main := await _load("greybox_04", Game.Mode.RACE, 0)
	print("  [shortcut lap]")
	var race: RaceManager = main.race
	race.start_now()
	var track: Track = main.track
	var racer: Racer = race.racers[0]
	var car: Car = racer.car
	car.player_slot = -1
	var cut: TrackShortcut = track.features_of(TrackShortcut)[0]
	await _drive_to(car, track, cut.distance - 25.0)
	# Follow the dirt path, then the road to the line.
	var target := 0
	var frames := 0
	while target < cut.points.size() and frames < 60 * 30:
		var pos := car.ball.global_position
		if Vector2(cut.points[target].x - pos.x, cut.points[target].z - pos.z).length() < 4.0:
			target += 1
			continue
		var aim := cut.points[target] - pos
		var diff := angle_difference(car.heading, atan2(-aim.x, -aim.z))
		car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
		car.throttle = 0.6 if absf(diff) > 0.3 else 1.0
		await get_tree().physics_frame
		frames += 1
	frames = 0
	while not racer.finished and frames < 60 * 90:
		_steer_along(car, track)
		await get_tree().physics_frame
		frames += 1
	_expect(racer.finished, "a lap through the shortcut counts (%.1f s)" % racer.finish_time)
	await _unload(main)


func _check_positions_and_wrong_way() -> void:
	Game.laps = 3
	var main := await _load("greybox_02", Game.Mode.RACE, 1)
	print("  [positions and wrong way]")
	var race: RaceManager = main.race
	race.start_now()
	var track: Track = main.track
	var player: Racer = race.humans()[0]
	var ai: Racer = race.racers.filter(func(r: Racer) -> bool: return not r.is_human())[0]
	var car: Car = player.car
	car.player_slot = -1
	await _drive_to(car, track, 60.0)
	_expect(is_equal_approx(car.catch_up_scale, 1.0), "solo: no catch-up lift")
	ai.car.respawn(track.transform_at(track.index_at_distance(20.0)))
	await _ticks(3)
	_expect(player.position == 1 and ai.position == 2, "the car further round is first (player %d, AI %d)" % [player.position, ai.position])
	# Turn round and drive back down the road. Park the AI car out of the way
	# first: driving towards it, a head-on bump would stop the player.
	ai.car.frozen = true
	ai.car.respawn(track.transform_at(track.index_at_distance(track.length * 0.5)))
	var index := track.tracked_index(car)
	var back := track.transform_at(index)
	back.basis = back.basis.rotated(back.basis.y, PI)
	car.respawn(back)
	for i in 60 * 2:
		car.throttle = 1.0
		car.steer_input = 0.0
		await get_tree().physics_frame
	car.throttle = 0.0
	_expect(player.wrong_way, "driving the wrong way shows the turn-around arrow")
	car.respawn(track.transform_at(track.tracked_index(car)))
	for i in 60 * 2:
		_steer_along(car, track)
		await get_tree().physics_frame
	_expect(not player.wrong_way, "the arrow goes away once driving the right way")
	await _unload(main)


## Split-screen catch-up (review G2): with player 2 far behind player 1, the
## setting on lifts player 2's top speed and paces the AI from player 2; off,
## neither happens.
func _check_catch_up(on: bool) -> void:
	Game.laps = 3
	Settings.set_value(&"game/catch_up", on)
	var main := await _load("greybox_02", Game.Mode.RACE, 1, 2)
	print("  [catch-up %s]" % ("on" if on else "off"))
	var race: RaceManager = main.race
	var track: Track = main.track
	race.start_now()
	var p1: Racer = race.humans()[0]
	var p2: Racer = race.humans()[1]
	var ai: Racer = race.racers.filter(func(r: Racer) -> bool: return not r.is_human())[0]
	for r: Racer in race.racers:
		r.car.player_slot = -1
		r.car.frozen = true
	# Level first: nobody is lifted.
	p1.car.respawn(track.transform_at(track.index_at_distance(40.0)))
	p2.car.respawn(track.transform_at(track.index_at_distance(40.0)))
	ai.car.respawn(track.transform_at(track.index_at_distance(30.0)))
	await _ticks(3)
	_expect(is_equal_approx(p2.car.catch_up_scale, 1.0), "level players: no lift")
	# Player 1 130 m up the road; player 2 and the AI car level, far behind.
	p1.car.respawn(track.transform_at(track.index_at_distance(170.0)))
	await _ticks(3)
	var gap := race.race_distance(p1) - race.race_distance(p2)
	var driver := ai.car.get_node("AiDriver") as AiDriver
	var pace_level := RaceManager.AI_PACE * race.ai_speed
	if on:
		_expect(race.catch_up, "the race reads the setting (on)")
		_expect(is_equal_approx(p2.car.catch_up_scale, 1.0 + RaceManager.CATCH_UP_LIFT),
			"player %.0f m behind gets the full %d%% lift (%.3f)" % [gap, roundi(RaceManager.CATCH_UP_LIFT * 100.0), p2.car.catch_up_scale])
		_expect(is_equal_approx(p1.car.catch_up_scale, 1.0), "the player in front gets none")
		_expect(driver.pace < pace_level + 0.05, "the AI paces to the trailing player (pace %.2f)" % driver.pace)
		# Halfway into the fade the lift is about half.
		p1.car.respawn(track.transform_at(track.index_at_distance(40.0 + RaceManager.CATCH_UP_GAP + RaceManager.CATCH_UP_FADE * 0.5)))
		await _ticks(3)
		_expect(p2.car.catch_up_scale > 1.01 and p2.car.catch_up_scale < 1.0 + RaceManager.CATCH_UP_LIFT - 0.01,
			"the lift fades in with the gap (%.3f)" % p2.car.catch_up_scale)
	else:
		_expect(not race.catch_up, "the race reads the setting (off)")
		_expect(is_equal_approx(p2.car.catch_up_scale, 1.0), "off: no lift %.0f m behind" % gap)
		_expect(driver.pace > pace_level + 0.1, "off: the AI paces to the leader (pace %.2f)" % driver.pace)
	await _unload(main)


## A finished player's lap of honour (review M2): the car drives through a
## car still racing, with no bumper push and no bump, and stays on the road.
func _check_finished_car_ghost() -> void:
	Game.laps = 3
	var main := await _load("greybox_02", Game.Mode.RACE, 0, 2)
	print("  [finished car passes through]")
	var race: RaceManager = main.race
	var track: Track = main.track
	race.start_now()
	var p1: Racer = race.humans()[0]
	var p2: Racer = race.humans()[1]
	p1.car.player_slot = -1
	p2.car.player_slot = -1
	race._finish(p1)
	await _ticks(1)
	var ghost: Car = p1.car
	_expect(ghost.ghost, "the finished car is a ghost")
	_expect(ghost.ball.collision_layer & Car.CAR_LAYER == 0 and ghost.ball.collision_mask & Car.CAR_LAYER == 0,
		"it is off the car layer")
	_expect(ghost.ball.collision_mask & 5 == 5, "it still hits the ground and walls")
	# Park the ghost on the road and drive the racing car straight through it.
	(ghost.get_node("AiDriver") as AiDriver).set_physics_process(false)
	var at := track.index_at_distance(60.0)
	ghost.respawn(track.transform_at(at))
	p2.car.respawn(track.transform_at(track.index_at_distance(52.0)))
	var start := ghost.ball.global_position
	var bumps := [0]
	var count_bump := func(id: StringName, _s: float) -> void:
		if id == &"car_bump":
			bumps[0] += 1
	p2.car.fx.connect(count_bump)
	ghost.fx.connect(count_bump)
	var closest := INF
	for i in 60 * 3:
		ghost.throttle = 0.0  # brake at a standstill would reverse
		ghost.brake = 0.0
		ghost.steer_input = 0.0
		_steer_along(p2.car, track)
		await get_tree().physics_frame
		var flat := ghost.ball.global_position - p2.car.ball.global_position
		flat.y = 0.0
		closest = minf(closest, flat.length())
	_expect(closest < 0.5, "the racing car drives right through it (closest %.2f m)" % closest)
	_expect(bumps[0] == 0, "no bump either way")
	_expect(ghost.ball.global_position.distance_to(start) < 0.5, "the ghost was not shoved (moved %.2f m)" % ghost.ball.global_position.distance_to(start))
	_expect(ghost.grounded and ghost.ball.global_position.y > start.y - 0.5, "the ghost stays on the road")
	var past := track.progress_at(p2.car.ball.global_position, track.tracked_index(p2.car))
	_expect(past > 65.0, "the racing car is past it (%.0f m round)" % past)
	await _unload(main)


## Review M1: Restart (or Home) from the pause menu banks the stars collected
## so far, once; the race finishing afterwards doesn't count them again.
func _check_pause_banks_stars() -> void:
	Game.laps = 3
	Game.track_id = "greybox_01"
	Game.mode = Game.Mode.RACE
	Game.player_count = 1
	Game.ai_count = 0
	# Restart reloads the current scene, so the race must be that scene (a
	# child of root), not a child of this test.
	var tree := get_tree()
	var main: Node = load("res://game/race/main.tscn").instantiate()
	tree.root.add_child(main)
	tree.current_scene = main
	await _ticks(5)
	print("  [pause menu banks stars]")
	var bank_path := StarBank.path
	StarBank.path = "user://stars_race_smoke.cfg"
	StarBank.set_unsaved(0)
	var race: RaceManager = main.race
	race.start_now()
	var car: Car = main.car
	for i in 3:
		car.add_star()
	var menu: PauseMenu = main.pause_menu
	menu.open()
	var restart: BaseButton = null
	var home: BaseButton = null
	for b: Node in menu.find_children("*", "BigButton", true, false):
		var big := b as BigButton
		if big.icon_kind == &"retry":
			restart = big
		elif big.icon_kind == &"home":
			home = big
	_expect(restart != null and home != null, "the pause menu has Restart and Home")
	restart.pressed.emit()
	_expect(StarBank.total == 3, "Restart banks the 3 stars collected (bank %d)" % StarBank.total)
	home.pressed.emit()
	_expect(StarBank.total == 3, "a second press doesn't bank them again (bank %d)" % StarBank.total)
	race.race_finished.emit(race.standings())
	_expect(StarBank.total == 3, "the race finishing as it is left doesn't count them again (bank %d)" % StarBank.total)
	_expect(main.get_node_or_null("FinishScreen") == null, "and shows no finish screen")
	await tree.create_timer(1.0).timeout
	var fresh := tree.current_scene
	_expect(not is_instance_valid(main) and fresh != null and fresh.get("race") != null, "the race restarted")
	if fresh != null and fresh.get("race") != null:
		var again: RaceManager = fresh.race
		var new_car: Car = fresh.car
		_expect(new_car.stars == 0 and not fresh.stars_banked, "the new race starts with no stars, not yet banked")
		again.start_now()
		for i in 2:
			new_car.add_star()
		again.race_finished.emit(again.standings())
		_expect(StarBank.total == 5, "finishing the new race adds only its own 2 stars (bank %d)" % StarBank.total)
		_expect(fresh.get_node_or_null("FinishScreen") != null, "with its finish screen")
		fresh.queue_free()
	if is_instance_valid(main):
		main.queue_free()
	tree.current_scene = self
	tree.paused = false
	await _ticks(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StarBank.path))
	StarBank.path = bank_path
	StarBank.load_file()


## Review G5: a finished race adds each finisher's bonus once, with their
## stars; 1st place saves a gold trophy for the track and the finish screen
## celebrates it; a later 3rd adds its own bonus but keeps the gold.
func _check_finish_bonus_and_trophy() -> void:
	Game.laps = 3
	Game.track_id = "greybox_01"
	Game.mode = Game.Mode.RACE
	Game.player_count = 1
	Game.ai_count = 0
	print("  [finish bonus and trophy]")
	var bank_path := StarBank.path
	StarBank.path = "user://stars_race_smoke.cfg"
	StarBank.set_unsaved(0)
	var trophy_path := Trophies.path
	Trophies.path = "user://trophies_race_smoke.cfg"
	Trophies.reset()
	var tree := get_tree()
	var places: Array[int] = [1, 3]
	var banks: Array[int] = [2 + 3 + 1, 6 + 2 + 3 + 1]
	for run in places.size():
		var main: Node = load("res://game/race/main.tscn").instantiate()
		tree.root.add_child(main)
		tree.current_scene = main
		await _ticks(5)
		var race: RaceManager = main.race
		race.start_now()
		var car: Car = main.car
		for i in 2:
			car.add_star()
		var player: Racer = null
		for r in race.racers:
			if r.is_human():
				player = r
		player.finished = true
		player.position = places[run]
		var label := "finishing %d%s" % [places[run], "st" if places[run] == 1 else "rd"]
		race.race_finished.emit([player] as Array[Racer])
		_expect(StarBank.total == banks[run], "%s banks 2 stars and the 4-star bonus (bank %d)" % [label, StarBank.total])
		race.race_finished.emit([player] as Array[Racer])
		_expect(StarBank.total == banks[run], "%s: a second finish signal adds nothing (bank %d)" % [label, StarBank.total])
		_expect(Trophies.place("greybox_01") == 1, "%s: the track keeps a gold trophy (%d)" % [label, Trophies.place("greybox_01")])
		var screen := main.get_node_or_null("FinishScreen") as FinishScreen
		_expect(screen != null and screen.bonus_shown(0) == 4, "%s: the finish row shows the bonus" % label)
		if screen:
			var badges := screen.new_trophies()
			if run == 0:
				_expect(badges.size() == 1 and badges[0].place == 1, "%s: a gold trophy pops onto the row" % label)
			else:
				_expect(badges.is_empty(), "%s: no new trophy (gold already kept)" % label)
		main.queue_free()
		tree.current_scene = self
		await _ticks(2)
	Trophies.load_file()
	_expect(Trophies.place("greybox_01") == 1, "the gold trophy is saved")
	tree.paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StarBank.path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Trophies.path))
	StarBank.path = bank_path
	StarBank.load_file()
	Trophies.path = trophy_path
	Trophies.load_file()


# --- Helpers ---------------------------------------------------------------

func _load(track_id: String, mode: Game.Mode, ai := 0, players := 1) -> Node:
	Game.track_id = track_id
	Game.mode = mode
	Game.player_count = players
	if mode == Game.Mode.RACE:
		Game.ai_count = ai
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	await _ticks(5)
	return main


func _unload(main: Node) -> void:
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Autopilot along the road until `until` metres round the lap.
func _drive_to(car: Car, track: Track, until: float) -> void:
	for i in 60 * 30:
		_steer_along(car, track)
		await get_tree().physics_frame
		var progress := track.progress_at(car.ball.global_position, track.tracked_index(car))
		if absf(angle_difference(progress / track.length * TAU, until / track.length * TAU)) * track.length / TAU < 3.0:
			break


func _steer_along(car: Car, track: Track) -> void:
	var index := track.tracked_index(car)
	var target := track.samples[(index + 6) % track.sample_count()]
	var to_target := target - car.ball.global_position
	var diff := angle_difference(car.heading, atan2(-to_target.x, -to_target.z))
	car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
	car.throttle = 0.65 if absf(diff) > 0.35 else 1.0
	car.brake = 0.0


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _expect(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1
