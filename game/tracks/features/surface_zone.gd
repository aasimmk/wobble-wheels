class_name SurfaceZone
extends TrackFeature
## A stretch of road with a different surface (content plan A2): ice, sand,
## mud, cobblestones or jelly, from a SurfaceDef in game/tracks/features/surfaces/.
## `distance` is where it starts, `length` how far it runs along the lap and
## `offset` the centre of the covered strip (right of the centre line).
##
## Two rules keep it fair for young players, enforced in plan():
## - it never covers the full road width: a plain lane at least PLAIN_LANE
##   wide always stays open (the zone is narrowed, with a warning);
## - it never sits in a corner tighter than the track's median corner radius
##   (the zone is refused, with a warning, and does nothing).
##
## The track checks every attached car against its zones each tick and sets
## Car.surface_mods; nothing here touches the car's physics directly.

## Narrowest plain lane a zone leaves beside it, in metres: more than a car
## (about 1.6 m) with room to steer.
const PLAIN_LANE := 3.0
## A zone narrowed below this is dropped instead.
const MIN_WIDTH := 1.5
## How far above or below the road a car still counts as on the zone, so a
## zone on the lower road does not catch cars on a bridge above.
const HEIGHT_REACH := 2.0
## Lift above the road surface for the tinted patch (the road sits at 0.02).
const LIFT := 0.035
## Mud patch outline: row length in metres, and how far the sides wave in,
## as a share of the half width.
const MUD_ROW := 0.5
const MUD_WOBBLE := 0.22

@export var surface: SurfaceDef
## Metres along the lap.
@export var length := 20.0
## Metres across, centred on `offset`.
@export var width := 5.0

## Set by plan(): false when the zone was refused (tight corner, no surface).
var active := false
## Set by plan(): the covered strip in metres right of the centre line, after
## the plain-lane rule.
var lane_from := 0.0
var lane_to := 0.0


func plan(track: Track) -> void:
	active = false
	if surface == null:
		push_warning("SurfaceZone at %.0f m has no surface; ignored" % distance)
		return
	var tightest := tightest_radius(track)
	var median := track.median_corner_radius()
	if tightest < median:
		push_warning("SurfaceZone '%s' at %.0f m sits in a %.0f m corner, tighter than the track's median corner radius %.0f m; refused"
			% [surface.id, distance, tightest, median])
		return
	var half := track.road_width / 2.0
	var lo := clampf(offset - width / 2.0, -half, half)
	var hi := clampf(offset + width / 2.0, -half, half)
	var gap_left := lo + half
	var gap_right := half - hi
	if maxf(gap_left, gap_right) < PLAIN_LANE:
		if gap_right >= gap_left:
			hi = half - PLAIN_LANE
		else:
			lo = -half + PLAIN_LANE
		push_warning("SurfaceZone '%s' at %.0f m left no plain lane; narrowed to %.1f m" % [surface.id, distance, hi - lo])
	if hi - lo < MIN_WIDTH:
		push_warning("SurfaceZone '%s' at %.0f m is too narrow after keeping a plain lane; refused" % [surface.id, distance])
		return
	lane_from = lo
	lane_to = hi
	active = true


## Widest plain lane left beside the zone, in metres (0 when inactive).
func plain_lane(track: Track) -> float:
	if not active:
		return track.road_width
	var half := track.road_width / 2.0
	return maxf(lane_from + half, half - lane_to)


## Tightest corner radius along the zone (and a sample either side), metres.
func tightest_radius(track: Track) -> float:
	var tightest := INF
	for i in _indices(track, 1):
		var curvature := absf(track.curvature_at(i, 3))
		if curvature > 0.0:
			tightest = minf(tightest, 1.0 / curvature)
	return tightest


## True if `pos` (matched to sample `index`) is on the zone.
func contains(track: Track, pos: Vector3, index: int) -> bool:
	if not active:
		return false
	if fposmod(track.progress_at(pos, index) - distance, track.length) > length:
		return false
	var lateral := track.lateral_offset(pos, index)
	if lateral < lane_from or lateral > lane_to:
		return false
	return absf(pos.y - Car.BALL_RADIUS - track.surface_point(index, lateral).y) < HEIGHT_REACH


func build(track: Track) -> Node3D:
	if not active:
		return null
	var root := SurfacePatch.new()
	root.surface = surface
	root.add_child(_patch(track))
	return root


