class_name RomeLandmarks
## The Rome set pieces (content plan Part C), on a warm afternoon: a great
## oval arena of stacked arches that the road bends round in front of, an aqueduct of tall
## arches the road runs under, and a piazza with a tiered fountain. Stylised
## and invented, a few big shapes, not architectural copies. Local space:
## the road runs along Z, +X is left of the road.

const TRAVERTINE := Color("e3c9a0")
const TRAVERTINE_SHADE := Color("c9ac80")
const TRAVERTINE_DARK := Color("a88d64")
const SHADOW := Color("6b5640")
const BRICK := Color("c9875a")
const BRICK_DARK := Color("a96c45")
const PAVING := Color("d8c7a8")
const PAVING_DARK := Color("c2af8c")
const MARBLE := Color("f1ece2")

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5


## The hero: an oval arena, three storeys of arches round a solid core with
## an attic band on top; on one side (-X) the top two storeys have crumbled
## to a jagged edge. Placed by scene transform on the outside of a bend, straight ahead of the
## start straight, crumbled side toward the road.
static func arena(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var rx := 27.0
	var rz := 22.0
	var storey := 7.0
	var bays := 36
	# Solid core (the far mesh is the core plus the attic).
	for st: SurfaceTool in [near, far]:
		_oval_wall(st, rx - 1.8, rz - 1.8, 0.0, storey * 3.0 + 3.0, 24 if st == near else 12, TRAVERTINE_SHADE, true, st == near)
	_oval_wall(far, rx, rz, 0.0, storey * 3.0, 12, TRAVERTINE, false, false)
	# Arcades: piers between dark arch openings, a cornice per storey.
	for level in 3:
		var y0 := level * storey
		for k in bays:
			var a := TAU * (k + 0.5) / bays
			var ruined := level > 0 and cos(a) > 0.45 and (level == 2 or cos(a) > 0.75 + 0.05 * (k % 3))
			if ruined:
				continue
			var p := Vector3(cos(a) * rx, 0, sin(a) * rz)
			var tangent := Vector3(-sin(a) * rx, 0, cos(a) * rz).normalized()
			var out := tangent.cross(Vector3.UP)
			var b := Basis(tangent.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, tangent)
			# A pier.
			LandmarkMeshes.box(near, p + Vector3(0, y0 + storey / 2.0, 0) + tangent * 2.0, Vector3(0.7, storey / 2.0, 0.85), TRAVERTINE, b)
			# The arch head over the opening and the dark opening behind.
			LandmarkMeshes.box(near, p + Vector3(0, y0 + storey - 1.0, 0), Vector3(0.6, 1.0, 1.4), TRAVERTINE, b)
			LandmarkMeshes.box(near, p - out * 0.9 + Vector3(0, y0 + storey / 2.0 - 0.6, 0), Vector3(0.1, storey / 2.0 - 0.8, 1.3), SHADOW, b)
		_oval_wall(near, rx + 0.8, rz + 0.8, y0 + storey - 0.1, y0 + storey + 0.5, 36, TRAVERTINE_DARK, false, false,
			func(a: float) -> bool: return not (level > 0 and cos(a) > 0.45))
	# The attic band on the standing side, with little square windows.
	_oval_wall(near, rx + 0.3, rz + 0.3, storey * 3.0, storey * 3.0 + 3.5, 36, TRAVERTINE, false, false,
		func(a: float) -> bool: return cos(a) < 0.3)
	# A wide open square round the arena keeps the street's houses back, so
	# the arena stays in view from the straight and round the bend.
	var feet: Array[Vector3] = [Vector3(0, 0, rx + 16.0)]
	for k in 8:
		var a := TAU * k / 8.0
		feet.append(Vector3(cos(a) * (rx - 6.0), sin(a) * (rz - 6.0), 8.0))
	for i in feet.size():
		feet[i] = Vector3(feet[i].x * s, feet[i].y * s, feet[i].z * s)
	return {"rank": Landmark.Rank.HERO, "near": _scaled(near, s), "far": _scaled(far, s), "footprints": feet}


## A ring wall round an oval of radii rx, rz from y0 to y1 in `sides`
## segments, facing out (and in too when `both`). `keep(angle)` may skip
## segments, for a crumbled side. A lid on top when `lid`.
static func _oval_wall(st: SurfaceTool, rx: float, rz: float, y0: float, y1: float, sides: int, color: Color,
		lid: bool, both: bool, keep := Callable()) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		if keep.is_valid() and not keep.call((a0 + a1) / 2.0):
			continue
		var p0 := Vector3(cos(a0) * rx, 0, sin(a0) * rz)
		var p1 := Vector3(cos(a1) * rx, 0, sin(a1) * rz)
		var out := Vector3(cos((a0 + a1) / 2.0), 0, sin((a0 + a1) / 2.0))
		var c := color.darkened(0.04 * (k % 2))
		PropMeshes._quad(st, p0 + Vector3.UP * y0, p1 + Vector3.UP * y0, p1 + Vector3.UP * y1, p0 + Vector3.UP * y1, c, out)
		if both:
			PropMeshes._quad(st, p0 + Vector3.UP * y0, p1 + Vector3.UP * y0, p1 + Vector3.UP * y1, p0 + Vector3.UP * y1, c.darkened(0.15), -out)
		if lid:
			PropMeshes._tri(st, Vector3.UP * y1, p0 + Vector3.UP * y1, p1 + Vector3.UP * y1, PAVING_DARK, 0.0, Vector3.UP)


static func _scaled(st: SurfaceTool, s: float) -> ArrayMesh:
	var mesh := st.commit()
	if is_equal_approx(s, 1.0):
		return mesh
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] *= s
	arrays[Mesh.ARRAY_VERTEX] = verts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## An aqueduct crossing the road: a long line of tall brick piers and round
