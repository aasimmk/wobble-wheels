class_name Track
extends Node3D
## A circuit generated from a closed loop of control points.
##
## The control points are joined with a smooth curve, then sampled every
## `sample_spacing` metres. Everything else is built from those samples: the
## road strip, the grass verges, a wall on each side, the start line and the
## starting grid. Cars race in the order the control points are listed.
##
## Attached cars are watched every physics tick: the track tells each car
## whether it is off the road and which way the road runs, remembers the last
## spot where it was safely on the road, and puts it back there if it is stuck.

signal car_reset(car: Car)
## A car landed after at least BIG_AIR_SECONDS in the air and earned a bonus star.
signal big_landing(car: Car, air_time: float)

## A truck rolled onto a crush car and folded it (arena plan, A4): the crowd
## cheers. Visual and sound only.
signal crushed(car: Car)

## Air time that counts as a big jump: star burst, bounce and a bonus star.
const BIG_AIR_SECONDS := 0.6

## Centre line in metres, (x, z). Must form a loop; do not repeat the first point.
@export var control_points := PackedVector2Array()
## Optional road height at each control point, in metres. Leave empty for a
## flat track; otherwise give one value per control point. The road eases
## between heights, so a run of equal heights makes a level bridge.
@export var heights := PackedFloat32Array()
@export var road_width := 12.0
## Grass between the road edge and the wall, each side.
@export var verge_width := 7.0
@export var wall_height := 1.2
@export var sample_spacing := 2.0
## Seconds a car may be stuck before it is put back on the road.
@export var stuck_seconds := 3.0
## Seconds a car may be outside the walls (jumped or slipped out of the
## track) before it is put back on the road.
@export var lost_seconds := 2.5
## Steepest bank in corners, in degrees. 0 keeps the track flat. Corners as
## tight as `full_bank_radius` get the full angle; gentler ones get less.
@export_range(0.0, 15.0) var bank_degrees := 0.0
@export var full_bank_radius := 30.0
## Ramps, boost pads, stars and other things on the track. See TrackFeature.
@export var features: Array[TrackFeature] = []
## Distances of the checkpoint gates along the lap, in racing order. The
## first must be 0 (the start line). Leave empty to place them automatically:
## about every GATE_SPACING metres, never on a stretch a shortcut skips.
@export var checkpoint_distances := PackedFloat32Array()

## How the walls look. Only the visible mesh changes; the collision is the
## same for every style. The WorldTheme picks one per world; a track can
## override it.
enum BarrierStyle {
	## Use the theme's style (track export only).
	FROM_THEME = -1,
	## Rounded plastic blocks in two alternating colours.
	STRIPED_BLOCKS,
	## Stacks of three tyres, mostly black with a coloured stack now and then.
	TYRE_STACKS,
	## Padded stadium blocks in the show's colours with a plain band, no
	## writing (monster truck arenas, arena plan A3).
	STADIUM,
}
@export_group("Look")
## Sky, light, surfaces, scenery, handling and music (content plan A1).
## Empty: game/tracks/themes/greybox.tres. Set to the loaded theme in _ready().
@export var theme: WorldTheme
## Overrides the theme's barrier style. After _ready() it holds the style in use.
@export var barrier_style := BarrierStyle.FROM_THEME
## Overrides the theme's two barrier colours (blocks alternate between them;
## tyre stacks use the second for painted stacks). Empty: the theme's. After
## _ready() it holds the colours in use. Keep both clear of the player colours.
@export var barrier_colors := PackedColorArray()
## Corners tighter than this radius (metres) get kerbs on the inside.
@export var kerb_radius := 45.0
## Overrides the theme's scenery beyond the walls (phase V3). Empty: the
## theme's. After _ready() it holds the scenery in use (null for a bare plain).
@export var scenery: Scenery
@export_group("")
## A part of the track this far above another part is a bridge over it: its
## walls stop short of the ground so the road below can pass under.
const BRIDGE_CLEARANCE := 4.0
## Rough spacing of automatically placed checkpoint gates.
const GATE_SPACING := 60.0
## A gate counts a car within this height of the road at the gate, so a gate
## on the lower road never sees cars on a bridge above it, and the reverse.
const GATE_HEIGHT := 3.0
## Automatic gates keep this far from where a shortcut leaves or rejoins.
const SHORTCUT_MARGIN := 15.0
## The racing line keeps this far inside the road edges.
const RACING_LINE_MARGIN := 3.0
## Radius (metres) below which a stretch counts as a corner for
## median_corner_radius().
const CORNER_LIMIT := 150.0

