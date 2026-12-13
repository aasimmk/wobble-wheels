class_name StartArea
extends Node3D
## Start and finish dressing from phase V1 of docs/VISUAL_POLISH_PLAN.md:
## a painted chequered band and grid boxes, a gantry with three countdown
## lights and a chequered banner, a grandstand with a waving crowd, and flags.
##
## Pure visuals: no collision, and nothing stands on the road or verges (the
## gantry legs, grandstand and poles are all outside the walls). Call build()
## once the track has built its centre line. About six draw calls in all.

## How many countdown lamps sit in the gantry.
const LAMP_COUNT := 3
const LAMP_OFF := Color("2b2d36")
const LAMP_RED := Color("ff2b2b")
const LAMP_GREEN := Color("2ef07a")

## Scenery colours: soft toy-like hues, never the player red e63946 or blue 2f6fde.
const LEG_COLOR := Color("f4a261")
const BEAM_COLOR := Color("2a9d8f")
const HOUSING_COLOR := Color("264653")
const TRIM_COLOR := Color("f1faee")
const CHECK_DARK := Color("1d1d22")
const CHECK_LIGHT := Color("f4f4f0")
const TIER_COLORS := [Color("e9e5dc"), Color("d6cfc2")]
const STAND_COLOR := Color("e9c46a")
const POLE_COLOR := Color("dcdcdc")
const SHIRT_COLORS := [
	Color("f4a261"), Color("e9c46a"), Color("2a9d8f"), Color("8ecae6"),
	Color("a7c957"), Color("cdb4db"), Color("ffafcc"), Color("f6bd60"),
	Color("90be6d"), Color("ffffff"), Color("9d79bc"), Color("f28482"),
]
const FLAG_COLORS := [
	Color("ffb703"), Color("2a9d8f"), Color("9d4edd"), Color("06d6a0"),
	Color("fb8500"), Color("f15bb5"), Color("00bbf9"), Color("a7c957"),
]

## Paint sits this far above the road so it never z-fights with it (the road
## strip is lifted 0.02 m and the edge lines 0.03 m).
const PAINT_LIFT := 0.045
## Height of the gantry beam's underside above the highest point of the road.
const BEAM_CLEARANCE := 7.0
## Gap between the wall and the front of the grandstand.
const STAND_GAP := 3.0
const STAND_LENGTH := 26.0
const STAND_TIERS := 4
const TIER_DEPTH := 1.1
const TIER_RISE := 0.55
const SEAT_SPACING := 0.62
const FLAG_LENGTH := 1.8
const FLAG_HEIGHT := 1.1
## Small details stop drawing beyond these distances.
const CROWD_RANGE := 150.0
const FLAG_RANGE := 140.0

var _track: Track
var _lamps: MultiMesh
var _flag_spots: Array[Vector3] = []
## Level footprint of every box built: world (x, z) to box-local, and half size.
var _footprint_to_local: Array[Transform2D] = []
var _footprint_half := PackedVector2Array()
var _footprint_lo := Vector2(INF, INF)
var _footprint_hi := Vector2(-INF, -INF)


