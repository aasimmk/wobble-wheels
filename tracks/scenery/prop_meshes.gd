class_name PropMeshes
## Procedural low-poly scenery meshes for the countryside (phase V3): trees,
## bushes, flower patches, a windmill, a barn, a hot-air balloon, birds and
## butterflies. Flat-shaded faces with sRGB vertex colours, like painted
## wooden toys. Each is a few hundred triangles and takes well under a
## millisecond to build, so they are built per track rather than cached.
##
## Prop meshes (for PropSet / prop.gdshader) mark foliage with UV.x = 1, which
## the shader tints per instance; UV.x = 0 keeps the vertex colour (trunks).
## Scenery colours stay clear of the player colours (red e63946, blue 2f6fde).

const BARK := Color("8b5e3c")
const BARK_DARK := Color("6f4a2f")
const LEAF := Color("5fa83f")
const LEAF_LIGHT := Color("8cc152")
const PINE := Color("2f7d4f")
const PINE_LIGHT := Color("3f9a5c")
const BUSH := Color("4e9a3a")
const STEM := Color("4f7f33")
const FLOWER_HEADS := [Color("fbf8ef"), Color("f6d55c"), Color("f5a6c8"), Color("c3a6e6"), Color("f6a05a")]


## A new mesh for a builder id.
static func get_mesh(id: String) -> Mesh:
	var mesh: Mesh
	match id:
		"tree_round": mesh = tree_round()
		"tree_pine": mesh = tree_pine()
		"tree_small": mesh = tree_small()
		"bush": mesh = bush()
		"flower_patch": mesh = flower_patch()
		"windmill": mesh = windmill_tower()
		"windmill_sails": mesh = windmill_sails()
		"barn": mesh = barn()
		"balloon": mesh = balloon()
		"bird": mesh = bird()
		"butterfly": mesh = butterfly()
		_:
			mesh = _kit_mesh(id)
			if mesh == null:
				push_error("PropMeshes: unknown builder '%s'" % id)
				mesh = BoxMesh.new()
	return mesh


## World and city prop kits keep their own builders, asked in turn. Each
## kit's get_mesh(id) returns null for ids it does not know; a new world
## adds its kit here.
static func _kit_mesh(id: String) -> Mesh:
	for mesh: Mesh in [BeachProps.get_mesh(id), CityProps.get_mesh(id), JungleProps.get_mesh(id),
			SpaceProps.get_mesh(id), ArcticProps.get_mesh(id), LondonProps.get_mesh(id), NewYorkProps.get_mesh(id),
			DesertProps.get_mesh(id), VolcanoProps.get_mesh(id), CandyProps.get_mesh(id), ToyRoomProps.get_mesh(id),
			TokyoProps.get_mesh(id), SydneyProps.get_mesh(id), RomeProps.get_mesh(id), CairoProps.get_mesh(id),
			DinoProps.get_mesh(id), UnderwaterProps.get_mesh(id), DubaiProps.get_mesh(id), AgraProps.get_mesh(id),
			MumbaiProps.get_mesh(id), RioProps.get_mesh(id), SanFranciscoProps.get_mesh(id),
			CityShops.get_mesh(id)]:
		if mesh != null:
			return mesh
	return null


# --- Props -------------------------------------------------------------------

## A broad leafy tree about 5.5 m tall, canopy radius about 2.4 m.
static func tree_round() -> ArrayMesh:
	var st := _begin()
	_frustum(st, Vector3.ZERO, 0.32, 0.2, 2.6, 6, BARK, 0.0)
	_blob(st, Vector3(0, 3.6, 0), Vector3(2.1, 1.75, 2.1), LEAF, 1.0, 11)
	_blob(st, Vector3(0.9, 4.5, 0.4), Vector3(1.35, 1.2, 1.35), LEAF_LIGHT, 1.0, 12)
	_blob(st, Vector3(-0.95, 4.2, -0.5), Vector3(1.3, 1.15, 1.3), LEAF, 1.0, 13)
	return st.commit()


