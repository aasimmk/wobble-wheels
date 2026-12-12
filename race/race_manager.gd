class_name RaceManager
extends Node
## Runs one race: grid, 3-2-1-GO countdown, racing, finish.
##
## Laps come from the track's checkpoint gates (Track.checkpoints). A gate
## only counts when it is the next one in order and the car passes through
## it in the racing direction, so driving backwards over the start line, or
## skipping part of the lap, never earns a lap. Shortcuts built into the track
## are fine: no gate sits on the stretch they skip.
##
## Position is ranked by gates passed, then by the distance still to drive to
## the next gate. Finished cars keep their finishing order.

enum State { GRID, COUNTDOWN, RACING, FINISHED }

signal state_changed(state: State)
## 3, 2, 1 during the countdown, then 0 for GO.
signal countdown_tick(number: int)
## A racer crossed the start line and began `lap` (1..laps).
signal lap_started(racer: Racer, lap: int)
## A racer began the last lap of a race of two or more laps.
signal final_lap(racer: Racer)
signal racer_finished(racer: Racer)
## Every human has finished (or, with no humans, every car): the results.
signal race_finished(order: Array[Racer])
signal wrong_way_changed(racer: Racer)

## Seconds on the grid before the countdown starts.
const GRID_SECONDS := 1.0
## Seconds per countdown number.
const STEP_SECONDS := 1.0
## Delay between the last human finishing and the results.
const RESULTS_DELAY := 2.5
## Driving against the road for this long shows the wrong-way arrow.
const WRONG_WAY_SECONDS := 1.0
## Rubber-banding: an AI car's pace (fraction of its top speed) is AI_PACE
## when level with the leading human, rising to AI_PACE_BEHIND when it is
## BAND_METRES or more behind and falling to AI_PACE_AHEAD when as far ahead.
## With no humans in the race it bands to the race leader instead.
const AI_PACE := 0.9
const AI_PACE_BEHIND := 1.08
const AI_PACE_AHEAD := 0.72
const BAND_METRES := 90.0
## Split-screen catch-up (review G2): a player more than CATCH_UP_GAP metres
## behind the other player gets a top-speed lift (Car.catch_up_scale) that
## fades in over the next CATCH_UP_FADE metres up to CATCH_UP_LIFT, and the
## AI paces from the trailing player rather than the leader. Grown-ups
## setting "game/catch_up"; a race with one player is never touched.
const CATCH_UP_GAP := 60.0
const CATCH_UP_FADE := 60.0
const CATCH_UP_LIFT := 0.05

var track: Track
var laps := 3
## Scales the rubber-band limits: 0.85 slow, 1.0 normal, 1.1 fast (Game.ai_speed).
var ai_speed := 1.0
## Help the player who is behind in split-screen (Settings "game/catch_up").
var catch_up := true
var racers: Array[Racer] = []
var state := State.GRID
## Seconds since GO.
var race_time := 0.0

var _clock := 0.0
var _count := 3
var _finished := 0
var _results_at := -1.0


func setup(p_track: Track, p_racers: Array[Racer], p_laps: int) -> void:
	track = p_track
	racers = p_racers
	laps = maxi(p_laps, 1)
	for racer in racers:
		racer.car.frozen = true
		racer.last_pos = racer.car.ball.global_position
	track.car_reset.connect(_on_car_reset)


## Skip the grid and countdown (tests, and free driving into a race).
func start_now() -> void:
	_go()


func is_racing() -> bool:
	return state == State.RACING


func humans() -> Array[Racer]:
	return racers.filter(func(r: Racer) -> bool: return r.is_human())


func racer_for(car: Car) -> Racer:
	for racer in racers:
		if racer.car == car:
			return racer
	return null


## Every racer, best first.
func standings() -> Array[Racer]:
	var order := racers.duplicate()
	order.sort_custom(_ahead)
	return order


func _physics_process(delta: float) -> void:
	match state:
		State.GRID:
			_clock += delta
			if _clock >= GRID_SECONDS:
				_set_state(State.COUNTDOWN)
				_clock = 0.0
				_count = 3
				countdown_tick.emit(_count)
		State.COUNTDOWN:
			_clock += delta
			if _clock >= STEP_SECONDS:
				_clock -= STEP_SECONDS
				_count -= 1
				if _count > 0:
					countdown_tick.emit(_count)
				else:
					_go()
		State.RACING, State.FINISHED:
			if state == State.RACING:
				race_time += delta
			_track_racers(delta)
			if _results_at >= 0.0 and race_time >= _results_at and state == State.RACING:
				_set_state(State.FINISHED)
				race_finished.emit(standings())


func _go() -> void:
	for racer in racers:
		racer.car.frozen = false
		racer.last_pos = racer.car.ball.global_position
	_set_state(State.RACING)
	countdown_tick.emit(0)