var samples := PackedVector3Array()
var tangents := PackedVector3Array()
## Distance along the centre line at each sample.
var distances := PackedFloat32Array()
var length := 0.0
## Bank angle at each sample in radians. Positive raises the right-hand side.
var rolls := PackedFloat32Array()
## Shortcuts and other paths off the main loop, added by features in plan().
## Each is {"points": PackedVector3Array, "width": float}.
var paths: Array[Dictionary] = []
## Sample index of each checkpoint gate, in racing order. Gate 0 is the start line.
var checkpoints := PackedInt32Array()
## Where the AI racing line runs at each sample, as an offset from the centre
## line: toward the inside of corners, never closer than RACING_LINE_MARGIN to
## the road edge, so it passes bumpers on the verge and crosses the bridge
## near its middle. AI cars never take shortcuts.
var racing_line := PackedFloat32Array()

var _cars := {}
## Built in _build_walls for the dressing: per side (0 left, 1 right), the
## top of the wall at each sample, the bottom, and whether the wall runs on
## from that sample to the next (false at a shortcut gap).
var wall_tops: Array[PackedVector3Array] = []
var wall_bottoms: Array[PackedFloat32Array] = []
var wall_kept: Array[PackedByteArray] = []
var _skid_marks: SkidMarks
## Built SurfaceZone nodes by zone, for their entry effects.
var _surface_patches := {}
## Active SurfaceZones in `features` order (later ones win where they overlap).
var _zones: Array[SurfaceZone] = []
## under_deck(), worked out on first use.
var _under_deck := PackedFloat32Array()


func _ready() -> void:
	assert(control_points.size() >= 4, "A track needs at least 4 control points")
	_resolve_theme()
	_build_centre_line()
	for feature in features:
		feature.plan(self)
		if feature is SurfaceZone and (feature as SurfaceZone).active:
			_zones.append(feature)
	_place_checkpoints()
	_build_racing_line()
	TrackEnvironment.add_sky_and_sun(self, theme)
	_build_ground()
	_build_surface()
	_build_walls()
	TrackDressing.build(self)
	_skid_marks = SkidMarks.new()
	_skid_marks.name = "SkidMarks"
	_skid_marks.track = self
	add_child(_skid_marks)
	_build_start_line()
	for feature in features:
		var node := feature.build(self)
		if node:
			node.name = "%s%d" % [feature.get_script().get_global_name().trim_prefix("Track"), features.find(feature)]
			add_child(node)
			if node is SurfacePatch:
				_surface_patches[feature] = node
	# Hand-placed landmarks stand first, so the scenery keeps off them.
	for landmark in Landmark.all_on(self):
		landmark.place(self)
	# An arena's stadium bowl: stands, crowd, floodlights, roof, big screen.
	if theme.arena_kit:
		theme.arena_kit.build(self)
	# Last, so it can keep clear of the dressing, start area and shortcuts.
	if scenery:
		scenery.build(self)


## Fill in the theme and the look fields the track leaves to it.
func _resolve_theme() -> void:
	if theme == null:
		theme = WorldTheme.default_theme()
	if barrier_style == BarrierStyle.FROM_THEME:
		barrier_style = theme.barrier_style
	if barrier_colors.is_empty():
		barrier_colors = theme.barrier_colors
	if scenery == null:
		scenery = theme.scenery


# --- Queries ---------------------------------------------------------------

func sample_count() -> int:
	return samples.size()


## Level direction to the right of the racing direction.
func right_at(index: int) -> Vector3:
	return tangents[index].cross(Vector3.UP).normalized()


## Nearest sample to `pos`, measured in 3D so a car under a bridge is matched
## to the road it is on. Pass the previous answer as `hint` for speed.
func nearest_index(pos: Vector3, hint := -1) -> int:
	var n := samples.size()
	var best := -1
	var best_dist := INF
	if hint >= 0:
		for k in range(-12, 13):
			var i := posmod(hint + k, n)
			var d := samples[i].distance_squared_to(pos)
			if d < best_dist:
				best_dist = d
				best = i
		if best_dist < pow(road_width + verge_width, 2):
			return best
	for i in n:
		var d := samples[i].distance_squared_to(pos)
		if d < best_dist:
			best_dist = d
			best = i
	return best


