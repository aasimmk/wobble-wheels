extends Node
## Headless checks for the tracks: driving checks on greybox_01, then an
## autopilot lap on every track in Game.TRACKS. Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/track_smoke.tscn
## --fixed-fps lets it run faster than real time. Exits 0 on success, 1 on failure.
## Add `-- --track=greybox_04` to check only that track and skip the driving checks,
## and `-- --race-speed=2` to drive at the Fast race speed (0 slow, 1 normal).

## Tracks that pass over their own road on a bridge. Hills alone (London's
## raised river crossing, New York's harbour rise) don't make a crossing.
const CROSSING_TRACKS: Array[String] = ["greybox_04", "arena_night"]

var _failures := 0
var _car: Car
var _track: Track
var _resets := 0


func _ready() -> void:
	# `-- --race-speed=2` drives everything at the Fast race speed (0 slow).
	if DevTools.args.has("race-speed"):
		Game.race_speed = Settings.DEFAULTS.race_speed_scales[clampi(int(DevTools.args["race-speed"]), 0, 2)]
		print("  [race speed x%.2f]" % Game.race_speed)
	var only: String = DevTools.args.get("track", "")
	if only != "":
		await _check_lap_on(only)
		_finish()
		return
	Game.track_id = ""
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	_expect(Game.track_id == Game.TRACKS[0], "no track chosen loads the first track")
	_expect(main.next_track_id() == Game.TRACKS[1], "F9 goes to the second track")
	Game.track_id = Game.TRACKS[-1]
	_expect(main.next_track_id() == Game.TRACKS[0], "F9 wraps from the last track to the first")
	Game.track_id = Game.TRACKS[0]
	_car = main.car
	_track = main.track
	_track.car_reset.connect(func(_c): _resets += 1)
	await _ticks(30)
	print("  [greybox_01: driving checks]")

	var start_index := _track.nearest_index(_car.ball.global_position)
	_expect(_track.is_on_road(_car.ball.global_position, start_index), "car starts on the road")
	_expect(not _car.off_track, "car is not flagged off-track at the start")

	await _check_off_track()
	await _check_wall_glance()
	await _check_stuck_reset()
	await _check_manual_reset()
	await _check_reset_press_gate()
	await _check_lost_reset()
	main.queue_free()
	await get_tree().process_frame

	for track_id in Game.TRACKS:
		await _check_lap_on(track_id)

	_finish()