## Builds everything from the track's centre line. Safe to call once.
func build(track: Track) -> void:
	_track = track
	_build_paint()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_gantry(st)
	# An arena's own stands ring the floor (ArenaKit), so it has no grandstand here.
	var arena := track.theme != null and track.theme.arena_kit != null
	var seats: Array[Transform3D] = []
	if not arena:
		seats = _build_grandstand(st)
	_build_side_poles(st)
	_add_mesh("Structure", st, _vertex_color_material(), GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	if not seats.is_empty():
		_build_crowd(seats)
	_build_flags()
	set_lights(-1)


## Countdown lamps. 3, 2 and 1 light one, two and three lamps red (one more
## each tick, left to right), 0 turns all three green for GO, -1 turns them off.
func set_lights(count: int) -> void:
	if _lamps == null:
		return
	for i in LAMP_COUNT:
		var color := LAMP_OFF
		var glow := 0.0
		if count == 0:
			color = LAMP_GREEN
			glow = 1.0
		elif count > 0 and i < LAMP_COUNT + 1 - count:
			color = LAMP_RED
			glow = 1.0
		var lin := color.srgb_to_linear()
		_lamps.set_instance_custom_data(i, Color(lin.r, lin.g, lin.b, glow))


## True if `pos` is within `margin` metres (seen from above) of anything the
## start area built: gantry legs, grandstand, poles. Scenery uses it to keep
## clear. Flags reach about FLAG_LENGTH past their poles; pass a margin.
func covers(pos: Vector3, margin := 0.0) -> bool:
	var p := Vector2(pos.x, pos.z)
	if p.x < _footprint_lo.x - margin or p.y < _footprint_lo.y - margin \
			or p.x > _footprint_hi.x + margin or p.y > _footprint_hi.y + margin:
		return false
	for k in _footprint_to_local.size():
		var local := _footprint_to_local[k] * p
		var half := _footprint_half[k]
		if absf(local.x) <= half.x + margin and absf(local.y) <= half.y + margin:
			return true
	return false


# --- Track helpers -----------------------------------------------------------

## Point on the track surface `along` metres from the start line (negative is
## behind it) and `lateral` metres right of the centre line.
func _surface_at(along: float, lateral: float) -> Vector3:
	var n := _track.samples.size()
	var x := fposmod(along, _track.length) / _track.sample_spacing
	var i := floori(x) % n
	var f := x - floorf(x)
	return _track.surface_point(i, lateral).lerp(_track.surface_point((i + 1) % n, lateral), f)


## Level forward and right directions at `along` metres round the lap.
func _frame_at(along: float) -> Array[Vector3]:
	var n := _track.samples.size()
	var x := fposmod(along, _track.length) / _track.sample_spacing
	var i := floori(x) % n
	var forward := _track.tangents[i].lerp(_track.tangents[(i + 1) % n], x - floorf(x))
	forward.y = 0.0
	forward = forward.normalized()
	return [forward, forward.cross(Vector3.UP).normalized()]


func _outer_edge() -> float:
	return _track.road_width / 2.0 + _track.verge_width


## True when `pos` is at least `margin` metres outside every wall and shortcut.
func _is_clear(pos: Vector3, margin: float) -> bool:
	var reach := _outer_edge() + margin
	for q in _track.samples:
		if Vector2(q.x - pos.x, q.z - pos.z).length_squared() < reach * reach:
			return false
	for path in _track.paths:
		var points: PackedVector3Array = path["points"]
		var width: float = path["width"]
		for i in points.size() - 1:
			var c := Geometry3D.get_closest_point_to_segment(pos, points[i], points[i + 1])
			if Vector2(c.x - pos.x, c.z - pos.z).length() < width / 2.0 + margin:
				return false
	return true


## Lowest ground height under scenery near `y`: the ground plane is y = 0.
func _ground_below(y: float) -> float:
	return minf(0.0, y) - 0.1


## +1 when the outside of the lap (away from the centroid) is right of the start.
func _outside_side() -> float:
	var centroid := Vector3.ZERO
	for p in _track.samples:
		centroid += p
	centroid /= _track.samples.size()
	var toward := centroid - _track.samples[0]
	return -1.0 if toward.dot(_track.right_at(0)) > 0.0 else 1.0


# --- Paint -------------------------------------------------------------------

func _build_paint() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Chequered band: two rows of squares across the full road at the line.
	var half := _track.road_width / 2.0
	var columns := roundi(_track.road_width)
	var square := _track.road_width / columns
	for row in 2:
		for col in columns:
			var color := CHECK_DARK if (row + col) % 2 else CHECK_LIGHT
			var lat := -half + col * square
			_paint_quad(st, (row - 1) * square, row * square, lat, lat + square, color)
	# Grid boxes: a white U in front of each car, open to the back.
	var box_width := minf(2.5, _track.road_width * 0.44 - 0.5)
	var line := 0.18
	for slot in 8:
		var t := _track.grid_transform(slot)
		var index := _track.nearest_index(t.origin)
		var offset := t.origin - _track.samples[index]
		var along := _track.distances[index] + offset.dot(_track.tangents[index])
		if along > _track.length / 2.0:
			along -= _track.length
		var lat := _track.lateral_offset(t.origin, index)
		var front := along + 1.45
		var back := along - 2.1
		var left := lat - box_width / 2.0
		var right := lat + box_width / 2.0
		_paint_quad(st, front - line, front, left, right, CHECK_LIGHT)
		_paint_quad(st, back, front - line, left, left + line, CHECK_LIGHT)
		_paint_quad(st, back, front - line, right - line, right, CHECK_LIGHT)
	var mat := _vertex_color_material()
	mat.roughness = 0.85
	_add_mesh("Paint", st, mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


## A painted patch on the surface between two distances and two lateral
## offsets, cut into pieces of at most 1 m so it follows hills and banks.
func _paint_quad(st: SurfaceTool, from: float, to: float, left: float, right: float, color: Color) -> void:
	var steps := maxi(ceili((to - from) / 1.0), 1)
	var lift := Vector3.UP * PAINT_LIFT
	for s in steps:
		var a := lerpf(from, to, float(s) / steps)
		var b := lerpf(from, to, float(s + 1) / steps)
		var p0 := _surface_at(a, left) + lift
		var p1 := _surface_at(a, right) + lift
		var p2 := _surface_at(b, right) + lift
		var p3 := _surface_at(b, left) + lift
		_quad(st, p0, p1, p2, p3, Vector3.ZERO, color)


# --- Gantry ------------------------------------------------------------------

func _build_gantry(st: SurfaceTool) -> void:
	var frame := _frame_at(0.0)
	var fwd := frame[0]
	var right := frame[1]
	var origin := _track.samples[0]
	var outer := _outer_edge()
	var road_top := -INF
	for lat: float in [-outer, -_track.road_width / 2.0, 0.0, _track.road_width / 2.0, outer]:
		road_top = maxf(road_top, _surface_at(0.0, lat).y)
	var base := Vector3(origin.x, 0.0, origin.z)
	var ground := _ground_below(origin.y)
	var leg_lat := outer + 1.4
	var beam_low := road_top + BEAM_CLEARANCE
	var beam_high := beam_low + 1.2
	var leg_top := beam_high + 1.8

	for side: float in [-1.0, 1.0]:
		var at := base + right * side * leg_lat
		# Leg with a plinth and white bands, like a toy tower.
		_box(st, at + Vector3.UP * (ground + 0.25), right, fwd, Vector3(0.9, 0.25, 0.9), TRIM_COLOR)
		_box(st, at + Vector3.UP * (ground + leg_top) / 2.0, right, fwd,
			Vector3(0.5, (leg_top - ground) / 2.0, 0.5), LEG_COLOR)
		for band_y: float in [road_top + 2.5, road_top + 4.5]:
			_box(st, at + Vector3.UP * band_y, right, fwd, Vector3(0.53, 0.25, 0.53), TRIM_COLOR)
		_box(st, at + Vector3.UP * (leg_top + 0.1), right, fwd, Vector3(0.6, 0.1, 0.6), TRIM_COLOR)
		# Flag pole on top of the leg.
		var pole_top := leg_top + 2.6
		_box(st, at + Vector3.UP * (leg_top + pole_top) / 2.0, right, fwd, Vector3(0.07, (pole_top - leg_top) / 2.0, 0.07), POLE_COLOR)
		_box(st, at + Vector3.UP * (pole_top + 0.1), right, fwd, Vector3(0.12, 0.1, 0.12), TRIM_COLOR)
		_flag_spots.append(at + Vector3.UP * pole_top)

	# Beam across the whole track, outside leg to outside leg.
	var beam_mid := base + Vector3.UP * (beam_low + beam_high) / 2.0
	_box(st, beam_mid, right, fwd, Vector3(leg_lat + 0.5, 0.6, 0.55), BEAM_COLOR)
	_box(st, beam_mid + Vector3.UP * 0.62, right, fwd, Vector3(leg_lat + 0.55, 0.06, 0.6), TRIM_COLOR)

	# Chequered finish banner over the road, above the beam, both faces.
	var banner_half := _track.road_width / 2.0 + 1.0
	var banner_low := beam_high + 0.15
	var banner_high := banner_low + 1.6
	var banner_mid := base + Vector3.UP * (banner_low + banner_high) / 2.0
	_box(st, banner_mid, right, fwd, Vector3(banner_half + 0.15, (banner_high - banner_low) / 2.0 + 0.15, 0.12), TRIM_COLOR)
	var columns := roundi(banner_half * 2.0 / 0.8)
	var cell_w := banner_half * 2.0 / columns
	var cell_h := (banner_high - banner_low) / 2.0
	for face: float in [-1.0, 1.0]:
		var lift := fwd * face * 0.13
		for row in 2:
			for col in columns:
				var color := CHECK_DARK if (row + col) % 2 else CHECK_LIGHT
				var x0 := -banner_half + col * cell_w
				var y0 := banner_low + row * cell_h
				var p := base + lift + Vector3.UP * y0 + right * x0
				_quad(st, p, p + right * cell_w, p + right * cell_w + Vector3.UP * cell_h,
					p + Vector3.UP * cell_h, fwd * face, color)

	# Light housing hanging under the middle of the beam, lamps facing the grid.
	var housing_low := beam_low - 1.9
	var housing := base + Vector3.UP * (housing_low + beam_low + 0.2) / 2.0
	_box(st, housing, right, fwd, Vector3(3.1, (beam_low + 0.2 - housing_low) / 2.0, 0.45), HOUSING_COLOR)
	_box(st, housing + Vector3.UP * ((beam_low + 0.2 - housing_low) / 2.0), right, fwd, Vector3(3.2, 0.08, 0.5), TRIM_COLOR)
	_box(st, housing - Vector3.UP * ((beam_low + 0.2 - housing_low) / 2.0), right, fwd, Vector3(3.2, 0.08, 0.5), TRIM_COLOR)
	var lamp_y := housing_low + 0.95
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.7
	lamp_mesh.height = 1.4
	lamp_mesh.radial_segments = 16
	lamp_mesh.rings = 8
	_lamps = MultiMesh.new()
	_lamps.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.use_custom_data = true
	_lamps.mesh = lamp_mesh
	_lamps.instance_count = LAMP_COUNT
	for i in LAMP_COUNT:
		var lat := (i - (LAMP_COUNT - 1) / 2.0) * 1.95
		var centre := base + right * lat + Vector3.UP * lamp_y - fwd * 0.45
		_lamps.set_instance_transform(i, Transform3D(Basis(), centre))
		# Visor above each lamp.
		_box(st, centre + Vector3.UP * 0.78 - fwd * 0.25, right, fwd, Vector3(0.78, 0.05, 0.35), CHECK_DARK)
	var lamp_material := ShaderMaterial.new()
	lamp_material.shader = load("res://game/tracks/start/lamp.gdshader")
	var lamps := MultiMeshInstance3D.new()
	lamps.name = "Lamps"
	lamps.multimesh = _lamps
	lamps.material_override = lamp_material
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamps)


# --- Grandstand and crowd ----------------------------------------------------

## Builds the grandstand on the outside of the lap, if there is room, and
## returns a transform for every seat that gets a spectator.
func _build_grandstand(st: SurfaceTool) -> Array[Transform3D]:
	var seats: Array[Transform3D] = []
	var outside := _outside_side()
	var spot := _find_stand_spot(outside)
	if spot.is_empty():
		spot = _find_stand_spot(-outside)
	if spot.is_empty():
		push_warning("StartArea: no room for a grandstand near the start")
		return seats
	var along: float = spot["along"]
	var side: float = spot["side"]
	var frame := _frame_at(along)
	var fwd := frame[0]
	var out := frame[1] * side
	var centre := _surface_at(along, 0.0)
	centre.y = 0.0
	var ground := _ground_below(_surface_at(along, 0.0).y)
	var floor_y := maxf(_surface_at(along, _outer_edge() * side).y, 0.0)
	var front := _outer_edge() + STAND_GAP
	var half_len := STAND_LENGTH / 2.0
	var depth := STAND_TIERS * TIER_DEPTH
	var top := floor_y + 0.6 + STAND_TIERS * TIER_RISE

	# Front skirt, stepped tiers, back wall, end walls.
	var skirt_h := floor_y + 0.6 - ground
	_box(st, centre + out * (front + 0.1) + Vector3.UP * (ground + skirt_h / 2.0), fwd, out,
		Vector3(half_len, skirt_h / 2.0, 0.1), BEAM_COLOR)
	for k in STAND_TIERS:
		var tier_top := floor_y + 0.6 + (k + 1) * TIER_RISE
		var mid := front + (k + 0.5) * TIER_DEPTH
		_box(st, centre + out * mid + Vector3.UP * (ground + tier_top) / 2.0, fwd, out,
			Vector3(half_len, (tier_top - ground) / 2.0, TIER_DEPTH / 2.0), TIER_COLORS[k % 2])
		var count := floori(STAND_LENGTH / SEAT_SPACING)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1234 + k
		for s in count:
			if rng.randf() < 0.12:
				continue
			var u := -half_len + (s + 0.5) * STAND_LENGTH / count + rng.randf_range(-0.08, 0.08)
			var pos := centre + fwd * u + out * (mid + rng.randf_range(-0.12, 0.12)) + Vector3.UP * tier_top
			var facing := -out.rotated(Vector3.UP, rng.randf_range(-0.25, 0.25))
			var basis := Basis(Vector3.UP.cross(facing), Vector3.UP, facing).scaled(Vector3.ONE * rng.randf_range(1.0, 1.2))
			seats.append(Transform3D(basis, pos))
	var back := front + depth
	var roof_y := top + 3.0
	_box(st, centre + out * (back + 0.15) + Vector3.UP * (ground + roof_y) / 2.0, fwd, out,
		Vector3(half_len + 0.3, (roof_y - ground) / 2.0, 0.15), STAND_COLOR)
	for end: float in [-1.0, 1.0]:
		_box(st, centre + fwd * end * (half_len + 0.15) + out * (front + depth / 2.0) + Vector3.UP * (ground + top + 0.6) / 2.0,
			fwd, out, Vector3(0.15, (top + 0.6 - ground) / 2.0, depth / 2.0 + 0.1), STAND_COLOR)

	# Striped roof on thin posts, and flags along its front edge.
	var roof_front := front - 0.4
	var stripes := 10
	for i in stripes:
		var u0 := -half_len - 0.3 + i * (STAND_LENGTH + 0.6) / stripes
		var u1 := u0 + (STAND_LENGTH + 0.6) / stripes
		var color: Color = BEAM_COLOR if i % 2 == 0 else TRIM_COLOR
		_box(st, centre + fwd * (u0 + u1) / 2.0 + out * (roof_front + back + 0.3) / 2.0 + Vector3.UP * roof_y,
			fwd, out, Vector3((u1 - u0) / 2.0, 0.14, (back + 0.3 - roof_front) / 2.0), color)
	for u: float in [-half_len + 0.3, -half_len / 3.0, half_len / 3.0, half_len - 0.3]:
		var post := centre + fwd * u + out * (front + 0.15)
		_box(st, post + Vector3.UP * (ground + roof_y) / 2.0, fwd, out, Vector3(0.12, (roof_y - ground) / 2.0, 0.12), TRIM_COLOR)
	for u: float in [-half_len + 1.0, -half_len / 2.0, 0.0, half_len / 2.0, half_len - 1.0]:
		var pole := centre + fwd * u + out * (roof_front + 0.3)
		var pole_top := roof_y + 2.6
		_box(st, pole + Vector3.UP * (roof_y + pole_top) / 2.0, fwd, out, Vector3(0.07, (pole_top - roof_y) / 2.0, 0.07), POLE_COLOR)
		_flag_spots.append(pole + Vector3.UP * pole_top)
	return seats


## Distance round the lap and side for a grandstand with clear ground under
## its whole footprint, or an empty dictionary.
func _find_stand_spot(side: float) -> Dictionary:
	for along: float in [4.0, -4.0, 12.0, -12.0, 20.0, -20.0]:
		var frame := _frame_at(along)
		var fwd := frame[0]
		var out := frame[1] * side
		var centre := _surface_at(along, 0.0)
		var front := _outer_edge() + STAND_GAP - 0.5
		var back := _outer_edge() + STAND_GAP + STAND_TIERS * TIER_DEPTH + 0.5
		var ok := true
		var u := -STAND_LENGTH / 2.0 - 0.5
		while ok and u <= STAND_LENGTH / 2.0 + 0.5:
			for lat: float in [front, (front + back) / 2.0, back]:
				if not _is_clear(centre + fwd * u + out * lat, 1.5):
					ok = false
			u += 2.0
		if ok:
			return {"along": along, "side": side}
	return {}


func _build_crowd(seats: Array[Transform3D]) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	# White instance colours: the Compatibility renderer reads vertex COLOR as
	# black on a MultiMesh without them (Low quality preset).
	multimesh.use_colors = true
	multimesh.mesh = _spectator_mesh()
	multimesh.instance_count = seats.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in seats.size():
		multimesh.set_instance_transform(i, seats[i])
		multimesh.set_instance_color(i, Color.WHITE)
		var shirt: Color = SHIRT_COLORS[rng.randi() % SHIRT_COLORS.size()]
		var lin := shirt.srgb_to_linear()
		multimesh.set_instance_custom_data(i, Color(lin.r, lin.g, lin.b, rng.randf()))
	var material := ShaderMaterial.new()
	material.shader = load("res://game/tracks/start/crowd.gdshader")
	var crowd := MultiMeshInstance3D.new()
	crowd.name = "Crowd"
	crowd.multimesh = multimesh
	crowd.material_override = material
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.visibility_range_end = CROWD_RANGE
	add_child(crowd)


## A blocky spectator about 1.45 m tall facing +Z, feet at the origin. Vertex
## colour marks the parts for crowd.gdshader: red = shirt, green = waving arm,
## blue = head, black = trousers.
func _spectator_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := Vector3.RIGHT
	var z := Vector3.BACK
	_box(st, Vector3(0, 0.25, 0), x, z, Vector3(0.18, 0.25, 0.11), Color.BLACK)
	_box(st, Vector3(0, 0.74, 0), x, z, Vector3(0.22, 0.25, 0.13), Color.RED)
	_box(st, Vector3(0, 1.14, 0.01), x, z, Vector3(0.15, 0.15, 0.15), Color.BLUE)
	for side: float in [-1.0, 1.0]:
		_box(st, Vector3(side * 0.28, 1.17, 0), x, z, Vector3(0.06, 0.25, 0.06), Color.GREEN)
	return st.commit()


# --- Poles and flags ---------------------------------------------------------

## A few free-standing flag poles on the other side of the track from the
## grandstand, where the ground is clear.
func _build_side_poles(st: SurfaceTool) -> void:
	var side := -_outside_side()
	for along: float in [-16.0, -8.0, 10.0, 18.0]:
		var frame := _frame_at(along)
		var lat := (_outer_edge() + 2.5) * side
		var foot := _surface_at(along, lat)
		var ground := _ground_below(foot.y)
		foot.y = 0.0
		if not _is_clear(foot, 2.0):
			continue
		var top := maxf(_surface_at(along, 0.0).y, 0.0) + 7.5
		_box(st, foot + Vector3.UP * (ground + 0.15), frame[0], frame[1], Vector3(0.35, 0.15, 0.35), TRIM_COLOR)
		_box(st, foot + Vector3.UP * (ground + top) / 2.0, frame[0], frame[1], Vector3(0.08, (top - ground) / 2.0, 0.08), POLE_COLOR)
		_box(st, foot + Vector3.UP * (top + 0.1), frame[0], frame[1], Vector3(0.13, 0.1, 0.13), TRIM_COLOR)
		_flag_spots.append(foot + Vector3.UP * top)


func _build_flags() -> void:
	if _flag_spots.is_empty():
		return
	var frame := _frame_at(0.0)
	# One breeze for every flag: mostly across the track so the chase camera
	# sees the cloth face on, a little toward the grid.
	var wind := (frame[1] * 0.92 - frame[0] * 0.4).normalized()
	var basis := Basis(wind, Vector3.UP, wind.cross(Vector3.UP))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _flag_mesh()
	multimesh.instance_count = _flag_spots.size()
	for i in _flag_spots.size():
		multimesh.set_instance_transform(i, Transform3D(basis, _flag_spots[i] + wind * 0.08))
		var color: Color = FLAG_COLORS[i % FLAG_COLORS.size()]
		var lin := color.srgb_to_linear()
		multimesh.set_instance_custom_data(i, Color(lin.r, lin.g, lin.b, float(i % 3)))
	var material := ShaderMaterial.new()
	material.shader = load("res://game/tracks/start/flag.gdshader")
	material.set_shader_parameter("flag_length", FLAG_LENGTH)
	var flags := MultiMeshInstance3D.new()
	flags.name = "Flags"
	flags.multimesh = multimesh
	flags.material_override = material
	flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flags.visibility_range_end = FLAG_RANGE
	add_child(flags)


## Flag cloth along +X from the pole, hanging down from y = 0, cut into strips
## so the vertex shader can ripple it. UV.x runs from the pole to the free end.
func _flag_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 10
	var ny := 3
	for i in nx:
		for j in ny:
			var u0 := float(i) / nx
			var u1 := float(i + 1) / nx
			var v0 := float(j) / ny
			var v1 := float(j + 1) / ny
			var corners := [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]
			var points: Array[Vector3] = []
			for c: Vector2 in corners:
				points.append(Vector3(c.x * FLAG_LENGTH, -c.y * FLAG_HEIGHT, 0.0))
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.BACK)
				st.set_uv(corners[k])
				st.add_vertex(points[k])
	return st.commit()