## Signed distance from the centre line (positive is right of the racing direction).
func lateral_offset(pos: Vector3, index: int) -> float:
	var offset := pos - samples[index]
	offset.y = 0.0
	return offset.dot(right_at(index))


func is_on_road(pos: Vector3, index: int) -> bool:
	return absf(lateral_offset(pos, index)) <= road_width / 2.0 + 0.3


## Distance travelled along the lap at `pos`, 0..length.
func progress_at(pos: Vector3, index: int) -> float:
	var offset := pos - samples[index]
	offset.y = 0.0
	return fposmod(distances[index] + offset.dot(tangents[index]), length)


## Point on the track surface `lateral` metres right of the centre line.
## In a banked corner the inner road edge stays at ground level and the road
## and outer verge rise toward the outer wall; the inner verge stays flat.
func surface_point(index: int, lateral: float) -> Vector3:
	return samples[index] + right_at(index) * lateral + Vector3.UP * _bank_height(index, lateral)


func _bank_height(index: int, lateral: float) -> float:
	var roll := rolls[index]
	if roll == 0.0:
		return 0.0
	return maxf(lateral * signf(roll) + road_width / 2.0, 0.0) * tan(absf(roll))


## Upward direction of the surface at that point, following hills and banks.
func surface_normal(index: int, lateral: float) -> Vector3:
	var right := right_at(index)
	var up := right.cross(tangents[index]).normalized()
	var roll := rolls[index]
	if roll == 0.0 or lateral * signf(roll) + road_width / 2.0 < 0.0:
		return up
	return (up * cos(roll) - right * sin(roll)).normalized()


## Transform on the track surface at `index`, facing the racing direction and
## tilted with any bank.
func transform_at(index: int, side_offset := 0.0) -> Transform3D:
	var up := surface_normal(index, side_offset)
	var back := -tangents[index]
	back = (back - up * back.dot(up)).normalized()
	var basis := Basis(up.cross(back), up, back)
	return Transform3D(basis, surface_point(index, side_offset))


## Grid slot 0 is pole position. Two cars per row, staggered.
func grid_transform(slot: int) -> Transform3D:
	var row := slot >> 1
	var behind := 8.0 + row * 7.0 + (3.5 if slot % 2 else 0.0)
	var index := posmod(-roundi(behind / sample_spacing), samples.size())
	var side := road_width * 0.22 * (1.0 if slot % 2 else -1.0)
	return transform_at(index, side)


func spawn_transform() -> Transform3D:
	return grid_transform(0)


func index_at_distance(at: float) -> int:
	return posmod(roundi(at / sample_spacing), samples.size())


## Where a feature sits: on the road surface, facing the racing direction.
func feature_transform(feature: TrackFeature) -> Transform3D:
	return transform_at(index_at_distance(feature.distance), feature.offset)


## Every feature of the given script class, e.g. features_of(TrackRamp).
func features_of(type: Script) -> Array[TrackFeature]:
	var out: Array[TrackFeature] = []
	for feature in features:
		if is_instance_of(feature, type):
			out.append(feature)
	return out


## Median radius of the track's corners in metres: samples turning tighter
## than CORNER_LIMIT count as corner. A SurfaceZone may not sit in a corner
## tighter than this. 0 on a track with no corners.
func median_corner_radius() -> float:
	var radii: Array[float] = []
	for i in samples.size():
		var curvature := absf(curvature_at(i, 3))
		if curvature * CORNER_LIMIT > 1.0:
			radii.append(1.0 / curvature)
	if radii.is_empty():
		return 0.0
	radii.sort()
	return radii[radii.size() / 2]


## The surface under `pos` (matched to sample `index`): the last active
## SurfaceZone in `features` that covers it, or null. Overlapping zones
## never stack; the later one wins.
func surface_at(pos: Vector3, index: int) -> SurfaceZone:
	var found: SurfaceZone = null
	for zone in _zones:
		if zone.contains(self, pos, index):
			found = zone
	return found


## Bring back every collected star at once.
func restore_stars() -> void:
	for star in find_children("*", "StarPickup", true, false):
		star.restore()


## Register a path off the main loop (see TrackShortcut). Cars on it count
## as on the road, and the walls get a gap where it meets them.
func add_path(points: PackedVector3Array, width: float) -> void:
	paths.append({"points": points, "width": width})