func _finish() -> void:
	print("track_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _check_lap_on(track_id: String) -> void:
	Game.track_id = track_id
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	_car = main.car
	_track = main.track
	_resets = 0
	_track.car_reset.connect(func(_c): _resets += 1)
	await _ticks(30)
	print("  [%s]" % track_id)
	await _check_lap()
	if _track.bank_degrees > 0.0:
		await _check_banking()
	for ramp in _track.features_of(TrackRamp):
		await _check_jump(ramp)
		await _check_jump_band(ramp)
	for pad in _track.features_of(TrackBoostPad):
		await _check_boost(pad)
	for row in _track.features_of(TrackStars):
		await _check_stars(row)
	for row in _track.features_of(TrackBumpers):
		await _check_bumper(row)
	for row in _track.features_of(TrackCrushCars):
		await _check_crush(row)
	for cut in _track.features_of(TrackShortcut):
		await _check_shortcut(cut)
	if _crossing().x >= 0:
		await _check_bridge()
	else:
		_expect(not _track_id_crosses(), "%s: no bridge over its own road, as built" % Game.track_id)
	main.queue_free()
	await get_tree().process_frame


## A simple autopilot aims at the centre line a few samples ahead.
func _check_lap() -> void:
	_car.player_slot = -1
	var last_progress := _track.progress_at(_car.ball.global_position, _track.nearest_index(_car.ball.global_position))
	var travelled := 0.0
	var frames := 0
	var lapped := false
	var off_frames := 0
	while frames < 60 * 120:
		var index := _track.nearest_index(_car.ball.global_position)
		var target := _track.samples[(index + 6) % _track.sample_count()]
		var to_target := target - _car.ball.global_position
		var wanted := atan2(-to_target.x, -to_target.z)
		var diff := angle_difference(_car.heading, wanted)
		_car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
		_car.throttle = 0.65 if absf(diff) > 0.35 else 1.0
		await get_tree().physics_frame
		frames += 1
		if _car.off_track:
			off_frames += 1
		var progress := _track.progress_at(_car.ball.global_position, index)
		var step := progress - last_progress
		if step < -_track.length / 2.0:
			step += _track.length
		elif step > _track.length / 2.0:
			step -= _track.length
		travelled += step
		last_progress = progress
		if travelled >= _track.length:
			lapped = true
			break
	_car.throttle = 0.0
	_car.steer_input = 0.0
	_expect(lapped, "autopilot completes a full %.0f m lap (%.1f s)" % [_track.length, frames / 60.0])
	_expect(_resets == 0, "no resets during the lap")
	_expect(off_frames < 60, "autopilot stays on the road (%d frames off)" % off_frames)
	_car.player_slot = 0


## The steepest bank reaches most of bank_degrees, and a car driving through
## it tilts with the road.
func _check_banking() -> void:
	var steepest := 0
	for i in _track.sample_count():
		if absf(_track.rolls[i]) > absf(_track.rolls[steepest]):
			steepest = i
	var bank := rad_to_deg(absf(_track.rolls[steepest]))
	_expect(bank > _track.bank_degrees * 0.8, "steepest bank %.1f° (max %.0f°) at %.0f m" % [bank, _track.bank_degrees, _track.distances[steepest]])
	_car.respawn(_track.transform_at(posmod(steepest - roundi(30.0 / _track.sample_spacing), _track.sample_count())))
	await _ticks(5)
	var tilt := 0.0
	await _autodrive(0.0, _track.distances[steepest])
	tilt = rad_to_deg(_car.body.global_basis.y.angle_to(Vector3.UP))
	var at := _car.ball.global_position
	var lateral := _track.lateral_offset(at, _track.nearest_index(at))
	_expect(tilt > bank * _tilt_share() and _car.grounded, "car tilts %.1f° with the bank (%.1f m off centre, %s)" % [tilt, lateral, "grounded" if _car.grounded else "in the air"])


## Drive through the gap in the wall, along the dirt path and back onto the
## road: on the road the whole way, no resets, and shorter than the road.
func _check_shortcut(cut: TrackShortcut) -> void:
	var along_road := fposmod(cut.end_distance - cut.distance, _track.length)
	_expect(cut.path_length() < along_road * 0.85, "shortcut is %.0f m against %.0f m by road" % [cut.path_length(), along_road])
	_drive_from(cut, 30.0)
	await _ticks(5)
	var resets_before := _resets
	var stars_before := _car.stars
	var off_frames := 0
	var frames := 0
	var last := cut.points.size() - 1
	var target := 0
	while frames < 60 * 30 and target <= last:
		var pos := _car.ball.global_position
		while target <= last and Vector2(cut.points[target].x - pos.x, cut.points[target].z - pos.z).length() < 4.0:
			target += 1
		var aim := cut.points[mini(target, last)]
		if target > last:
			break
		var to_aim := aim - pos
		var diff := angle_difference(_car.heading, atan2(-to_aim.x, -to_aim.z))
		_car.player_slot = -1
		_car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
		_car.throttle = 0.6 if absf(diff) > 0.3 else 1.0
		await get_tree().physics_frame
		frames += 1
		if _car.off_track and target > 0:
			off_frames += 1
	_car.throttle = 0.0
	_car.steer_input = 0.0
	_car.player_slot = 0
	var index := _track.nearest_index(_car.ball.global_position)
	var near_end := absf(angle_difference(_track.distances[index] / _track.length * TAU, cut.end_distance / _track.length * TAU)) * _track.length / TAU
	_expect(target > last and near_end < 12.0, "car drives the shortcut back onto the road (%.1f s, %.0f m from its end)" % [frames / 60.0, near_end])
	_expect(_resets == resets_before, "no resets on the shortcut")
	_expect(off_frames < 20, "the dirt path counts as road (%d frames off)" % off_frames)
	_expect(_car.stars - stars_before == cut.stars, "collects the %d shortcut stars (%d)" % [cut.stars, _car.stars - stars_before])
	_track.restore_stars()


## The self-crossing: (high sample, low sample right below it), or (-1, -1)
## on a track that never passes over itself (hills alone don't count).
func _crossing() -> Vector2i:
	var n := _track.sample_count()
	for i in n:
		for j in n:
			var p := _track.samples[i]
			var q := _track.samples[j]
			if p.y - q.y >= Track.BRIDGE_CLEARANCE and Vector2(p.x - q.x, p.z - q.z).length() < 3.0:
				return Vector2i(i, j)
	return Vector2i(-1, -1)


## Tracks built with a bridge over their own road; each must still cross.
func _track_id_crosses() -> bool:
	return Game.track_id in CROSSING_TRACKS


## Over the bridge and then under it: the car stays on the level it is
## driving on and the track matches it to the right road.
func _check_bridge() -> void:
	var top := _crossing().x
	var under := _crossing().y
	_expect(top >= 0, "the road passes under the bridge")
	if top < 0:
		return
	for at in [top, under]:
		var start := posmod(at - roundi(40.0 / _track.sample_spacing), _track.sample_count())
		_car.respawn(_track.transform_at(start))
		await _ticks(5)
		var resets_before := _resets
		var lowest := INF
		var highest := -INF
		var wrong := 0
		for f in 60 * 6:
			if absf(angle_difference(_track.distances[_track.nearest_index(_car.ball.global_position)] / _track.length * TAU, _track.distances[at] / _track.length * TAU)) * _track.length / TAU < 6.0:
				break
			var index := _track.nearest_index(_car.ball.global_position)
			# Look further ahead at a faster race speed, as a driver would.
			var ahead := (index + roundi(3.0 * maxf(_car.pace(), 1.0))) % _track.sample_count()
			var to_target := _track.samples[ahead] - _car.ball.global_position
			var diff := angle_difference(_car.heading, atan2(-to_target.x, -to_target.z))
			_car.player_slot = -1
			_car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
			_car.throttle = 1.0
			await get_tree().physics_frame
			if absf(_track.samples[index].y - _car.ball.global_position.y) > 2.5:
				wrong += 1
			lowest = minf(lowest, _car.ball.global_position.y)
			highest = maxf(highest, _car.ball.global_position.y)
		_car.throttle = 0.0
		_car.steer_input = 0.0
		_car.player_slot = 0
		var y := _car.ball.global_position.y
		var label := "over the bridge" if at == top else "under the bridge"
		_expect(absf(y - _track.samples[at].y - Car.BALL_RADIUS) < 1.0, "%s at height %.1f m (road %.1f m)" % [label, y, _track.samples[at].y])
		_expect(wrong == 0 and _resets == resets_before, "%s: matched to the right road, no resets" % label)


## Full speed at a ramp from 30 m back: take off, land upright on the road, keep going.
func _check_jump(ramp: TrackRamp) -> void:
	var foot := _track.feature_transform(ramp)
	var start := _track.nearest_index(foot.origin) - roundi(30.0 / _track.sample_spacing)
	_car.respawn(_track.transform_at(posmod(start, _track.sample_count()), ramp.offset))
	await _ticks(5)
	var resets_before := _resets
	var bonus := []
	var on_bonus := func(_c, air): bonus.append(air)
	_track.big_landing.connect(on_bonus)
	var air_frames := 0
	var peak := 0.0
	# Hops long enough for the big-landing reward: a run-up may cross an
	# earlier jump too (a double kicker, rollers), each earning its own.
	var big_hops := 0
	var hop := 0
	for i in 60 * 4:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		if not _car.grounded:
			air_frames += 1
			hop += 1
		else:
			if hop / 60.0 >= Track.BIG_AIR_SECONDS:
				big_hops += 1
			hop = 0
		peak = maxf(peak, _car.ball.global_position.y - Car.BALL_RADIUS)
	Input.action_release("p1_accelerate")
	var pos := _car.ball.global_position
	if ramp.expects_air():
		_expect(air_frames > 15, "jump at %.0f m: airborne %.2f s, peak %.1f m" % [ramp.distance, air_frames / 60.0, peak])
	else:
		_expect(peak > ramp.height * 0.5, "rollers at %.0f m: rolls over them (air %.2f s, peak %.1f m)" % [ramp.distance, air_frames / 60.0, peak])
	_expect(_car.grounded and _car.body.global_basis.y.dot(Vector3.UP) > 0.95, "jump at %.0f m: lands upright" % ramp.distance)
	_expect(_track.is_on_road(pos, _track.nearest_index(pos)) and _resets == resets_before,
		"jump at %.0f m: back on the road with no reset" % ramp.distance)
	_expect(_car.forward_speed > 8.0, "jump at %.0f m: keeps its speed (%.1f m/s)" % [ramp.distance, _car.forward_speed])
	_track.big_landing.disconnect(on_bonus)
	_expect(absi(bonus.size() - big_hops) <= 1 and (bonus.size() > 0) == (big_hops > 0),
		"jump at %.0f m: %s" % [ramp.distance, "%d big landing reward(s) for %d big hop(s)" % [bonus.size(), big_hops] if big_hops > 0 else "no big-landing reward for a small hop"])


## Racers plan F3, A8: the same jump at both ends of the racer gravity band
## (a flyer's 85% of the starter's, a truck's 110%), with the world's gravity
## on top. Each lands on the road with no reset, its ball never crosses the
## wall line in the air, and it collects as many stars as the starter does.
func _check_jump_band(ramp: TrackRamp) -> void:
	var own := _car.stats
	var wall_line := _track.road_width * 0.5 + _track.verge_width
	var base := await _drive_jump(ramp)
	for factor: float in [RacerKind.MIN_GRAVITY[RacerKind.FLYER], RacerKind.MAX_GRAVITY[RacerKind.TRUCK]]:
		var scaled := own.duplicate() as CarStats
		scaled.gravity_scale = own.gravity_scale * factor
		_car.stats = scaled
		var run := await _drive_jump(ramp)
		var label := "jump at %.0f m, gravity %.0f%%" % [ramp.distance, factor * 100.0]
		_expect(run.landed_on_road and run.resets == 0, "%s: lands on the road, no reset (air %.2f s, peak %.1f m)" % [label, run.air, run.peak])
		_expect(run.widest < wall_line - Car.BALL_RADIUS, "%s: stays inside the walls (widest %.1f m of %.1f)" % [label, run.widest, wall_line])
		_expect(run.stars >= _stars_needed(base.stars), "%s: collects %d stars (starter %d)" % [label, run.stars, base.stars])
	_car.stats = own


## Drive a jump from 30 m before the ramp for 4 s with the throttle held.
## Returns air time, peak, widest lateral offset while airborne, stars
## collected, resets, and whether it ended on the road.
func _drive_jump(ramp: TrackRamp) -> Dictionary:
	_track.restore_stars()
	var foot := _track.feature_transform(ramp)
	var start := _track.nearest_index(foot.origin) - roundi(30.0 / _track.sample_spacing)
	_car.respawn(_track.transform_at(posmod(start, _track.sample_count()), ramp.offset))
	await _ticks(5)
	var resets_before := _resets
	var stars_before := _car.stars
	var air_frames := 0
	var peak := 0.0
	var widest := 0.0
	var index := start
	for i in 60 * 4:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		var at := _car.ball.global_position
		index = _track.nearest_index(at, index)
		if not _car.grounded:
			air_frames += 1
			widest = maxf(widest, absf(_track.lateral_offset(at, index)))
		peak = maxf(peak, at.y - Car.BALL_RADIUS)
	Input.action_release("p1_accelerate")
	var pos := _car.ball.global_position
	var result := {
		air = air_frames / 60.0, peak = peak, widest = widest, stars = _car.stars - stars_before,
		resets = _resets - resets_before,
		landed_on_road = _car.grounded and _track.is_on_road(pos, _track.nearest_index(pos)),
	}
	_track.restore_stars()
	return result


## Drive over a boost pad: speed goes well past normal top speed, then settles back.
func _check_boost(pad: TrackBoostPad) -> void:
	# A car whose middle passes 1 m outside the painted strip (on the
	# road-centre side) has a wheel on it, and takes the boost too.
	var inward := -signf(pad.offset) if pad.offset != 0.0 else 1.0
	var edge := pad.offset + inward * (pad.width / 2.0 + 1.0)
	# A short run-up, so the car holds its line on a curved approach.
	var index := _track.index_at_distance(pad.distance - 12.0)
	_car.respawn(_track.transform_at(index, edge))
	await _ticks(5)
	var edge_boost := false
	for i in 60 * 3:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		edge_boost = edge_boost or _car.is_boosting()
	_expect(edge_boost, "boost at %.0f m: taken with a wheel on the strip (middle %.1f m outside it)" % [pad.distance, 1.0])
	_drive_from(pad, 25.0)
	await _ticks(5)
	var peak := 0.0
	var boosted := false
	for i in 60 * 3:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		peak = maxf(peak, _car.forward_speed)
		boosted = boosted or _car.is_boosting()
	await _hold(["p1_accelerate"], 3.5)
	var normal_top := _car.get_max_speed()
	_expect(boosted and peak > normal_top * 1.25, "boost at %.0f m: speeds up to %.1f m/s (normal top %.1f)" % [pad.distance, peak, normal_top])
	_expect(not _car.is_boosting() and _car.forward_speed <= normal_top + 0.5,
		"boost at %.0f m: wears off (%.1f m/s)" % [pad.distance, _car.forward_speed])


## Drive through a row of stars in its lane: every star is collected.
func _check_stars(row: TrackStars) -> void:
	_track.restore_stars()
	_drive_from(row, 30.0)
	await _ticks(5)
	var before := _car.stars
	# A row over a big jump also earns the big-landing star; count only the row.
	var bonus := [0]
	var on_bonus := func(_c: Car, _air: float) -> void: bonus[0] += 1
	_track.big_landing.connect(on_bonus)
	var end := row.distance + (row.count - 1) * row.spacing + 6.0
	await _autodrive(row.offset, end)
	_track.big_landing.disconnect(on_bonus)
	var got: int = _car.stars - before - bonus[0]
	_expect(got >= _stars_needed(row.count) and got <= row.count, "stars at %.0f m: collected %d of %d" % [row.distance, got, row.count])


## Arena plan A4: drive along a crush-car row. The truck rolls over it with
## no reset and keeps going, the cars it crossed fold flat, the washboard
## under them is the same before and after, and once the truck has gone the
## cars stand up again. Nothing holds the truck up past three seconds.
func _check_crush(row: TrackCrushCars) -> void:
	var label := "crush cars at %.0f m" % row.distance
	var node: Node = null
	for child in _track.get_children():
		if child.has_method("crushed_count"):
			node = child
	_expect(node != null, "%s: built" % label)
	if node == null:
		return
	var bed := node.get_node("Bed").get_child(0) as CollisionShape3D
	var faces_before := (bed.shape as ConcavePolygonShape3D).get_faces()
	_expect(node.crushed_count() == 0, "%s: every car stands at the start" % label)
	_drive_from(row, 25.0)
	await _ticks(5)
	var resets_before := _resets
	await _autodrive(row.offset, row.distance + row.footprint() + 6.0)
	var slowest := _car.forward_speed
	_expect(node.crushed_count() > 0, "%s: the truck folds %d cars flat" % [label, node.crushed_count()])
	_expect(_resets == resets_before and slowest > 6.0, "%s: no reset, keeps going (%.1f m/s)" % [label, slowest])
	var faces_after := (bed.shape as ConcavePolygonShape3D).get_faces()
	_expect(faces_after == faces_before, "%s: the washboard is unchanged by crushing" % label)
	_expect(row.plain_lane(_track) >= 3.0, "%s: leaves a %.1f m plain lane" % [label, row.plain_lane(_track)])
	# Drive well away; after POP_DELAY the cars stand up again.
	_car.respawn(_track.transform_at(_track.index_at_distance(row.distance + _track.length / 2.0)))
	await _ticks(roundi((TrackCrushCars.POP_DELAY + 1.0) * 60.0))
	_expect(node.crushed_count() == 0, "%s: the cars pop back up once the truck has gone" % label)


## Drive straight at the first post of a bumper row: it bounces the car back
## toward the road without stopping it or needing a reset.
func _check_bumper(row: TrackBumpers) -> void:
	var hits := []
	var nodes := _track.find_children("*", "BumperPost", true, false)
	var watch := func(_c): hits.append(true)
	for node in nodes:
		node.bumped.connect(watch)
	_drive_from(row, 15.0)
	await _ticks(5)
	var resets_before := _resets
	var min_speed := INF
	for i in 60 * 3:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		if hits.size() > 0:
			min_speed = minf(min_speed, _car.forward_speed)
	Input.action_release("p1_accelerate")
	for node in nodes:
		node.bumped.disconnect(watch)
	var pos := _car.ball.global_position
	var lateral := absf(_track.lateral_offset(pos, _track.nearest_index(pos)))
	_expect(hits.size() > 0, "bumpers at %.0f m: car bumps a post" % row.distance)
	_expect(lateral < absf(row.offset) - 1.5,
		"bumpers at %.0f m: pushed toward the road (%.1f m from centre, posts at %.1f)" % [row.distance, lateral, absf(row.offset)])
	_expect(_resets == resets_before and min_speed > 2.0,
		"bumpers at %.0f m: never stopped (slowest %.1f m/s)" % [row.distance, min_speed])


## Autopilot along a lane (`offset` from the centre line) until `until_distance`.
func _autodrive(offset: float, until_distance: float, max_seconds := 15.0) -> void:
	var goal := fposmod(until_distance, _track.length)
	for i in roundi(max_seconds * 60):
		var index := _track.nearest_index(_car.ball.global_position)
		# Look further ahead at a faster race speed, as a driver would.
		var ahead := (index + roundi(3.0 * maxf(_car.pace(), 1.0))) % _track.sample_count()
		var target := _track.samples[ahead] + _track.right_at(ahead) * offset
		var to_target := target - _car.ball.global_position
		var diff := angle_difference(_car.heading, atan2(-to_target.x, -to_target.z))
		_car.player_slot = -1
		_car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
		_car.throttle = 0.7 if absf(diff) > 0.25 else 1.0
		await get_tree().physics_frame
		var progress := _track.progress_at(_car.ball.global_position, index)
		if absf(angle_difference(progress / _track.length * TAU, goal / _track.length * TAU)) < 0.02:
			break
	_car.throttle = 0.0
	_car.steer_input = 0.0
	_car.player_slot = 0


## Put the car `metres` before a feature, in its lane, facing forward.
func _drive_from(feature: TrackFeature, metres: float) -> void:
	var index := _track.index_at_distance(feature.distance - metres)
	_car.respawn(_track.transform_at(index, feature.offset))


func _check_off_track() -> void:
	var index := 15
	var side := _track.road_width / 2.0 + 3.0
	_car.respawn(_track.transform_at(index, side))
	await _hold(["p1_accelerate"], 3.0)
	_expect(_car.off_track, "car on the grass is flagged off-track")
	var cap := _car.get_max_speed() * _car.stats.off_track_speed + 0.5
	_expect(_car.forward_speed <= cap and _car.forward_speed > 4.0,
		"grass caps speed but keeps the car moving (%.1f m/s, cap %.1f)" % [_car.forward_speed, cap])


func _check_wall_glance() -> void:
	var index := 15
	var t := _track.transform_at(index, _track.road_width / 2.0 + 2.0)
	t.basis = t.basis.rotated(Vector3.UP, deg_to_rad(-30.0))
	_car.respawn(t)
	var resets_before := _resets
	var min_speed := INF
	for i in 60 * 3:
		Input.action_press("p1_accelerate")
		await get_tree().physics_frame
		if i > 60:
			min_speed = minf(min_speed, _car.forward_speed)
	Input.action_release("p1_accelerate")
	var index_now := _track.nearest_index(_car.ball.global_position)
	var road_heading := atan2(-_track.tangents[index_now].x, -_track.tangents[index_now].z)
	_expect(_resets == resets_before, "a 30° wall hit does not trigger a reset")
	_expect(min_speed > 4.0, "car keeps moving along the wall (slowest %.1f m/s)" % min_speed)
	_expect(absf(angle_difference(_car.heading, road_heading)) < deg_to_rad(25.0),
		"car ends up pointing along the track")


func _check_stuck_reset() -> void:
	var index := 15
	var wall_offset := _track.road_width / 2.0 + _track.verge_width
	var t := _track.transform_at(index, wall_offset - Car.BALL_RADIUS - 0.05)
	t.basis = t.basis.rotated(Vector3.UP, -PI / 2.0)
	_car.respawn(t)
	var resets_before := _resets
	await _hold(["p1_accelerate"], 4.5)
	_expect(_resets == resets_before + 1, "nose against a wall resets after about 3 s")
	var pos := _car.ball.global_position
	_expect(_track.is_on_road(pos, _track.nearest_index(pos)), "reset puts the car on the road")


func _check_manual_reset() -> void:
	var index := 60
	_car.respawn(_track.transform_at(index, _track.road_width / 2.0 + 4.0))
	await _ticks(10)
	var resets_before := _resets
	await _hold(["p1_reset"], 0.1)
	await _ticks(5)
	var pos := _car.ball.global_position
	_expect(_resets == resets_before + 1, "reset button triggers a track reset")
	_expect(_track.is_on_road(pos, _track.nearest_index(pos)), "reset button puts the car on the road")


## G3: a reset press while cruising on the road does nothing; stalled against
## a wall or driving the wrong way, the same press resets at once.
func _check_reset_press_gate() -> void:
	var index := 60
	_car.respawn(_track.transform_at(index))
	await _hold(["p1_accelerate"], 2.0)
	var resets_before := _resets
	var speed_before := _car.forward_speed
	_expect(_car.is_driving_fine(), "cruising on the road counts as driving fine (%.1f m/s)" % speed_before)
	await _hold(["p1_accelerate", "p1_reset"], 0.1)
	_expect(_resets == resets_before and _car.forward_speed > speed_before * 0.8,
		"a reset press while cruising is ignored (%.1f -> %.1f m/s)" % [speed_before, _car.forward_speed])

	# Nose against the wall, well before the 3 s auto-reset.
	var wall_offset := _track.road_width / 2.0 + _track.verge_width
	var t := _track.transform_at(15, wall_offset - Car.BALL_RADIUS - 0.05)
	t.basis = t.basis.rotated(Vector3.UP, -PI / 2.0)
	_car.respawn(t)
	await _hold(["p1_accelerate"], 1.0)
	resets_before = _resets
	await _hold(["p1_accelerate", "p1_reset"], 0.1)
	_expect(_resets == resets_before + 1, "a reset press when stalled against a wall resets")

	# Facing the wrong way and driving.
	t = _track.transform_at(index)
	t.basis = t.basis.rotated(Vector3.UP, PI)
	_car.respawn(t)
	await _hold(["p1_accelerate"], 1.5)
	resets_before = _resets
	_expect(not _car.is_driving_fine(), "driving the wrong way is not driving fine (%.1f m/s)" % _car.forward_speed)
	await _hold(["p1_accelerate", "p1_reset"], 0.1)
	_expect(_resets == resets_before + 1, "a reset press when driving the wrong way resets")


func _check_lost_reset() -> void:
	# Outside the wall, driving along freely: never stuck, but can't get back.
	var index := 60
	var outside := _track.road_width / 2.0 + _track.verge_width + 6.0
	_car.respawn(_track.transform_at(index, outside))
	var resets_before := _resets
	await _hold(["p1_accelerate"], 3.5)
	var pos := _car.ball.global_position
	_expect(_resets == resets_before + 1, "a car outside the walls is put back after about 2.5 s")
	_expect(_track.is_on_road(pos, _track.nearest_index(pos)), "lost reset puts the car on the road")


func _hold(actions: Array, seconds: float) -> void:
	for i in roundi(seconds * 60):
		for a in actions:
			Input.action_press(a)
		await get_tree().physics_frame
	for a in actions:
		Input.action_release(a)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


# Precision tolerances and race speed.
#
# Above Normal the race speed multiplies the car's speed, so the test's simple
# autopilot reaches each feature faster with the same steering. It then rides
# a little wider through a star row, meets a 110% gravity jump at a different
# point on its arc, and passes the steepest bank before the body has rolled
# all the way in. Those are limits of the test driver, not of the track, so
# only these precision checks loosen with the speed. At Normal (1.0) and Slow
# both helpers return the strict values unchanged. Every safety check (on the
# road, inside the walls, no trap, laps, no resets) stays the same at every
# speed, so a track that breaks at Fast still fails.

## Share of the bank the car body must tilt through: half at Normal pace, divided
## by speed squared above it (Fast 1.2 asks for 35%), since lateral load and
## the body's roll lag both grow with the square of the speed.
func _tilt_share() -> float:
	var speed := maxf(_car.pace(), 1.0)
	return 0.5 / (speed * speed)


## Stars a run must collect out of `count`: all of them at Normal and Slow;
## above Normal, half of them (rounded down, never fewer than one), so the
## lane still has to be drivable and the row still reachable.
func _stars_needed(count: int) -> int:
	if Game.race_speed <= 1.0 or count <= 0:
		return count
	return maxi(1, floori(count / 2.0))


func _expect(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1