## A pine about 7 m tall: three stacked cones, radius about 2.1 m.
static func tree_pine() -> ArrayMesh:
	var st := _begin()
	_frustum(st, Vector3.ZERO, 0.3, 0.22, 1.4, 6, BARK_DARK, 0.0)
	_frustum(st, Vector3(0, 1.0, 0), 2.05, 0.15, 3.0, 7, PINE, 1.0)
	_frustum(st, Vector3(0, 2.7, 0), 1.6, 0.12, 2.6, 7, PINE_LIGHT, 1.0)
	_frustum(st, Vector3(0, 4.3, 0), 1.1, 0.0, 2.5, 7, PINE, 1.0)
	return st.commit()


## A young lollipop tree about 3 m tall, canopy radius about 1.2 m.
static func tree_small() -> ArrayMesh:
	var st := _begin()
	_frustum(st, Vector3.ZERO, 0.16, 0.11, 1.9, 5, BARK, 0.0)
	_blob(st, Vector3(0, 2.55, 0), Vector3(1.15, 1.05, 1.15), LEAF_LIGHT, 1.0, 21)
	return st.commit()


## A low round bush of three lumps, about 1 m tall and 1.3 m across.
static func bush() -> ArrayMesh:
	var st := _begin()
	_blob(st, Vector3(0, 0.45, 0), Vector3(0.85, 0.6, 0.8), BUSH, 1.0, 31)
	_blob(st, Vector3(0.6, 0.35, 0.3), Vector3(0.6, 0.45, 0.55), LEAF, 1.0, 32)
	_blob(st, Vector3(-0.55, 0.32, -0.25), Vector3(0.55, 0.42, 0.55), BUSH, 1.0, 33)
	return st.commit()


## A patch of wild flowers and grass blades about 2.4 m across.
static func flower_patch() -> ArrayMesh:
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 14:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 1.2
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var head_y := rng.randf_range(0.28, 0.45)
		var color: Color = FLOWER_HEADS[k % FLOWER_HEADS.size()]
		# Stem (both ways round, so it shows from every side).
		_tri(st, base + Vector3(-0.02, 0, 0), base + Vector3(0.02, 0, 0), base + Vector3(0, head_y, 0), STEM, 0.0, Vector3.FORWARD)
		_tri(st, base + Vector3(-0.02, 0, 0), base + Vector3(0.02, 0, 0), base + Vector3(0, head_y, 0), STEM, 0.0, Vector3.BACK)
		# Head: a little star of petals facing up.
		var centre := base + Vector3(0, head_y + 0.02, 0)
		var petals := 5
		for p in petals * 2:
			var a0 := TAU * p / (petals * 2)
			var a1 := TAU * (p + 1) / (petals * 2)
			var r0 := 0.12 if p % 2 == 0 else 0.06
			var r1 := 0.12 if (p + 1) % 2 == 0 else 0.06
			var e0 := base + Vector3(cos(a0) * r0, head_y, sin(a0) * r0)
			var e1 := base + Vector3(cos(a1) * r1, head_y, sin(a1) * r1)
			_tri(st, centre, e0, e1, color, 0.0, Vector3.UP)
	for k in 10:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 1.3
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var side := Vector3(cos(a + 1.3), 0, sin(a + 1.3)) * 0.05
		var tip := base + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.3, 0.5), rng.randf_range(-0.1, 0.1))
		_tri(st, base - side, base + side, tip, LEAF, 0.0, side.cross(Vector3.UP))
		_tri(st, base - side, base + side, tip, LEAF, 0.0, -side.cross(Vector3.UP))
	return st.commit()


# --- Landmarks ----------------------------------------------------------------

const WINDMILL_WALL := Color("f3e9d2")
const WINDMILL_TRIM := Color("2a9d8f")
const WINDMILL_ROOF := Color("3d6f73")
const WOOD := Color("8b5e3c")
const SAIL := Color("fbf8ef")
## Height of the sail hub above the windmill's foot; the hub faces +Z.
const WINDMILL_HUB := Vector3(0, 10.2, 2.0)


