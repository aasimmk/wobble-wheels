class_name PropScatter
extends Node3D
## Scatters PropSets outside a track's walls (content plan A3, phase V3).
##
## Positions follow the track's centre line, so props fit any layout, and
## come from a seed fixed per track, so a track always looks the same. A prop
## never stands on the road, a verge or a wall of ANY part of the track (every
## stretch of the centre line is checked, not only the nearest one, because
## loops pass close to each other), on or near a shortcut, inside a lobe of
## the track that a shortcut crosses, under a bridge, on the start area or on
## an advertising board. Landmarks reserve their ground first with reserve().
##
## Each set is drawn with one MultiMeshInstance3D per chunk of ground, has no
## collision and never changes the simulation.
##
## Usage: add the node under the track, call setup(track), then build(sets).
## positions_for(set) gives the placements without building anything.

## Barrier blocks and tyre stacks reach about this far outside the wall line.
const WALL_THICKNESS := 1.0
## Smallest gap between a prop's edge and the outside of the wall.
const WALL_GAP := 1.0
## Gap kept from a shortcut's edge (its fences stand right on the edge).
const PATH_GAP := 4.0
## Extra gap kept from a bridge or raised road, so nothing stands under it.
const BRIDGE_GAP := 5.0
## Gap kept from the start area (flags fly about 2 m from their poles).
const START_GAP := 2.5
## Advertising boards are 6.5 m wide; keep this far from their centre.
const BOARD_GAP := 4.5
## Props stay this far inside the edge of the ground plane.
const GROUND_EDGE_GAP := 3.0
const GRID_CELL := 16.0

var track: Track
## The flat ground under the track (Track._build_ground), in track space (x, z).
var ground_rect := Rect2()
## Set by Scenery: on a sea world props keep to the dry side of the shore.
var scenery: Scenery
## Polygons (x, z) of the track's lobes that a shortcut crosses; nothing goes inside.
var shortcut_lobes: Array[PackedVector2Array] = []

var _seed := 0
var _outer := 0.0
## Sample indices bucketed by GRID_CELL cell of the sample's (x, z).
var _grid := {}
var _elevated := PackedByteArray()
var _start: StartArea
var _boards := PackedVector2Array()
## Ground claimed by landmarks and frontage props: (x, z, radius).
var _reserved := PackedVector3Array()
## Placements of each frontage set, worked out once (they claim ground, so
## working them out again would find their own ground taken).
var _frontage := {}


func setup(track_: Track) -> void:
	track = track_
	_outer = track.road_width / 2.0 + track.verge_width
	_seed = hash(track.control_points) ^ hash(track.heights)
	_build_grid()
	_elevated = TrackBarriers.elevated_samples(track)
	_start = track.get_node_or_null("StartArea") as StartArea
	_boards.clear()
	var dressing := track.get_node_or_null("Dressing")
	if dressing:
		for child in dressing.get_children():
			if child.name.begins_with("Board") and child is Node3D:
				var p := (child as Node3D).position
				_boards.append(Vector2(p.x, p.z))
	ground_rect = _ground_rect()
	shortcut_lobes = _find_shortcut_lobes()


## A number fixed for this track's layout, for seeding other scenery.
func track_seed() -> int:
	return _seed


## Claim a circle of ground (a landmark) so no prop is placed on it.
func reserve(pos: Vector3, radius: float) -> void:
	_reserved.append(Vector3(pos.x, pos.z, radius))


## True if a prop covering `radius` metres around `pos` (seen from above)
## keeps clear of everything listed in the class description.
func is_clear(pos: Vector3, radius: float) -> bool:
	var p := Vector2(pos.x, pos.z)
	var inner := ground_rect.grow(-(radius + GROUND_EDGE_GAP))
	if not inner.has_point(p):
		return false
	if _in_sea(p, radius):
		return false
	if _track_distance(p, radius) < 0.0:
		return false
	for path in track.paths:
		var points: PackedVector3Array = path["points"]
		var keep: float = path["width"] / 2.0 + PATH_GAP + radius
		for i in points.size() - 1:
			var a := Vector2(points[i].x, points[i].z)
			var b := Vector2(points[i + 1].x, points[i + 1].z)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_squared_to(p) < keep * keep:
				return false
	for lobe in shortcut_lobes:
		if Geometry2D.is_point_in_polygon(p, lobe):
			return false
	if _start and _start.covers(pos, radius + START_GAP):
		return false
	for b in _boards:
		if b.distance_squared_to(p) < pow(BOARD_GAP + radius, 2):
			return false
	for r in _reserved:
		if Vector2(r.x, r.y).distance_squared_to(p) < pow(r.z + radius, 2):
			return false
	return true