# --- Mesh building -----------------------------------------------------------

## A box with half extents `half` along x_axis, straight up and z_axis. The
## two axes are level and at right angles to each other.
func _box(st: SurfaceTool, centre: Vector3, x_axis: Vector3, z_axis: Vector3, half: Vector3, color: Color) -> void:
	var ax := x_axis.normalized() * half.x
	var ay := Vector3.UP * half.y
	var az := z_axis.normalized() * half.z
	_add_footprint(centre, x_axis, z_axis, Vector2(half.x, half.z))
	for axis: Vector3 in [ax, ay, az]:
		for sign_: float in [-1.0, 1.0]:
			var n := axis * sign_
			var others: Array[Vector3] = []
			for other: Vector3 in [ax, ay, az]:
				if other != axis:
					others.append(other)
			var c := centre + n
			var u := others[0]
			var v := others[1]
			_quad(st, c - u - v, c + u - v, c + u + v, c - u + v, n.normalized(), color)


func _add_footprint(centre: Vector3, x_axis: Vector3, z_axis: Vector3, half: Vector2) -> void:
	var x := Vector2(x_axis.x, x_axis.z).normalized()
	var z := Vector2(z_axis.x, z_axis.z).normalized()
	var c := Vector2(centre.x, centre.z)
	_footprint_to_local.append(Transform2D(x, z, c).affine_inverse())
	_footprint_half.append(half)
	var reach := half.length()
	_footprint_lo = Vector2(minf(_footprint_lo.x, c.x - reach), minf(_footprint_lo.y, c.y - reach))
	_footprint_hi = Vector2(maxf(_footprint_hi.x, c.x + reach), maxf(_footprint_hi.y, c.y + reach))


## Two triangles from four corners in order, wound so the face looks along
## `normal` (pass zero to use the corners' own upward-facing normal).
func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, normal: Vector3, color: Color) -> void:
	var geometric := (p1 - p0).cross(p2 - p0)
	var n := normal
	if n == Vector3.ZERO:
		n = geometric.normalized()
		if n.y < 0.0:
			n = -n
	# Godot treats clockwise triangles (seen from the front) as front faces.
	var order: Array[Vector3] = [p0, p1, p2, p0, p2, p3]
	if geometric.dot(n) > 0.0:
		order = [p0, p2, p1, p0, p3, p2]
	st.set_color(color)
	st.set_normal(n)
	for p in order:
		st.add_vertex(p)


func _vertex_color_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.6
	return mat


func _add_mesh(mesh_name: String, st: SurfaceTool, material: Material, shadows: GeometryInstance3D.ShadowCastingSetting) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = mesh_name
	mesh.mesh = st.commit()
	mesh.material_override = material
	mesh.cast_shadow = shadows
	add_child(mesh)
