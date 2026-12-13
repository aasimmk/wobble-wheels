extends Node
## Headless checks for the AI opponents (build plan item 5). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/ai_smoke.tscn
## Ten 2-lap races of six AI cars, rotating through every track. In each race:
## when the winner crosses the line no car is more than a third of a lap
## behind, every car finishes, and no car needs the track's stuck reset more
## than once. Exits 0 on success, 1 on failure.
## Pass `-- --track=beach` to run all ten races on one track (the content
## plan's per-track check: AI finishes ten races without getting stuck).
## Racers plan: every race is one racer kind. The circuit races take the
## circuit kinds in turn (car, flyer, jetpack, ...), the AI-driven player 1
## slot cycles through that kind's racers, and in each race every racer is of
## the race's kind and no two look the same (a repeated racer wears a
## different paint, and a repeated character a different skin tone or outfit
## too). Arena plan (A9): then one race of six trucks on every arena, with
## the same gap, finish and reset checks; and a truck kind left over on a
## circuit races cars.

const RACES := 10
## Kinds that race on circuits; trucks race only in arenas (arena plan).
const CIRCUIT_KINDS: Array[StringName] = [RacerKind.CAR, RacerKind.FLYER, RacerKind.JETPACK]
const CARS := 6
const LAPS := 2

var _failures := 0