## A windmill tower, about 12 m tall and 5 m across at the foot. The sails
## are a separate mesh (windmill_sails) so they can turn.
static func windmill_tower() -> ArrayMesh:
	var st := _begin()
	_frustum(st, Vector3.ZERO, 2.6, 2.75, 0.5, 8, WINDMILL_TRIM, 0.0)
	_frustum(st, Vector3(0, 0.5, 0), 2.45, 1.65, 8.8, 8, WINDMILL_WALL, 0.0)
	_frustum(st, Vector3(0, 5.0, 0), 2.12, 2.08, 0.35, 8, WINDMILL_TRIM, 0.0)
	_frustum(st, Vector3(0, 9.3, 0), 1.95, 1.95, 0.35, 8, WINDMILL_TRIM, 0.0)
	_frustum(st, Vector3(0, 9.65, 0), 1.9, 0.0, 2.8, 8, WINDMILL_ROOF, 0.0)
	# Door and two windows on the +Z face.
	_box(st, Vector3(0, 1.3, 2.38), Vector3(0.55, 0.85, 0.08), Color("6f4a2f"))
	_box(st, Vector3(0, 4.0, 2.05), Vector3(0.35, 0.45, 0.06), Color("3d5a6c"))
	_box(st, Vector3(0, 7.2, 1.8), Vector3(0.3, 0.4, 0.06), Color("3d5a6c"))
	# Axle housing out to the hub.
	_box(st, Vector3(0, WINDMILL_HUB.y, 1.4), Vector3(0.35, 0.35, 0.8), WOOD)
	return st.commit()


## Four sails round the origin in the XY plane (facing +Z), about 7 m long.
static func windmill_sails() -> ArrayMesh:
	var st := _begin()
	_box(st, Vector3(0, 0, 0.15), Vector3(0.45, 0.45, 0.3), WINDMILL_TRIM)
	for k in 4:
		var basis := Basis(Vector3.BACK, TAU * k / 4.0 + 0.3)
		# Spar from the hub to the tip, and the lattice sail on one side of it.
		_box_rotated(st, basis, Vector3(0, 3.7, 0), Vector3(0.12, 3.6, 0.08), WOOD)
		_box_rotated(st, basis, Vector3(0.75, 4.3, -0.02), Vector3(0.62, 2.8, 0.03), SAIL)
		for bar in 5:
			_box_rotated(st, basis, Vector3(0.75, 1.9 + bar * 1.2, 0.03), Vector3(0.66, 0.05, 0.03), WOOD)
	return st.commit()


const BARN_WALL := Color("e9b44c")
const BARN_ROOF := Color("6d4c3d")
const BARN_TRIM := Color("fbf8ef")
const SILO := Color("dcd6c8")
const SILO_ROOF := Color("8fa3ad")
const HAY := Color("e8cf7a")