## Direction of the path under `pos`, or zero if it is not on one.
func path_direction(pos: Vector3) -> Vector3:
	for path in paths:
		var points: PackedVector3Array = path["points"]
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var closest := Geometry3D.get_closest_point_to_segment(pos, a, b)
			if _flat_distance_sq(closest, pos) <= pow(path["width"] / 2.0 + 0.3, 2) and absf(closest.y - pos.y) < 3.0:
				return (b - a).normalized()
	return Vector3.ZERO


## Flat distance from `pos` to the nearest path's centre line, minus half its width.
func _distance_to_paths(pos: Vector3) -> float:
	var best := INF
	for path in paths:
		var points: PackedVector3Array = path["points"]
		for i in points.size() - 1:
			var closest := Geometry3D.get_closest_point_to_segment(pos, points[i], points[i + 1])
			best = minf(best, sqrt(_flat_distance_sq(closest, pos)) - path["width"] / 2.0)
	return best


# --- Checkpoints -----------------------------------------------------------

func gate_count() -> int:
	return checkpoints.size()


## True if a car moving from `from` to `to` this tick passed through gate
## `gate` in the racing direction: across the gate line, inside the walls
## and on the gate's own level.
func crossed_gate(gate: int, from: Vector3, to: Vector3) -> bool:
	var index := checkpoints[gate]
	var origin := samples[index]
	var normal := tangents[index]
	var d0 := (from - origin).dot(normal)
	var d1 := (to - origin).dot(normal)
	if not (d0 < 0.0 and d1 >= 0.0):
		return false
	var t := d0 / (d0 - d1) if d0 != d1 else 0.0
	var hit := from.lerp(to, t)
	var lateral := lateral_offset(hit, index)
	if absf(lateral) > road_width / 2.0 + verge_width + 1.0:
		return false
	return absf(hit.y - surface_point(index, lateral).y) < GATE_HEIGHT


## Distance a car at `pos` still has to drive to reach gate `gate`. Along the
## road when the car is on it; in a straight line on a shortcut, where lap
## progress jumps.
func distance_to_gate(gate: int, pos: Vector3, index: int) -> float:
	var target := checkpoints[gate]
	if absf(lateral_offset(pos, index)) <= road_width / 2.0 + verge_width + 1.0 \
			and absf(pos.y - samples[index].y) < GATE_HEIGHT + 1.0:
		return fposmod(distances[target] - progress_at(pos, index), length)
	return pos.distance_to(samples[target])


## Point on the AI racing line at `index`, plus `lane` metres to the right.
func racing_point(index: int, lane := 0.0) -> Vector3:
	var limit := road_width / 2.0 - 1.5
	return surface_point(index, clampf(racing_line[index] + lane, -limit, limit))


## Signed curvature (1/m) around `index`, measured over +-`reach` samples.
## Negative turns right.
func curvature_at(index: int, reach := 3) -> float:
	var count := samples.size()
	var a := tangents[posmod(index - reach, count)]
	var b := tangents[(index + reach) % count]
	return a.signed_angle_to(b, Vector3.UP) / (2.0 * reach * sample_spacing)


func _build_racing_line() -> void:
	var count := samples.size()
	var raw := PackedFloat32Array()
	raw.resize(count)
	var limit := road_width / 2.0 - RACING_LINE_MARGIN
	for k in count:
		# Tighter corners pull the line further in; a 25 m radius gets it all.
		raw[k] = clampf(-curvature_at(k, 4) * 25.0, -1.0, 1.0) * limit
	# Smooth over about 30 m so the line eases in early and out late.
	var window := maxi(roundi(15.0 / sample_spacing), 1)
	racing_line.resize(count)
	for k in count:
		var total := 0.0
		for j in range(-window, window + 1):
			total += raw[posmod(k + j, count)]
		racing_line[k] = clampf(total / (2 * window + 1), -limit, limit)


func _place_checkpoints() -> void:
	var wanted := PackedFloat32Array()
	if not checkpoint_distances.is_empty():
		assert(checkpoint_distances[0] == 0.0, "the first checkpoint must be the start line (0)")
		wanted = checkpoint_distances
	else:
		var count := maxi(roundi(length / GATE_SPACING), 6)
		var skipped: Array[Vector2] = []
		for cut in features_of(TrackShortcut):
			skipped.append(Vector2(cut.distance - SHORTCUT_MARGIN, (cut as TrackShortcut).end_distance + SHORTCUT_MARGIN))
		for k in count:
			var at := length * k / count
			if k == 0 or not _in_any(at, skipped):
				wanted.append(at)
		# One gate just before each shortcut leaves and one just after it rejoins.
		for range_ in skipped:
			for at in [range_.x, range_.y]:
				if not wanted.has(fposmod(at, length)):
					wanted.append(fposmod(at, length))
		wanted.sort()
	checkpoints.clear()
	for at in wanted:
		var index := index_at_distance(at)
		if not checkpoints.has(index):
			checkpoints.append(index)