func _track_racers(delta: float) -> void:
	for racer in racers:
		var pos := racer.car.ball.global_position
		if not racer.finished and track.crossed_gate(racer.next_gate, racer.last_pos, pos):
			_pass_gate(racer)
		racer.last_pos = pos
		racer.to_go = track.distance_to_gate(racer.next_gate, pos, track.tracked_index(racer.car))
		_update_wrong_way(racer, delta)
	var order := standings()
	for i in order.size():
		order[i].position = i + 1
	_band_ai()


## Metres driven since the start line (negative on the grid).
func race_distance(racer: Racer) -> float:
	if racer.finished:
		return (laps + 1) * track.length
	var pos := racer.car.ball.global_position
	var progress := track.progress_at(pos, track.tracked_index(racer.car))
	# Just short of the line the nearest sample can already be past it; a car
	# still heading for the start line has not wrapped round yet.
	if racer.next_gate == 0 and progress < track.length * 0.5 and racer.lap > 0:
		progress += track.length
	return (racer.lap - 1) * track.length + progress


## Share of the whole race `racer` has driven: 0 on the grid and at the
## start line, 1 once finished (the HUD's progress strip).
func progress(racer: Racer) -> float:
	if racer.finished:
		return 1.0
	if racer.lap == 0 or track == null or track.length <= 0.0:
		return 0.0
	return clampf(race_distance(racer) / (laps * track.length), 0.0, 1.0)


func _band_ai() -> void:
	var pool := humans().filter(func(r: Racer) -> bool: return not r.finished)
	if pool.is_empty() and humans().is_empty():
		pool = racers
	var helping := catch_up and pool.size() > 1 and not humans().is_empty()
	var leader := -INF
	var trailing := INF
	for racer: Racer in pool:
		var d := race_distance(racer)
		leader = maxf(leader, d)
		trailing = minf(trailing, d)
	_lift_trailing(pool, leader, helping)
	var reference := trailing if helping else leader
	for racer in racers:
		var driver := racer.car.get_node_or_null("AiDriver") as AiDriver
		if driver == null:
			continue
		var pace := AI_PACE
		if reference > -INF and not racer.finished:
			var gap := race_distance(racer) - reference
			var t := clampf(absf(gap) / BAND_METRES, 0.0, 1.0)
			pace = lerpf(AI_PACE, AI_PACE_AHEAD if gap > 0.0 else AI_PACE_BEHIND, t)
		driver.pace = pace * ai_speed


## The catch-up lift for each player: none unless `helping`, and none once
## finished.
func _lift_trailing(pool: Array[Racer], leader: float, helping: bool) -> void:
	for racer in humans():
		var lift := 0.0
		if helping and pool.has(racer):
			var behind := leader - race_distance(racer)
			lift = CATCH_UP_LIFT * clampf((behind - CATCH_UP_GAP) / CATCH_UP_FADE, 0.0, 1.0)
		racer.car.catch_up_scale = 1.0 + lift


func _pass_gate(racer: Racer) -> void:
	racer.gates_passed += 1
	if racer.next_gate == 0:
		racer.lap += 1
		if racer.lap > laps:
			_finish(racer)
			return
		lap_started.emit(racer, racer.lap)
		if racer.lap == laps and laps > 1:
			final_lap.emit(racer)
	racer.next_gate = (racer.next_gate + 1) % track.gate_count()


func _finish(racer: Racer) -> void:
	racer.finished = true
	racer.finish_time = race_time
	_finished += 1
	racer.position = _finished
	racer.wrong_way = false
	racer_finished.emit(racer)
	var waiting := racers.filter(func(r: Racer) -> bool: return not r.finished and (r.is_human() or humans().is_empty()))
	if waiting.is_empty() and _results_at < 0.0:
		_results_at = race_time + RESULTS_DELAY


func _update_wrong_way(racer: Racer, delta: float) -> void:
	var car := racer.car
	var velocity := car.ball.linear_velocity
	velocity.y = 0.0
	var backwards := not racer.finished and velocity.length() > 3.0 \
		and car.road_direction != Vector3.ZERO \
		and velocity.normalized().dot(car.road_direction) < -0.3
	racer.wrong_time = racer.wrong_time + delta if backwards else 0.0
	var now := racer.wrong_time >= WRONG_WAY_SECONDS
	if now != racer.wrong_way:
		racer.wrong_way = now
		wrong_way_changed.emit(racer)


func _on_car_reset(car: Car) -> void:
	var racer := racer_for(car)
	if racer:
		racer.last_pos = car.ball.global_position
		racer.wrong_time = 0.0


func _ahead(a: Racer, b: Racer) -> bool:
	if a.finished or b.finished:
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		return a.finished
	if a.gates_passed != b.gates_passed:
		return a.gates_passed > b.gates_passed
	return a.to_go < b.to_go


func _set_state(value: State) -> void:
	state = value
	state_changed.emit(state)