## arches with the water channel along the top, running across the road
## (local X). Piers stand only where `clear` keeps them off the road band;
## over the road one wide span carries the channel high above.
static func aqueduct(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var span := 9.0
	var top := 15.0
	var half := 80.0
	var piers: Array[float] = []
	var x := -half
	while x <= half + 0.01:
		if clear.call(Vector2(x, 0.0) * s, 2.6 * s):
			piers.append(x)
		x += span
	for i in piers.size():
		var px := piers[i]
		LandmarkMeshes.box(st, Vector3(px, top / 2.0, 0) * s, Vector3(1.2, top / 2.0, 1.6) * s, BRICK if i % 2 else BRICK_DARK)
		feet.append(Vector3(px * s, 0.0, 2.2 * s))
		if i + 1 < piers.size():
			var nx := piers[i + 1]
			var gap := nx - px
			var mid := (px + nx) / 2.0
			if gap <= span + 0.1:
				ShapeKit.arch(st, Vector3(mid, top - gap / 2.0 - 0.6, 0) * s, (gap / 2.0 - 1.2) * s, (gap / 2.0 - 1.2) * s * 0.9, 0.9 * s, 3.0 * s, BRICK, 6)
			else:
				# The wide span over the road: a flat beam with a shallow arch.
				ShapeKit.arch(st, Vector3(mid, top - 4.0, 0) * s, (gap / 2.0 - 1.2) * s, 2.4 * s, 1.0 * s, 3.0 * s, BRICK_DARK, 8)
	# The channel along the top, with a lip either side and a little water.
	LandmarkMeshes.box(st, Vector3(0, top + 0.6, 0) * s, Vector3(half + 1.5, 0.6, 1.9) * s, TRAVERTINE_SHADE)
	for side: float in [-1.0, 1.0]:
		LandmarkMeshes.box(st, Vector3(0, top + 1.6, side * 1.6) * s, Vector3(half + 1.5, 0.4, 0.3) * s, TRAVERTINE)
	LandmarkMeshes.box(st, Vector3(0, top + 1.25, 0) * s, Vector3(half + 1.2, 0.05, 1.2) * s, Color("7cc7d8"))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "clearance": (top - 4.0) * s}


## A piazza off the road with a tiered marble fountain in a round basin,
## four stone benches and a ring of paving.
static func fountain_piazza(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	ShapeKit.ground_patch(st, Vector3.ZERO, Vector2(18.0, 18.0) * s, 3.0 * s, 0.04, [PAVING, PAVING_DARK], clear,
		func(i: int, j: int) -> int: return (i + j) % 2)
	var basin := 6.5
	for k in 20:
		var a0 := TAU * k / 20.0
		var a1 := TAU * (k + 1) / 20.0
		var p0 := Vector3(cos(a0), 0, sin(a0)) * basin
		var p1 := Vector3(cos(a1), 0, sin(a1)) * basin
		var out := (p0 + p1).normalized()
		LandmarkMeshes.box(st, ((p0 + p1) / 2.0 + Vector3(0, 0.5, 0)) * s, Vector3(0.4, 0.5, p0.distance_to(p1) / 2.0 + 0.1) * s, MARBLE,
			Basis(Vector3.UP, atan2(out.x, out.z) + PI / 2.0))
	PropMeshes._frustum(st, Vector3.ZERO, 1.2 * s, 0.8 * s, 3.0 * s, 10, MARBLE, 0.0)
	PropMeshes._frustum(st, Vector3(0, 3.0, 0) * s, 3.5 * s, 1.0 * s, 0.7 * s, 12, MARBLE, 0.0)
	PropMeshes._frustum(st, Vector3(0, 3.7, 0) * s, 0.6 * s, 0.4 * s, 2.2 * s, 8, MARBLE, 0.0)
	PropMeshes._frustum(st, Vector3(0, 5.9, 0) * s, 1.8 * s, 0.5 * s, 0.5 * s, 10, MARBLE, 0.0)
	PropMeshes._blob(st, Vector3(0, 6.8, 0) * s, Vector3(0.5, 0.7, 0.5) * s, MARBLE, 0.0, 6100, 0.05)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var p := Vector3(cos(a), 0, sin(a)) * 11.0
		if clear.call(Vector2(p.x, p.z) * s, 1.5 * s):
			LandmarkMeshes.box(st, (p + Vector3(0, 0.5, 0)) * s, Vector3(1.6, 0.25, 0.5) * s, TRAVERTINE, Basis(Vector3.UP, -a + PI / 2.0))
	var water := WaterKit.water_material(Color("8fd8e6"), Color("3f9fc0"))
	## Life anchors: the fountain basin's water, where pigeons bathe at the rim.
	var anchors: Array[Dictionary] = [{"at": Vector3(0, 0.75 * s + WaterKit.LEVEL, 0), "radius": (basin - 1.3) * s}]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [Vector3(0, 0, (basin + 1.0) * s)],
		"life_anchors": anchors,
		"extras": [{"name": "Water", "mesh": WaterKit.pool_water(Vector3(0, 0.75, 0) * s, (basin - 0.3) * s, 20), "material": water}]}