func _in_any(at: float, ranges: Array[Vector2]) -> bool:
	for r in ranges:
		var span := fposmod(r.y - r.x, length)
		if fposmod(at - r.x, length) <= span:
			return true
	return false


# --- Car supervision -------------------------------------------------------

func attach_car(car: Car) -> void:
	var index := nearest_index(car.ball.global_position)
	_cars[car] = {"index": index, "safe_index": index, "stuck": 0.0, "lost": 0.0}
	car.reset_handler = reset_car
	car.world_gravity_scale = theme.gravity_scale
	car.world_speed_scale = theme.speed_scale
	car.world_verge_speed = theme.verge_speed
	car.world_verge_drag = theme.verge_drag
	car.landed.connect(_on_car_landed.bind(car))
	car.tree_exiting.connect(func(): _cars.erase(car))
	if _skid_marks:
		_skid_marks.add_car(car)


## The sample index the track last matched `car` to (cheap: no search).
func tracked_index(car: Car) -> int:
	if _cars.has(car):
		return _cars[car]["index"]
	return nearest_index(car.ball.global_position)


func _on_car_landed(air_time: float, car: Car) -> void:
	if air_time < BIG_AIR_SECONDS:
		return
	car.add_star(true)
	car.squash()
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.emitting = false
	burst.amount = 24
	burst.lifetime = 0.9
	burst.explosiveness = 1.0
	burst.direction = Vector3.UP
	burst.spread = 80.0
	burst.initial_velocity_min = 5.0
	burst.initial_velocity_max = 9.0
	burst.gravity = Vector3(0, -12, 0)
	burst.angular_velocity_min = -360.0
	burst.angular_velocity_max = 360.0
	burst.scale_amount_min = 0.35
	burst.scale_amount_max = 0.55
	burst.mesh = StarPickup.star_mesh()
	burst.material_override = StarPickup.star_material()
	burst.local_coords = false
	add_child(burst)
	burst.global_position = car.ball.global_position + Vector3.UP * 0.5
	burst.restart()
	burst.finished.connect(burst.queue_free)
	big_landing.emit(car, air_time)


## Put a car back on the road where it last drove safely, facing forward.
func reset_car(car: Car) -> void:
	var state: Dictionary = _cars[car]
	var index: int = state["safe_index"]
	car.respawn(transform_at(index))
	state["index"] = index
	state["stuck"] = 0.0
	state["lost"] = 0.0
	car.off_track_time = 0.0
	car_reset.emit(car)


func _physics_process(delta: float) -> void:
	for car: Car in _cars:
		var state: Dictionary = _cars[car]
		var pos := car.ball.global_position
		var index := nearest_index(pos, state["index"])
		state["index"] = index

		car.off_track = not is_on_road(pos, index)
		car.road_direction = tangents[index]
		if car.off_track and not paths.is_empty():
			var along := path_direction(pos)
			if along != Vector3.ZERO:
				car.off_track = false
				car.road_direction = along
		if not car.off_track and car.grounded and car.forward_speed > -0.5:
			state["safe_index"] = index
		var zone := surface_at(pos, index)
		var surface: SurfaceDef = zone.surface if zone else null
		if surface != car.surface_mods:
			car.surface_mods = surface
			if zone and _surface_patches.has(zone):
				(_surface_patches[zone] as SurfacePatch).car_entered(car)

		var pushing := car.throttle > 0.3 or car.brake > 0.3
		var stalled := pushing and absf(car.forward_speed) < 1.0
		var hung := not car.grounded and car.ball.linear_velocity.length() < 1.0
		state["stuck"] = state["stuck"] + delta if stalled or hung else 0.0
		# Outside the walls (and on no path): the car can't drive back in.
		var lost := car.off_track \
				and absf(lateral_offset(pos, index)) > road_width / 2.0 + verge_width + 1.0
		state["lost"] = state["lost"] + delta if lost else 0.0
		car.off_track_time = car.off_track_time + delta if car.off_track else 0.0
		if state["stuck"] > stuck_seconds or state["lost"] > lost_seconds or pos.y < -10.0:
			reset_car(car)