## Sample indices the zone covers, plus `pad` either side.
func _indices(track: Track, pad: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var n := track.sample_count()
	var first := track.index_at_distance(distance)
	var steps := ceili(length / track.sample_spacing)
	for k in range(-pad, steps + pad + 1):
		out.append(posmod(first + k, n))
	return out


## A flat tinted strip on the road surface, following banks and hills.
## Mud (a splash surface) gets a soft outline instead of a rectangle: see
## _mud_half().
func _patch(track: Track) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := track.sample_count()
	var first := track.index_at_distance(distance)
	var span := ceili(length / track.sample_spacing) * track.sample_spacing
	var step := MUD_ROW if surface.splash else track.sample_spacing
	var rows := maxi(roundi(span / step), 1)
	var columns := maxi(ceili((lane_to - lane_from) / 2.0), 1)
	var centre := (lane_from + lane_to) / 2.0
	var half := (lane_to - lane_from) / 2.0
	for r in rows:
		var s0 := span * r / rows
		var s1 := span * (r + 1) / rows
		var e0 := Vector2(lane_from, lane_to)
		var e1 := e0
		if surface.splash:
			e0 = _mud_edges(s0, span, centre, half)
			e1 = _mud_edges(s1, span, centre, half)
		for c in columns:
			var t0 := float(c) / columns
			var t1 := float(c + 1) / columns
			var la0 := lerpf(e0.x, e0.y, t0)
			var la1 := lerpf(e0.x, e0.y, t1)
			var lb0 := lerpf(e1.x, e1.y, t0)
			var lb1 := lerpf(e1.x, e1.y, t1)
			var a0 := _point(track, first, n, s0, la0)
			var a1 := _point(track, first, n, s0, la1)
			var b0 := _point(track, first, n, s1, lb0)
			var b1 := _point(track, first, n, s1, lb1)
			var normal := (b0 - a0).cross(a1 - a0)
			if normal.length_squared() < 0.000001:
				normal = (b1 - a1).cross(b0 - a1)
			normal = normal.normalized()
			if normal.y < 0.0:
				normal = -normal
			st.set_normal(normal)
			var along_a := track.distances[first] + s0
			var along_b := track.distances[first] + s1
			var uvs := [Vector2(la0, along_a), Vector2(lb0, along_b), Vector2(la1, along_a),
				Vector2(la1, along_a), Vector2(lb0, along_b), Vector2(lb1, along_b)]
			var verts := [a0, b0, a1, a1, b0, b1]
			for v in 6:
				st.set_uv(uvs[v])
				st.add_vertex(verts[v])
	var mat: Material
	if surface.pattern:
		var shaded := ShaderMaterial.new()
		shaded.shader = surface.pattern
		shaded.set_shader_parameter("base_color", surface.color)
		mat = shaded
	else:
		var plain := StandardMaterial3D.new()
		plain.albedo_color = surface.color
		plain.roughness = surface.roughness
		mat = plain
	var mesh := MeshInstance3D.new()
	mesh.name = "Patch"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh



## The road surface point `along` metres into the zone, `lateral` metres right
## of the centre line, lifted above the road. Between samples it interpolates.
func _point(track: Track, first: int, n: int, along: float, lateral: float) -> Vector3:
	var k := along / track.sample_spacing
	var whole := floori(k)
	var i := posmod(first + whole, n)
	var j := posmod(i + 1, n)
	var a := track.surface_point(i, lateral)
	var b := track.surface_point(j, lateral)
	return a.lerp(b, k - whole) + Vector3.UP * LIFT


## Left and right edge (metres right of the centre line) of a mud patch
## `along` metres into a zone `span` long: rounded ends and gently wavy sides,
## always inside the zone's rectangle. The waves are seeded by the zone's
## distance, so a patch looks the same every race and in both views.
func _mud_edges(along: float, span: float, centre: float, half: float) -> Vector2:
	var end := minf(along, span - along)
	var radius := minf(half * 1.2, span / 2.0)
	var round_k := 1.0
	if end < radius:
		var t := (radius - end) / radius
		round_k = sqrt(maxf(1.0 - t * t, 0.0))
	var phase := distance * 0.37
	var left := 1.0 - MUD_WOBBLE * (0.5 + 0.5 * sin(along * 0.9 + phase) * cos(along * 0.37 + phase * 1.7))
	var right := 1.0 - MUD_WOBBLE * (0.5 + 0.5 * sin(along * 0.8 + phase * 2.3) * cos(along * 0.41 + phase))
	return Vector2(centre - half * round_k * left, centre + half * round_k * right)