## True if a circle of `radius` round `pos` (seen from above) keeps clear of
## the road, verges and walls of every part of the track, ignoring the other
## things is_clear() checks (ground other props or landmarks reserved).
func clear_of_track(pos: Vector3, radius: float) -> bool:
	return _track_distance(Vector2(pos.x, pos.z), radius) >= 0.0


## Where the props of `set` stand, in the track's space. Pure: the same track
## and set always give the same list, and nothing is built.
func positions_for(set: PropSet) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for placement in _placements(set):
		out.append(placement["transform"])
	return out


## Builds every set: one MultiMeshInstance3D per chunk, named "<id>_<k>".
func build(sets: Array[PropSet]) -> void:
	# Frontage first: the street lines up, then the rest fills in round it.
	for set in sets:
		if set and set.frontage:
			_build_set(set)
	for set in sets:
		if set and not set.frontage:
			_build_set(set)


func _placements(set: PropSet) -> Array[Dictionary]:
	if set.frontage:
		if not _frontage.has(set):
			_frontage[set] = _place_frontage(set)
		return _frontage[set]
	return _place(set)


## Props in a row along each side of the road, fronts toward it, every
## `frontage_spacing` metres along a line `band_min` beyond the wall. Each
## one placed claims its ground.
func _place_frontage(set: PropSet) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	var n := track.sample_count()
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + set.seed_offset * 7919 + hash(set.id)
	var reach := _outer + WALL_THICKNESS + WALL_GAP + set.band_min + set.frontage_depth / 2.0
	for side: float in [-1.0, 1.0]:
		var run := 0.0
		var slot := 0
		var last := Vector3.INF
		for i in n:
			var right := track.right_at(i)
			var pos := Vector3(track.samples[i].x, 0.0, track.samples[i].z) + right * side * reach
			if last != Vector3.INF:
				run += pos.distance_to(last)
			last = pos
			if run < set.frontage_spacing:
				continue
			run -= set.frontage_spacing
			slot += 1
			var scale := rng.randf_range(set.scale_min, set.scale_max)
			var tint := Color.WHITE
			if not set.tints.is_empty():
				tint = set.tints[rng.randi() % set.tints.size()]
			var phase := rng.randf()
			if slot % maxi(set.frontage_every, 1) != set.frontage_phase:
				continue
			var radius := set.footprint * scale
			if not is_clear(pos, radius):
				continue
			reserve(pos, radius * 0.9)
			var away := right * side
			var basis := Basis(Vector3.UP.cross(away).normalized(), Vector3.UP, away).scaled(Vector3.ONE * scale)
			placed.append({"transform": Transform3D(basis, pos), "tint": tint, "phase": phase})
	return placed


# --- Placement ----------------------------------------------------------------