# --- Building --------------------------------------------------------------

func _build_centre_line() -> void:
	_under_deck.clear()
	# Dense polyline through the control points (centripetal Catmull-Rom).
	# Heights ease in and out (smoothstep) between control points.
	var dense := PackedVector2Array()
	var dense_heights := PackedFloat32Array()
	var n := control_points.size()
	assert(heights.is_empty() or heights.size() == n, "heights needs one value per control point")
	for i in n:
		var p0 := control_points[posmod(i - 1, n)]
		var p1 := control_points[i]
		var p2 := control_points[(i + 1) % n]
		var p3 := control_points[(i + 2) % n]
		for s in 24:
			dense.append(_catmull_rom(p0, p1, p2, p3, s / 24.0))
			if heights.is_empty():
				dense_heights.append(0.0)
			else:
				dense_heights.append(lerpf(heights[i], heights[(i + 1) % n], smoothstep(0.0, 1.0, s / 24.0)))

	var dense_lengths := PackedFloat32Array([0.0])
	for i in dense.size():
		dense_lengths.append(dense_lengths[i] + dense[i].distance_to(dense[(i + 1) % dense.size()]))
	length = dense_lengths[dense.size()]

	# Resample evenly so every sample is the same distance apart.
	var count := maxi(roundi(length / sample_spacing), 8)
	sample_spacing = length / count
	samples.resize(count)
	distances.resize(count)
	var seg := 0
	for k in count:
		var target := k * sample_spacing
		while dense_lengths[seg + 1] < target:
			seg += 1
		var a := dense[seg]
		var b := dense[(seg + 1) % dense.size()]
		var t := (target - dense_lengths[seg]) / maxf(dense_lengths[seg + 1] - dense_lengths[seg], 0.0001)
		var p := a.lerp(b, t)
		var h := lerpf(dense_heights[seg], dense_heights[(seg + 1) % dense.size()], t)
		samples[k] = Vector3(p.x, h, p.y)
		distances[k] = target

	tangents.resize(count)
	for k in count:
		tangents[k] = (samples[(k + 1) % count] - samples[posmod(k - 1, count)]).normalized()
	_compute_banking()


func _compute_banking() -> void:
	var count := samples.size()
	rolls.resize(count)
	rolls.fill(0.0)
	if bank_degrees <= 0.0:
		return
	# Signed curvature over +-3 samples: negative turns right.
	var raw := PackedFloat32Array()
	raw.resize(count)
	var reach := 3
	for k in count:
		var a := tangents[posmod(k - reach, count)]
		var b := tangents[(k + reach) % count]
		var turn := a.signed_angle_to(b, Vector3.UP)
		var curvature := turn / (2.0 * reach * sample_spacing)
		raw[k] = clampf(curvature * full_bank_radius, -1.0, 1.0) * deg_to_rad(bank_degrees)
	# Smooth over about 20 m so banks ease in and out. A right turn (negative
	# curvature) raises the left side, which is a negative roll.
	var window := maxi(roundi(10.0 / sample_spacing), 1)
	for k in count:
		var total := 0.0
		for j in range(-window, window + 1):
			total += raw[posmod(k + j, count)]
		rolls[k] = total / (2 * window + 1)


func _build_ground() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in samples:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var margin := road_width + verge_width + 40.0
	var center := Vector3((lo.x + hi.x) / 2.0, 0, (lo.y + hi.y) / 2.0)
	TrackEnvironment.add_ground(self, center, (hi - lo) + Vector2(margin, margin) * 2.0, theme)