## A barn about 9 m wide, 12 m deep and 7.5 m tall with a silo and hay
## bales; the big doors face +Z. Fits in a 9 m radius.
static func barn() -> ArrayMesh:
	var st := _begin()
	var w := 4.5
	var d := 6.0
	var eave := 4.6
	var ridge := 7.4
	_box(st, Vector3(0, eave / 2.0, 0), Vector3(w, eave / 2.0, d), BARN_WALL)
	# Gable ends.
	for z: float in [-d, d]:
		var n := Vector3(0, 0, signf(z))
		_tri(st, Vector3(-w, eave, z), Vector3(w, eave, z), Vector3(0, ridge, z), BARN_WALL, 0.0, n)
	# Roof slopes with an overhang.
	for s: float in [-1.0, 1.0]:
		var e0 := Vector3((w + 0.5) * s, eave - 0.35, -d - 0.4)
		var e1 := Vector3((w + 0.5) * s, eave - 0.35, d + 0.4)
		var r0 := Vector3(0, ridge + 0.1, -d - 0.4)
		var r1 := Vector3(0, ridge + 0.1, d + 0.4)
		var n := (e1 - e0).cross(r0 - e0).normalized()
		if n.y < 0.0:
			n = -n
		_quad(st, e0, e1, r1, r0, BARN_ROOF, n)
		_quad(st, e0, e1, r1, r0, BARN_ROOF, -n)
	# Doors with a white cross brace, and a hay loft window.
	_box(st, Vector3(0, 1.75, d + 0.05), Vector3(1.8, 1.75, 0.06), Color("b5652f").lerp(BARN_ROOF, 0.4))
	_box(st, Vector3(0, 1.75, d + 0.12), Vector3(1.85, 0.1, 0.04), BARN_TRIM)
	_box(st, Vector3(0, 1.75, d + 0.12), Vector3(0.1, 1.75, 0.04), BARN_TRIM)
	_box(st, Vector3(0, 3.55, d + 0.12), Vector3(1.85, 0.1, 0.04), BARN_TRIM)
	_box(st, Vector3(0, 5.5, d + 0.05), Vector3(0.7, 0.6, 0.06), Color("4a3a30"))
	for x: float in [-w, w]:
		_box(st, Vector3(x, eave / 2.0, d), Vector3(0.12, eave / 2.0, 0.12), BARN_TRIM)
		_box(st, Vector3(x, eave / 2.0, -d), Vector3(0.12, eave / 2.0, 0.12), BARN_TRIM)
	# Silo beside it.
	_frustum(st, Vector3(w + 2.4, 0, -2.5), 1.8, 1.8, 8.5, 10, SILO, 0.0)
	_blob(st, Vector3(w + 2.4, 8.5, -2.5), Vector3(1.85, 1.3, 1.85), SILO_ROOF, 0.0, 41, 0.0, true)
	# Round hay bales out front.
	for spot: Vector3 in [Vector3(-3.2, 0, d + 3.0), Vector3(-1.6, 0, d + 3.8), Vector3(3.4, 0, d + 2.6)]:
		_drum(st, spot + Vector3.UP * 0.7, 0.7, 1.2, 10, HAY)
	return st.commit()


const BALLOON_STRIPES := [Color("f4a261"), Color("e9c46a"), Color("9d79bc"), Color("2a9d8f"), Color("fbf8ef"), Color("f6bd60")]


## A hot-air balloon about 14 m tall, the basket's floor at the origin.
static func balloon() -> ArrayMesh:
	var st := _begin()
	# Envelope: a lathe of (radius, height) rings, coloured in vertical gores.
	var profile: Array[Vector2] = [Vector2(0.9, 3.6), Vector2(2.4, 5.6), Vector2(4.2, 8.0),
		Vector2(5.0, 10.4), Vector2(4.7, 12.6), Vector2(3.4, 14.2), Vector2(1.4, 15.1), Vector2(0.0, 15.3)]
	var gores := 12
	for g in gores:
		var a0 := TAU * g / gores
		var a1 := TAU * (g + 1) / gores
		var color: Color = BALLOON_STRIPES[g % BALLOON_STRIPES.size()]
		for k in profile.size() - 1:
			var p := profile[k]
			var q := profile[k + 1]
			var v00 := Vector3(cos(a0) * p.x, p.y, sin(a0) * p.x)
			var v01 := Vector3(cos(a1) * p.x, p.y, sin(a1) * p.x)
			var v10 := Vector3(cos(a0) * q.x, q.y, sin(a0) * q.x)
			var v11 := Vector3(cos(a1) * q.x, q.y, sin(a1) * q.x)
			var mid := (v00 + v01 + v10 + v11) / 4.0
			var out := Vector3(mid.x, 0, mid.z).normalized() + Vector3.UP * (q.x - p.x) * -0.3
			if q.x == 0.0:
				_tri(st, v00, v01, v10, color, 0.0, Vector3(mid.x, 1.0, mid.z))
			else:
				_quad(st, v00, v01, v11, v10, color, out)
	# Burner skirt, ropes and the basket.
	_frustum(st, Vector3(0, 2.4, 0), 0.6, 0.9, 1.2, 8, Color("e9c46a"), 0.0)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var top := Vector3(cos(a) * 0.8, 3.6, sin(a) * 0.8)
		var bottom := Vector3(cos(a) * 0.65, 1.1, sin(a) * 0.65)
		_frustum_between(st, bottom, top, 0.04, 4, Color("6f4a2f"))
	_box(st, Vector3(0, 0.55, 0), Vector3(0.7, 0.55, 0.7), Color("a8743f"))
	_box(st, Vector3(0, 1.12, 0), Vector3(0.76, 0.06, 0.76), Color("6f4a2f"))
	return st.commit()