func _place(set: PropSet) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	var n := track.sample_count()
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + set.seed_offset * 7919 + hash(set.id)
	# A lower quality preset places the first part of the same sequence, so
	# Medium and Low show a subset of High's props, never a different layout.
	var target := roundi(set.density * track.length / 100.0 * Quality.prop_scale())
	var mean := lerpf(1.0, float(maxi(set.cluster_max, 1)), set.clustering)
	var spots := PackedVector3Array()  # (x, z, radius) of props placed so far
	var attempts := 0
	while placed.size() < target and attempts < target * 4 + 20:
		attempts += 1
		# Every random number is drawn before any check, so a rejected prop
		# never shifts the ones after it differently between runs.
		var i := rng.randi_range(0, n - 1)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var band := rng.randf_range(set.band_min, set.band_max)
		var size := clampi(1 + roundi(rng.randf() * 2.0 * (mean - 1.0)), 1, maxi(set.cluster_max, 1))
		var right := track.right_at(i)
		var centre := Vector3(track.samples[i].x, 0.0, track.samples[i].z) \
			+ right * side * (_outer + WALL_THICKNESS + band + set.footprint * set.scale_max)
		for m in size:
			var angle := rng.randf() * TAU
			var reach := 0.0 if m == 0 else sqrt(rng.randf()) * set.cluster_radius
			var scale := rng.randf_range(set.scale_min, set.scale_max)
			var yaw := rng.randf() * TAU if set.random_yaw else 0.0
			var tint := Color.WHITE
			if not set.tints.is_empty():
				tint = set.tints[rng.randi() % set.tints.size()]
			var phase := rng.randf()
			var pos := centre + Vector3(cos(angle), 0.0, sin(angle)) * reach
			var radius := set.footprint * scale
			if not is_clear(pos, radius):
				continue
			var crowded := false
			for s in spots:
				if Vector2(s.x, s.y).distance_squared_to(Vector2(pos.x, pos.z)) < pow((s.z + radius) * 0.7, 2):
					crowded = true
					break
			if crowded:
				continue
			spots.append(Vector3(pos.x, pos.z, radius))
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale)
			if set.face_road:
				var back := -track.tangents[i]
				back.y = 0.0
				back = back.normalized()
				basis = Basis(Vector3.UP.cross(back).normalized(), Vector3.UP, back).scaled(Vector3.ONE * scale)
			placed.append({"transform": Transform3D(basis, pos), "tint": tint, "phase": phase})
			if placed.size() >= target:
				break
	return placed


func _build_set(set: PropSet) -> void:
	var placements := _placements(set)
	if placements.is_empty():
		return
	var chunks := {}
	for p in placements:
		var at: Transform3D = p["transform"]
		var key := Vector2i(floori(at.origin.x / set.chunk_size), floori(at.origin.z / set.chunk_size))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(p)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/tracks/scenery/prop.gdshader")
	material.set_shader_parameter("sway", set.sway)
	var mesh := set.resolve_mesh()
	var keys := chunks.keys()
	keys.sort()
	var k := 0
	for key: Vector2i in keys:
		var list: Array = chunks[key]
		# The node sits at the middle of its props, so distance culling and
		# visibility ranges measure from where the props really are.
		var centre := Vector3.ZERO
		for p: Dictionary in list:
			centre += (p["transform"] as Transform3D).origin
		centre /= list.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		# White instance colours: the Compatibility renderer reads vertex COLOR
		# as black on a MultiMesh without them (Low quality preset).
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = list.size()
		for j in list.size():
			var at: Transform3D = list[j]["transform"]
			var tint: Color = list[j]["tint"]
			var lin := tint.srgb_to_linear()
			mm.set_instance_transform(j, Transform3D(at.basis, at.origin - centre))
			mm.set_instance_color(j, Color.WHITE)
			mm.set_instance_custom_data(j, Color(lin.r, lin.g, lin.b, list[j]["phase"]))
		var instance := MultiMeshInstance3D.new()
		instance.name = "%s_%d" % [set.id, k]
		instance.position = centre
		instance.multimesh = mm
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if set.cast_shadow \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if set.visibility_range > 0.0:
			instance.visibility_range_end = set.visibility_range
			instance.visibility_range_end_margin = set.visibility_range * 0.12
			instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(instance)
		k += 1


# --- Track geometry -------------------------------------------------------------

func _build_grid() -> void:
	_grid.clear()
	for i in track.sample_count():
		var key := _cell(Vector2(track.samples[i].x, track.samples[i].z))
		if not _grid.has(key):
			_grid[key] = PackedInt32Array()
		_grid[key].append(i)


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / GRID_CELL), floori(p.y / GRID_CELL))