func _build_surface() -> void:
	var half := road_width / 2.0
	var outer := half + verge_width
	# Verges sit a hair above the ground plane, which uses the same grass in
	# world space, so the two never flicker against each other.
	var grass := ShaderMaterial.new()
	grass.shader = theme.ground_shader
	TrackEnvironment.apply_ground_params(grass, theme)
	grass.set_shader_parameter("road_space", true)
	grass.set_shader_parameter("road_half_width", half)
	_add_strip("VergeLeft", -outer, -half, 0.012, grass, 1)
	_add_strip("VergeRight", half, outer, 0.012, grass, 1)
	# Road paint (edge lines, dashed centre line) is drawn by the shader.
	var asphalt := ShaderMaterial.new()
	if theme.road_shader:
		# A theme's own road (an arena's packed dirt), with the racing line
		# in the vertex colour for its groove.
		asphalt.shader = theme.road_shader
		for key: StringName in theme.road_params:
			asphalt.set_shader_parameter(key, theme.road_params[key])
		asphalt.set_shader_parameter("is_road", true)
		asphalt.set_shader_parameter("road_half_width", half)
	else:
		asphalt.shader = load("res://game/tracks/materials/asphalt.gdshader")
		asphalt.set_shader_parameter("road_half_width", half)
		asphalt.set_shader_parameter("base_color", theme.road_color)
		asphalt.set_shader_parameter("paint_color", theme.line_color)
		asphalt.set_shader_parameter("dash_period", length / maxf(roundf(length / 6.0), 1.0))
	# Rain wets the road (weather and laps plan, A4): darker, shinier, rippled.
	var weather := WeatherDef.active(theme)
	if weather:
		WeatherFx.wet_road(asphalt, weather.road_wetness)
	_add_strip("Road", -half, half, 0.02, asphalt, 4)

	# One collision surface across road and verges, so banks can be driven on.
	var faces := PackedVector3Array()
	var cuts := [-outer, -half, half, outer]
	var n := samples.size()
	for i in n:
		var j := (i + 1) % n
		for c in 3:
			var a0 := surface_point(i, cuts[c])
			var a1 := surface_point(i, cuts[c + 1])
			var b0 := surface_point(j, cuts[c])
			var b1 := surface_point(j, cuts[c + 1])
			faces.append_array(PackedVector3Array([a0, b0, a1, a1, b0, b1]))
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = "Surface"
	body.add_child(collider)
	add_child(body)


## A ribbon on the track surface between two lateral offsets, lifted by `lift`,
## split into `columns` across so banks bend it cleanly. Its UV is (metres
## right of the centre line, metres along the lap) for the track shaders, its
## vertex colour red is the racing line's offset, 0..1 across the road, and
## green is 1 under a bridge deck (under_deck()), where no rain falls.
func _add_strip(strip_name: String, from: float, to: float, lift: float, material: Material, columns := 1) -> void:
	var covered := under_deck()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := samples.size()
	for i in n:
		var j := (i + 1) % n
		var along_a := distances[i]
		var along_b := distances[i] + sample_spacing
		for c in columns:
			var l0 := lerpf(from, to, float(c) / columns)
			var l1 := lerpf(from, to, float(c + 1) / columns)
			var a0 := surface_point(i, l0) + Vector3.UP * lift
			var a1 := surface_point(i, l1) + Vector3.UP * lift
			var b0 := surface_point(j, l0) + Vector3.UP * lift
			var b1 := surface_point(j, l1) + Vector3.UP * lift
			var normal := (b0 - a0).cross(a1 - a0).normalized()
			if normal.y < 0.0:
				normal = -normal
			st.set_normal(normal)
			var uvs := [Vector2(l0, along_a), Vector2(l0, along_b), Vector2(l1, along_a),
				Vector2(l1, along_a), Vector2(l0, along_b), Vector2(l1, along_b)]
			var verts := [a0, b0, a1, a1, b0, b1]
			var line_a := Color(_line_share(i), covered[i], 0.0)
			var line_b := Color(_line_share(j), covered[j], 0.0)
			var lines := [line_a, line_b, line_a, line_a, line_b, line_b]
			for k in 6:
				st.set_color(lines[k])
				st.set_uv(uvs[k])
				st.add_vertex(verts[k])
	var mesh := MeshInstance3D.new()
	mesh.name = strip_name
	mesh.mesh = st.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## 1 for each sample whose road passes under a bridge deck: another part of
## the track at least BRIDGE_CLEARANCE above it and near enough overhead to
## cover it. Rain stops on the deck (WeatherFx.shelter()), so the asphalt
## shader leaves out the drop ripples there. Worked out once per build.
func under_deck() -> PackedFloat32Array:
	if _under_deck.size() == samples.size():
		return _under_deck
	var n := samples.size()
	_under_deck.resize(n)
	_under_deck.fill(0.0)
	var highest := -INF
	for p in samples:
		highest = maxf(highest, p.y)
	var reach := pow(road_width / 2.0 + verge_width + TrackBarriers.BLOCK_WIDTH, 2)
	for i in n:
		var below := samples[i]
		if below.y > highest - BRIDGE_CLEARANCE:
			continue
		for p in samples:
			if p.y >= below.y + BRIDGE_CLEARANCE and _flat_distance_sq(p, below) < reach:
				_under_deck[i] = 1.0
				break
	return _under_deck