## A bird seen from far off: a small body and two wings. UV.x is -1 on the
## left wing tip, 1 on the right, 0 on the body, for the flapping shader.
static func bird() -> ArrayMesh:
	var st := _begin()
	var color := Color("3d3a4b")
	var body_f := Vector3(0, 0, -0.35)
	var body_b := Vector3(0, 0, 0.3)
	for s: float in [-1.0, 1.0]:
		var tip := Vector3(1.0 * s, 0.1, 0.12)
		var elbow := Vector3(0.45 * s, 0.06, -0.08)
		for face: Vector3 in [Vector3.UP, Vector3.DOWN]:
			_tri_uv(st, [body_f, body_b, elbow], [0.0, 0.0, 0.45 * s], color, face)
			_tri_uv(st, [elbow, body_b, tip], [0.45 * s, 0.0, s], color, face)
	return st.commit()


## A butterfly 0.3 m across: two wing pairs. UV.x is -1 / 1 on the left and
## right wing edges for the flapping shader; the instance colours the wings.
static func butterfly() -> ArrayMesh:
	var st := _begin()
	for s: float in [-1.0, 1.0]:
		var fore: Array[Vector3] = [Vector3(0, 0, -0.06), Vector3(0.16 * s, 0, -0.12),
			Vector3(0.14 * s, 0, 0.06), Vector3(0, 0, 0.03)]
		var hind: Array[Vector3] = [Vector3(0, 0, 0.0), Vector3(0.1 * s, 0, 0.05),
			Vector3(0.06 * s, 0, 0.13), Vector3(0, 0, 0.06)]
		for wing: Array[Vector3] in [fore, hind]:
			for face: Vector3 in [Vector3.UP, Vector3.DOWN]:
				_tri_uv(st, [wing[0], wing[1], wing[2]], [0.0, s, s], Color.WHITE, face)
				_tri_uv(st, [wing[0], wing[2], wing[3]], [0.0, s, 0.0], Color.WHITE, face)
	return st.commit()


# --- Building helpers -----------------------------------------------------------

## While above 0, every face the helpers add is self-lit (UV.y, read by
## prop.gdshader): set it round neon signs and lit windows, then back to 0.
## _begin() resets it.
static var glow := 0.0


static func _begin() -> SurfaceTool:
	glow = 0.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## A triangle with its own UV.x per corner, facing along `out`.
static func _tri_uv(st: SurfaceTool, v: Array[Vector3], u: Array[float], color: Color, out: Vector3) -> void:
	var order := [0, 1, 2]
	var n := (v[1] - v[0]).cross(v[2] - v[0])
	if n.dot(out) > 0.0:
		order = [0, 2, 1]
	st.set_color(color)
	st.set_normal(out.normalized())
	for k: int in order:
		st.set_uv(Vector2(u[k], glow))
		st.add_vertex(v[k])


## One flat triangle facing roughly along `out`; `tint` goes in UV.x.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, tint: float, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	# Godot treats clockwise triangles (seen from the front) as front faces.
	if n.dot(out) > 0.0:
		var t := b
		b = c
		c = t
		n = -n
	st.set_color(color)
	st.set_normal(-n.normalized())
	st.set_uv(Vector2(tint, glow))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, out: Vector3, tint := 0.0) -> void:
	_tri(st, a, b, c, color, tint, out)
	_tri(st, a, c, d, color, tint, out)