func _ready() -> void:
	var worst_gap := 0.0
	var circuits := Game.TRACKS.filter(func(id: String) -> bool: return not Game.is_arena(id))
	var arenas := Game.TRACKS.filter(func(id: String) -> bool: return Game.is_arena(id))
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--track="):
			only = arg.trim_prefix("--track=")
	if only != "" and Game.is_arena(only):
		circuits = []
		arenas = [only]
	elif only != "":
		circuits = [only]
		arenas = []
	if not circuits.is_empty():
		for i in RACES:
			var kind := CIRCUIT_KINDS[i % CIRCUIT_KINDS.size()]
			var of_kind := Game.racers_of(kind)
			var gap := await _race(i, circuits[i % circuits.size()], kind, of_kind[floori(float(i) / CIRCUIT_KINDS.size()) % of_kind.size()])
			worst_gap = maxf(worst_gap, gap)
	var trucks := Game.racers_of(RacerKind.TRUCK)
	for k in arenas.size():
		var gap := await _race(RACES + k, arenas[k], RacerKind.TRUCK, trucks[k % trucks.size()])
		worst_gap = maxf(worst_gap, gap)
	print("  worst gap behind a winner: %.0f%% of a lap" % (worst_gap * 100.0))
	if not circuits.is_empty():
		_check_no_trucks_on_circuits(circuits[0])
	await _check_wall_recovery()
	await _check_passing()
	Game.mode = Game.Mode.FREE_DRIVE
	Game.car_ids[0] = ""
	Game.race_kind = &""
	Game.laps = 3
	Game.ai_count = 4
	print("ai_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


## Arena plan: a truck kind left over from an arena race, on a circuit,
## gives a field of cars, players included.
func _check_no_trucks_on_circuits(track_id: String) -> void:
	Game.track_id = track_id
	Game.race_kind = RacerKind.TRUCK
	Game.car_ids[0] = Game.racers_of(RacerKind.TRUCK)[0]
	var kinds := {}
	kinds[Game.player_car_def(0).get_kind()] = true
	for entry in Game.ai_field(CARS - 1):
		kinds[(entry.def as CarDef).get_kind()] = true
	_expect(kinds.keys() == [RacerKind.CAR], "a truck pick on %s races cars only (%s)" % [track_id, kinds.keys()])
	Game.race_kind = &""
	Game.car_ids[0] = ""


## Runs race `i` on `track_id` with a field of `kind`, player 1's slot on
## `pick`; returns the biggest gap behind the winner, in laps.
func _race(i: int, track_id: String, kind: StringName, pick: String) -> float:
	Game.track_id = track_id
	Game.mode = Game.Mode.RACE
	Game.player_count = 1
	Game.ai_count = CARS - 1
	Game.laps = LAPS
	Game.race_kind = kind
	Game.car_ids[0] = pick
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	var race: RaceManager = main.race
	var track: Track = main.track
	# Hand player 1 to the AI too, so all six cars are AI driven.
	var p1: Racer = race.racers.filter(func(r: Racer) -> bool: return r.is_human())[0]
	p1.player_slot = -1
	var p1_driver := AiDriver.new()
	p1_driver.name = "AiDriver"
	p1.car.add_child(p1_driver)
	var k := 0
	for racer in race.racers:
		var driver := racer.car.get_node("AiDriver") as AiDriver
		driver.setup(track, i * 97 + k * 13)
		k += 1
	var resets := {}
	track.car_reset.connect(func(c: Car) -> void: resets[c] = resets.get(c, 0) + 1)
	race.start_now()
	var one_kind := race.racers.all(func(r: Racer) -> bool: return r.car.kind == kind)
	_expect(race.racers.size() == CARS and one_kind, "race %d: all %d racers are %s racers" % [i + 1, race.racers.size(), kind])
	var looks := {}
	var ids := {}
	for racer in race.racers:
		var c := racer.car
		ids[c.racer_id] = true
		var look := "%s %s" % [c.racer_id, c.paint.to_html(false)]
		if not RacerKind.has_wheels(c.kind):
			look += " %s %d" % [c.skin.to_html(false), c.outfit]
		_expect(not looks.has(look), "race %d: no two racers look the same (%s twice)" % [i + 1, look])
		looks[look] = true
	if not RacerKind.has_wheels(kind):
		# Characters that repeat differ in skin tone or outfit, not only paint.
		var suits := {}
		for racer in race.racers:
			var suit := "%s %s %d" % [racer.car.racer_id, racer.car.skin.to_html(false), racer.car.outfit]
			_expect(not suits.has(suit), "race %d: a repeated %s wears a different skin tone or outfit" % [i + 1, racer.car.racer_id])
			suits[suit] = true
	print("  race %d: %s field of %d racers, %d different" % [i + 1, kind, race.racers.size(), ids.size()])

	var gap := 0.0
	var winner_seen := false
	var frames := 0
	while frames < 60 * 60 * 4:
		await get_tree().physics_frame
		frames += 1
		if not winner_seen and race.racers.any(func(r: Racer) -> bool: return r.finished):
			winner_seen = true
			var lead := float(Game.race_laps(track.theme)) * track.length
			for racer in race.racers:
				if not racer.finished:
					gap = maxf(gap, (lead - race.race_distance(racer)) / track.length)
		if race.racers.all(func(r: Racer) -> bool: return r.finished):
			break
	var all_done := race.racers.all(func(r: Racer) -> bool: return r.finished)
	var most_resets := 0
	for c in resets:
		most_resets = maxi(most_resets, resets[c])
	var times := race.standings().map(func(r: Racer) -> String: return "%.0f" % r.finish_time if r.finished else "-")
	print("  race %d on %s: gap %.0f%% of a lap, resets %d, times %s" % [i + 1, Game.track_id, gap * 100.0, most_resets, ", ".join(times)])
	_expect(gap <= 1.0 / 3.0, "race %d: no car more than a third of a lap behind the winner" % (i + 1))
	_expect(all_done, "race %d: every AI car finishes" % (i + 1))
	_expect(most_resets <= 1, "race %d: no AI car needs rescuing more than once" % (i + 1))
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return gap


## An AI car parked nose-first against the outer wall gets going again.
func _check_wall_recovery() -> void:
	Game.track_id = Game.TRACKS[0]
	Game.race_kind = RacerKind.CAR
	Game.car_ids[0] = ""
	Game.mode = Game.Mode.RACE
	Game.ai_count = 1
	Game.laps = 3
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	var race: RaceManager = main.race
	var track: Track = main.track
	race.start_now()
	var ai: Racer = race.racers.filter(func(r: Racer) -> bool: return not r.is_human())[0]
	var index := 30
	var t := track.transform_at(index, track.road_width / 2.0 + track.verge_width - Car.BALL_RADIUS - 0.1)
	t.basis = t.basis.rotated(t.basis.y, -PI / 2.0)
	ai.car.respawn(t)
	ai.last_pos = ai.car.ball.global_position
	var start := track.distances[index]
	for f in 60 * 8:
		await get_tree().physics_frame
	var moved := fposmod(track.progress_at(ai.car.ball.global_position, track.tracked_index(ai.car)) - start, track.length)
	print("  wall recovery: %.0f m on in 8 s" % moved)
	_expect(moved > 40.0 and moved < track.length / 2.0, "an AI car facing a wall backs out and drives on")
	main.queue_free()
	await get_tree().process_frame


## Review G1: an AI car that catches a slow car in its lane moves over and
## passes it instead of shoving it from behind. Free drive (no rubber-band),
## the player's car parked out of the way, two AI cars on the same line: the
## slow one at 40% pace 12 m ahead, the fast one at 95%. Within 15 s the fast
## car is ahead, and its bumper touches the slow car for under half a second.
func _check_passing() -> void:
	Game.track_id = Game.TRACKS[0]
	Game.race_kind = &""
	Game.mode = Game.Mode.FREE_DRIVE
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	var track: Track = main.track
	var parked: Car = main.car
	parked.respawn(track.transform_at(track.index_at_distance(track.length * 0.5)))
	parked.frozen = true
	var cars: Array[Car] = []
	var drivers: Array[AiDriver] = []
	for k in 2:
		var c: Car = load("res://game/cars/car.tscn").instantiate()
		c.name = "PassCar%d" % k
		main.add_child(c)
		var driver := AiDriver.new()
		driver.name = "AiDriver"
		c.add_child(driver)
		driver.setup(track, 7 + k)
		driver.lane = 0.0
		track.attach_car(c)
		cars.append(c)
		drivers.append(driver)
	drivers[0].pace = 0.4
	drivers[1].pace = 0.95
	var start := 20.0
	var slow_at := track.index_at_distance(start + 12.0)
	var fast_at := track.index_at_distance(start)
	cars[0].respawn(track.transform_at(slow_at, track.racing_line[slow_at]))
	cars[1].respawn(track.transform_at(fast_at, track.racing_line[fast_at]))
	var touching := 0
	var passed := false
	for f in 60 * 15:
		await get_tree().physics_frame
		if Car.bumper_gap(cars[0], cars[1]) < 0.05:
			touching += 1
		var lead := fposmod(track.progress_at(cars[1].ball.global_position, track.tracked_index(cars[1]))
			- track.progress_at(cars[0].ball.global_position, track.tracked_index(cars[0])) + track.length * 0.5,
			track.length) - track.length * 0.5
		if lead > 6.0:
			passed = true
			break
	print("  passing: passed %s, bumpers touching %.2f s" % [passed, touching / 60.0])
	_expect(passed, "an AI car passes a slow car ahead of it in its lane")
	_expect(touching < 30, "and does not push it for half a second or more (%.2f s)" % (touching / 60.0))
	main.queue_free()
	await get_tree().process_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		print("  FAIL  " + what)
		_failures += 1