## The racing line's offset at sample `i` as 0..1 across the road.
func _line_share(i: int) -> float:
	if racing_line.is_empty():
		return 0.5
	return clampf(racing_line[i] / road_width + 0.5, 0.0, 1.0)


func _build_walls() -> void:
	var offset := road_width / 2.0 + verge_width
	var lowest := INF
	for p in samples:
		lowest = minf(lowest, p.y)
	wall_tops.clear()
	wall_bottoms.clear()
	wall_kept.clear()
	var walls: Array[StaticBody3D] = []
	for side: float in [-1.0, 1.0]:
		var faces := PackedVector3Array()
		var n := samples.size()
		var tops := PackedVector3Array()
		var bottoms := PackedFloat32Array()
		var kept := PackedByteArray()
		tops.resize(n)
		bottoms.resize(n)
		kept.resize(n)
		for i in n:
			tops[i] = surface_point(i, offset * side) + Vector3.UP * wall_height
			bottoms[i] = _wall_bottom(tops[i], lowest)
		for i in n:
			var j := (i + 1) % n
			# From the ground up to wall_height above the (possibly banked) surface.
			var a_top := tops[i]
			var b_top := tops[j]
			if not paths.is_empty() and _distance_to_paths((a_top + b_top) / 2.0) < 0.5:
				continue  # gap where a shortcut leaves the road
			kept[i] = 1
			var a := Vector3(a_top.x, bottoms[i], a_top.z)
			var b := Vector3(b_top.x, bottoms[j], b_top.z)
			var quad := [a, b, a_top, a_top, b, b_top]
			faces.append_array(PackedVector3Array(quad))
		wall_tops.append(tops)
		wall_bottoms.append(bottoms)
		wall_kept.append(kept)

		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var collider := CollisionShape3D.new()
		collider.shape = shape
		var wall := StaticBody3D.new()
		wall.name = "WallRight" if side > 0 else "WallLeft"
		wall.add_to_group("walls")
		wall.physics_material_override = PhysicsMaterial.new()
		wall.physics_material_override.friction = 0.0
		wall.physics_material_override.bounce = 0.2
		wall.add_child(collider)
		add_child(wall)
		walls.append(wall)
	# What you see is built from the same wall line once both sides are known
	# (bridges look at both); see TrackBarriers.
	for k in walls.size():
		walls[k].add_child(TrackBarriers.build(self, k))


## Walls reach the ground, except on a bridge over another part of the track,
## where they stop just under the road so the road below stays open.
func _wall_bottom(top: Vector3, lowest: float) -> float:
	var surface := top.y - wall_height
	if surface - lowest < BRIDGE_CLEARANCE:
		return minf(lowest, 0.0)
	var reach := pow(road_width / 2.0 + verge_width + 1.0, 2)
	for p in samples:
		if p.y < surface - BRIDGE_CLEARANCE and _flat_distance_sq(p, top) < reach:
			return surface - 1.0
	return minf(lowest, 0.0)


## The start and finish: painted chequered band and grid boxes, the gantry
## with the countdown lights, a grandstand and flags (see StartArea).
func _build_start_line() -> void:
	var start := StartArea.new()
	start.name = "StartArea"
	add_child(start)
	start.build(self)


static func _catmull_rom(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t0 := 0.0
	var t1 := t0 + sqrt(p0.distance_to(p1))
	var t2 := t1 + sqrt(p1.distance_to(p2))
	var t3 := t2 + sqrt(p2.distance_to(p3))
	var tt := lerpf(t1, t2, t)
	var a1 := p0 * (t1 - tt) / (t1 - t0) + p1 * (tt - t0) / (t1 - t0)
	var a2 := p1 * (t2 - tt) / (t2 - t1) + p2 * (tt - t1) / (t2 - t1)
	var a3 := p2 * (t3 - tt) / (t3 - t2) + p3 * (tt - t2) / (t3 - t2)
	var b1 := a1 * (t2 - tt) / (t2 - t0) + a2 * (tt - t0) / (t2 - t0)
	var b2 := a2 * (t3 - tt) / (t3 - t1) + a3 * (tt - t1) / (t3 - t1)
	return b1 * (t2 - tt) / (t2 - t1) + b2 * (tt - t1) / (t2 - t1)


static func _flat_distance_sq(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length_squared()