## Least of (flat distance to each stretch of centre line) minus the room
## that stretch needs (road, verge, wall, gap, and a bridge's extra), for
## stretches near `p`. Negative means the prop would touch the track.
func _track_distance(p: Vector2, radius: float) -> float:
	var n := track.sample_count()
	var need := _outer + WALL_THICKNESS + WALL_GAP + radius
	var reach := need + BRIDGE_GAP + track.sample_spacing
	var lo := _cell(p - Vector2(reach, reach))
	var hi := _cell(p + Vector2(reach, reach))
	var best := INF
	for cx in range(lo.x, hi.x + 1):
		for cz in range(lo.y, hi.y + 1):
			var key := Vector2i(cx, cz)
			if not _grid.has(key):
				continue
			for i: int in _grid[key]:
				var j := (i + 1) % n
				var a := Vector2(track.samples[i].x, track.samples[i].z)
				var b := Vector2(track.samples[j].x, track.samples[j].z)
				var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				var room := need + (BRIDGE_GAP if _elevated[i] or _elevated[j] else 0.0)
				best = minf(best, d - room)
	return best


## The ground plane Track._build_ground lays under the track.
func _ground_rect() -> Rect2:
	return ground_rect_for(track)


## The ground plane's rectangle for `track`: its centre line's bounds plus a margin.
static func ground_rect_for(track: Track) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in track.samples:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var margin := track.road_width + track.verge_width + 40.0
	return Rect2(lo - Vector2(margin, margin), hi - lo + Vector2(margin, margin) * 2.0)


## Where the centre line crosses itself (seen from above, as at a bridge) it
## splits into loops. Every loop that a shortcut's path runs inside is a lobe
## the shortcut crosses. A track that never crosses itself is one loop.
func _find_shortcut_lobes() -> Array[PackedVector2Array]:
	var lobes: Array[PackedVector2Array] = []
	if track.paths.is_empty():
		return lobes
	var n := track.sample_count()
	var flat := PackedVector2Array()
	flat.resize(n)
	for i in n:
		flat[i] = Vector2(track.samples[i].x, track.samples[i].z)
	var loops: Array[PackedVector2Array] = []
	for crossing in _self_crossings(flat):
		var i: int = crossing.x
		var j: int = crossing.y
		var a := PackedVector2Array()
		for k in range(i + 1, j + 1):
			a.append(flat[k])
		var b := PackedVector2Array()
		for k in range(j + 1, i + n + 1):
			b.append(flat[k % n])
		loops.append(a)
		loops.append(b)
	if loops.is_empty():
		loops.append(flat)
	for loop in loops:
		if loop.size() < 3:
			continue
		var crossed := false
		for path in track.paths:
			var points: PackedVector3Array = path["points"]
			for k in range(1, points.size() - 1):
				if Geometry2D.is_point_in_polygon(Vector2(points[k].x, points[k].z), loop):
					crossed = true
					break
			if crossed:
				break
		if crossed:
			lobes.append(loop)
	return lobes


## Pairs (i, j), i < j, of centre-line stretches i..i+1 and j..j+1 that cross.
func _self_crossings(flat: PackedVector2Array) -> Array[Vector2i]:
	var n := flat.size()
	var out: Array[Vector2i] = []
	for i in n:
		var a0 := flat[i]
		var a1 := flat[(i + 1) % n]
		var lo := _cell(Vector2(minf(a0.x, a1.x), minf(a0.y, a1.y))) - Vector2i.ONE
		var hi := _cell(Vector2(maxf(a0.x, a1.x), maxf(a0.y, a1.y))) + Vector2i.ONE
		for cx in range(lo.x, hi.x + 1):
			for cz in range(lo.y, hi.y + 1):
				var key := Vector2i(cx, cz)
				if not _grid.has(key):
					continue
				for j: int in _grid[key]:
					if j <= i + 1 or (i == 0 and j == n - 1):
						continue
					if Geometry2D.segment_intersects_segment(a0, a1, flat[j], flat[(j + 1) % n]) != null:
						out.append(Vector2i(i, j))
	return out


## True if a prop of `radius` at `p` would stand in the sea (Countryside._build_sea).
func _in_sea(p: Vector2, radius: float) -> bool:
	if scenery == null or not scenery.sea:
		return false
	var off := p - ground_rect.get_center()
	var r := off.length()
	if r < 1.0:
		return false
	var dir := off / r
	var w := Countryside.sea_weight_off(scenery, off)
	if w <= 0.0:
		return false
	return r + radius + 2.0 > Countryside.shore_reach(ground_rect.size / 2.0, dir, w)