## A lumpy low-poly ball: an icosahedron with its corners pushed in and out,
## scaled to `radii`. `seed_` picks the lumps. `dome` keeps only the top half.
static func _blob(st: SurfaceTool, centre: Vector3, radii: Vector3, color: Color, tint: float, seed_: int, lumpiness := 0.16, dome := false) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var faces := [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var points: Array[Vector3] = []
	for v in verts:
		var unit := v.normalized()
		if dome:
			unit.y = maxf(unit.y, 0.0)
		points.append(centre + unit * radii * (1.0 + rng.randf_range(-lumpiness, lumpiness)))
	for f: Array in faces:
		var a := points[f[0]]
		var b := points[f[1]]
		var c := points[f[2]]
		var mid := (a + b + c) / 3.0
		# Faces turned up catch a lighter shade, like sunlit leaves.
		var up := clampf((mid - centre).normalized().y, -1.0, 1.0)
		var shade := color.lightened(0.08 * maxf(up, 0.0)).darkened(0.12 * maxf(-up, 0.0))
		_tri(st, a, b, c, shade, tint, mid - centre)


## A tapered cylinder (or cone when r1 is 0) standing on `base`.
static func _frustum(st: SurfaceTool, base: Vector3, r0: float, r1: float, height: float, sides: int, color: Color, tint: float) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var b0 := base + d0 * r0
		var b1 := base + d1 * r0
		var t0 := base + d0 * r1 + Vector3.UP * height
		var t1 := base + d1 * r1 + Vector3.UP * height
		var out := (d0 + d1).normalized()
		if r1 <= 0.0:
			_tri(st, b0, b1, t0, color, tint, out + Vector3.UP * (r0 / height))
		else:
			_quad(st, b0, b1, t1, t0, color, out, tint)
			_tri(st, base + Vector3.UP * height, t0, t1, color, tint, Vector3.UP)
		_tri(st, base, b0, b1, color.darkened(0.2), tint, Vector3.DOWN)


## A thin pole from a to b.
static func _frustum_between(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, sides: int, color: Color) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var other := axis.cross(side)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := side * cos(a0) + other * sin(a0)
		var d1 := side * cos(a1) + other * sin(a1)
		_quad(st, a + d0 * radius, a + d1 * radius, b + d1 * radius, b + d0 * radius, color, d0 + d1)


## A drum lying on its side along X (a hay bale), centred on `centre`.
static func _drum(st: SurfaceTool, centre: Vector3, radius: float, width: float, sides: int, color: Color) -> void:
	var half := Vector3(width / 2.0, 0, 0)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(0, cos(a0), sin(a0)) * radius
		var d1 := Vector3(0, cos(a1), sin(a1)) * radius
		_quad(st, centre - half + d0, centre - half + d1, centre + half + d1, centre + half + d0, color, d0 + d1)
		_tri(st, centre + half, centre + half + d0, centre + half + d1, color.lightened(0.15), 0.0, Vector3.RIGHT)
		_tri(st, centre - half, centre - half + d0, centre - half + d1, color.lightened(0.15), 0.0, Vector3.LEFT)


## Axis-aligned box of half-size `half` at `centre`.
static func _box(st: SurfaceTool, centre: Vector3, half: Vector3, color: Color) -> void:
	_box_rotated(st, Basis(), centre, half, color)


## A box of half-size `half` at `centre`, both turned by `basis` about the origin.
static func _box_rotated(st: SurfaceTool, basis: Basis, centre: Vector3, half: Vector3, color: Color) -> void:
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var c := basis * centre
	for a in 3:
		var n: Vector3 = basis * axes[a]
		var u: Vector3 = basis * axes[(a + 1) % 3] * half[(a + 1) % 3]
		var v: Vector3 = basis * axes[(a + 2) % 3] * half[(a + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var f := c + n * s * half[a]
			_quad(st, f - u - v, f + u - v, f + u + v, f - u + v, color, n * s)
