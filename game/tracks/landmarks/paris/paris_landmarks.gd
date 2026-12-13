class_name ParisLandmarks
## The Paris landmarks (content plan Part C), stylised and low-poly: shapes a
## child recognises, not architectural copies. In daylight only, with no
## light show. Built in code with PropMeshes helpers; see LandmarkMeshes for
## what each returns. Local space: origin at ground level, -Z is the front
## (toward oncoming cars when snapped to the lap), the road runs along Z.

const IRON := Color("9a6a4f")
const IRON_LIGHT := Color("b5825f")
const IRON_DARK := Color("6f4a37")
const STONE := Color("eadfc6")
const STONE_SHADE := Color("d3c5a6")
const STONE_DARK := Color("b9aa8a")
const WHITE_STONE := Color("f6f2e8")
const ROOF_GREY := Color("8a96a3")
const GRASS := Color("7fb069")
const GRASS_DARK := Color("5f9a52")
const TREE := Color("4f8f45")
const QUAY := Color("cbbf9f")
const RAIL := Color("3d4852")


## The hero landmark: an iron lattice tower on four splayed legs, joined by
## arches the road drives under. About 92 m tall; legs 17 m out from the
## middle each way, so a road up to 11 m wide with 4 m verges and its walls
## passes between them with room to spare.
static func iron_tower(size: float) -> Dictionary:
	var st := PropMeshes._begin()
	var s := size
	# Corner squares (half size) at each level: base, first deck, second deck, top.
	var levels: Array[Vector2] = [Vector2(0.0, 17.0), Vector2(22.0, 10.5), Vector2(50.0, 5.0), Vector2(82.0, 1.6)]
	# Each leg is a square lattice column from its base corner to the first deck.
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var base := Vector3(cx * 17.0, 0.0, cz * 17.0) * s
			var top := Vector3(cx * 10.5, 22.0, cz * 10.5) * s
			_lattice_column(st, base, 3.0 * s, top, 1.6 * s, 4, IRON)
			# Stone footing under each leg.
			PropMeshes._box(st, base + Vector3(0, 0.6, 0) * s, Vector3(3.6, 0.6, 3.6) * s, STONE_SHADE)
	# Arches between neighbouring legs, on all four faces.
	for face in 4:
		var dir := Vector3(1, 0, 0) if face % 2 == 0 else Vector3(0, 0, 1)
		var out := Vector3(0, 0, 1) if face % 2 == 0 else Vector3(1, 0, 0)
		var sign := 1.0 if face < 2 else -1.0
		var prev := Vector3.ZERO
		var segments := 9
		for k in segments + 1:
			var t := float(k) / segments
			var along := lerpf(-12.6, 12.6, t)
			var y := 6.0 + 10.0 * sin(t * PI)
			# Each arch rides on the leg faces, which lean in as they rise.
			var inset := lerpf(15.0, 12.0, (y - 6.0) / 10.0)
			var p := (dir * along + out * sign * inset + Vector3.UP * y) * s
			if k > 0:
				LandmarkMeshes.strut(st, prev, p, 0.55 * s, IRON_LIGHT)
			prev = p
	# First deck: a deep band right round, then the open lattice up to the second.
	_deck(st, 22.0 * s, 11.6 * s, 1.4 * s)
	_tier(st, levels[1], levels[2], s, 6)
	_deck(st, 50.0 * s, 5.8 * s, 1.0 * s)
	_tier(st, levels[2], levels[3], s, 6)
	# Top: a small lookout cabin, a cap and a mast.
	PropMeshes._box(st, Vector3(0, 83.2, 0) * s, Vector3(2.2, 1.2, 2.2) * s, IRON_DARK)
	PropMeshes._frustum(st, Vector3(0, 84.4, 0) * s, 2.0 * s, 0.6 * s, 2.4 * s, 8, IRON_LIGHT, 0.0)
	LandmarkMeshes.strut(st, Vector3(0, 86.6, 0) * s, Vector3(0, 93.0, 0) * s, 0.18 * s, IRON_DARK)
	var near := st.commit()

	# Far LOD: solid tapered shapes in the same colours.
	var far := PropMeshes._begin()
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			LandmarkMeshes.strut(far, Vector3(cx * 17.0, 0.0, cz * 17.0) * s, Vector3(cx * 10.5, 22.0, cz * 10.5) * s, 2.2 * s, IRON)
	PropMeshes._box(far, Vector3(0, 22.0, 0) * s, Vector3(11.6, 1.4, 11.6) * s, IRON_DARK)
	_solid_tier(far, levels[1], levels[2], s)
	PropMeshes._box(far, Vector3(0, 50.0, 0) * s, Vector3(5.8, 1.0, 5.8) * s, IRON_DARK)
	_solid_tier(far, levels[2], levels[3], s)
	LandmarkMeshes.strut(far, Vector3(0, 82.0, 0) * s, Vector3(0, 93.0, 0) * s, 0.4 * s, IRON_DARK)

	var feet: Array[Vector3] = []
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			feet.append(Vector3(cx * 17.0 * s, cz * 17.0 * s, 4.0 * s))
	return {"rank": Landmark.Rank.HERO, "near": near, "far": far.commit(), "footprints": feet, "clearance": 9.0 * s}


## Four corner posts from a square of half size r0 at `a` to r1 at `b`, with
## a ring and an X brace on each face every level.
static func _lattice_column(st: SurfaceTool, a: Vector3, r0: float, b: Vector3, r1: float, rings: int, color: Color) -> void:
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var rows: Array[Array] = []
	for k in rings + 1:
		var t := float(k) / rings
		var c := a.lerp(b, t)
		var r := lerpf(r0, r1, t)
		var row: Array[Vector3] = []
		for q in corners:
			row.append(c + Vector3(q.x * r, 0.0, q.y * r))
		rows.append(row)
	for q in 4:
		LandmarkMeshes.strut(st, rows[0][q], rows[rings][q], 0.42 * r0 / 3.0 + 0.2, color)
	for k in range(1, rings + 1):
		for q in 4:
			var p0: Vector3 = rows[k - 1][q]
			var p1: Vector3 = rows[k - 1][(q + 1) % 4]
			var q0: Vector3 = rows[k][q]
			var q1: Vector3 = rows[k][(q + 1) % 4]
			LandmarkMeshes.strut(st, q0, q1, 0.16, color.darkened(0.1))
			LandmarkMeshes.strut(st, p0, q1, 0.12, color.lightened(0.08))
			LandmarkMeshes.strut(st, p1, q0, 0.12, color.lightened(0.08))


## The open lattice between two decks: four corner columns leaning in, braced.
static func _tier(st: SurfaceTool, lo: Vector2, hi: Vector2, s: float, rings: int) -> void:
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var a := Vector3(cx * lo.y * 0.82, lo.x, cz * lo.y * 0.82) * s
			var b := Vector3(cx * hi.y * 0.8, hi.x, cz * hi.y * 0.8) * s
			_lattice_column(st, a, lo.y * 0.18 * s, b, maxf(hi.y * 0.2, 0.35) * s, rings / 2, IRON)
	# Cross bracing between the columns on each face.
	for k in rings:
		var t0 := float(k) / rings
		var t1 := float(k + 1) / rings
		var y0 := lerpf(lo.x, hi.x, t0)
		var y1 := lerpf(lo.x, hi.x, t1)
		var r0 := lerpf(lo.y, hi.y, t0) * 0.82
		var r1 := lerpf(lo.y, hi.y, t1) * 0.82
		for face in 4:
			var a0 := _square_corner(face, r0, y0) * s
			var a1 := _square_corner(face + 1, r0, y0) * s
			var b0 := _square_corner(face, r1, y1) * s
			var b1 := _square_corner(face + 1, r1, y1) * s
			LandmarkMeshes.strut(st, a0, b1, 0.14 * s, IRON_LIGHT)
			LandmarkMeshes.strut(st, a1, b0, 0.14 * s, IRON_LIGHT)
			LandmarkMeshes.strut(st, b0, b1, 0.16 * s, IRON_DARK)


static func _solid_tier(st: SurfaceTool, lo: Vector2, hi: Vector2, s: float) -> void:
	for face in 4:
		var a0 := _square_corner(face, lo.y * 0.9, lo.x) * s
		var a1 := _square_corner(face + 1, lo.y * 0.9, lo.x) * s
		var b0 := _square_corner(face, hi.y, hi.x) * s
		var b1 := _square_corner(face + 1, hi.y, hi.x) * s
		var out := ((a0 + a1) * 0.5)
		out.y = 0.0
		PropMeshes._quad(st, a0, a1, b1, b0, IRON, out)


static func _square_corner(index: int, r: float, y: float) -> Vector3:
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var q := corners[posmod(index, 4)]
	return Vector3(q.x * r, y, q.y * r)


## A deck: a hollow square band (the road below stays open above).
static func _deck(st: SurfaceTool, y: float, half: float, depth: float) -> void:
	var w := half * 0.18
	for side in 4:
		var along := Vector3(1, 0, 0) if side % 2 == 0 else Vector3(0, 0, 1)
		var out := Vector3(0, 0, 1) if side % 2 == 0 else Vector3(1, 0, 0)
		var sign := 1.0 if side < 2 else -1.0
		var centre := out * sign * (half - w) + Vector3.UP * y
		var size := along * half + out * w + Vector3.UP * depth * 0.5
		PropMeshes._box(st, centre, Vector3(absf(size.x), size.y, absf(size.z)), IRON_DARK)
		# A lighter railing strip along the top edge.
		PropMeshes._box(st, centre + Vector3.UP * (depth * 0.5 + 0.35), Vector3(absf(size.x), 0.35, absf(size.z)), IRON_LIGHT)


## A triumphal arch: two stone piers, a great vaulted opening, a deep cornice
## and attic, and smaller cross vaults through the piers. About 30 m tall.
## It stands in the middle of a sweeping bend, never on the road.
static func triumph_arch(size: float) -> Dictionary:
	var st := PropMeshes._begin()
	var s := size
	var w := 13.0  # half width
	var d := 6.5  # half depth
	var vault := 5.0  # half width of the opening
	var spring := 12.0  # height where the vault starts to curve
	# Plinth.
	PropMeshes._box(st, Vector3(0, 0.6, 0) * s, Vector3(w + 1.0, 0.6, d + 1.0) * s, STONE_DARK)
	# Piers, each with a smaller cross arch through it (left to right).
	for side: float in [-1.0, 1.0]:
		var cx := side * (vault + (w - vault) / 2.0)
		var pw := (w - vault) / 2.0
		# Below the small arch: the pier's front and back legs.
		for z: float in [-1.0, 1.0]:
			PropMeshes._box(st, Vector3(cx, 4.6, z * (d - 1.4)) * s, Vector3(pw, 3.4, 1.4) * s, STONE)
		PropMeshes._box(st, Vector3(cx, 14.5, 0) * s, Vector3(pw, 6.5, d) * s, STONE)
		# Relief panels and a frieze band on the outer faces.
		for z: float in [-1.0, 1.0]:
			PropMeshes._box(st, Vector3(cx, 14.0, z * (d + 0.15)) * s, Vector3(pw * 0.7, 3.2, 0.15) * s, STONE_SHADE)
	# The vault: a curved soffit from pier to pier, in steps.
	var steps := 10
	for k in steps:
		var a0 := PI * k / steps
		var a1 := PI * (k + 1) / steps
		var p0 := Vector3(-cos(a0) * vault, spring + sin(a0) * vault, 0)
		var p1 := Vector3(-cos(a1) * vault, spring + sin(a1) * vault, 0)
		var mid := (p0 + p1) * 0.5
		var inward := Vector3(-mid.x, spring - mid.y, 0).normalized()
		PropMeshes._quad(st, (p0 + Vector3(0, 0, -d)) * s, (p1 + Vector3(0, 0, -d)) * s,
			(p1 + Vector3(0, 0, d)) * s, (p0 + Vector3(0, 0, d)) * s, STONE_SHADE, inward)
	for side: float in [-1.0, 1.0]:
		PropMeshes._quad(st, Vector3(side * vault, 0, -d) * s, Vector3(side * vault, 0, d) * s,
			Vector3(side * vault, spring, d) * s, Vector3(side * vault, spring, -d) * s, STONE_SHADE, Vector3(-side, 0, 0))
	# Spandrels: fill between the vault and the cornice on the front and back.
	for z: float in [-1.0, 1.0]:
		for k in steps:
			var a0 := PI * k / steps
			var a1 := PI * (k + 1) / steps
			var p0 := Vector3(-cos(a0) * vault, spring + sin(a0) * vault, z * d)
			var p1 := Vector3(-cos(a1) * vault, spring + sin(a1) * vault, z * d)
			var t0 := Vector3(p0.x, 21.0, z * d)
			var t1 := Vector3(p1.x, 21.0, z * d)
			PropMeshes._quad(st, p0 * s, p1 * s, t1 * s, t0 * s, STONE, Vector3(0, 0, z))
	# Lintel band, cornice and attic on top.
	PropMeshes._box(st, Vector3(0, 22.0, 0) * s, Vector3(w, 1.0, d) * s, STONE_SHADE)
	PropMeshes._box(st, Vector3(0, 23.5, 0) * s, Vector3(w + 0.6, 0.5, d + 0.6) * s, STONE_DARK)
	PropMeshes._box(st, Vector3(0, 26.5, 0) * s, Vector3(w - 0.2, 2.5, d - 0.2) * s, STONE)
	PropMeshes._box(st, Vector3(0, 29.2, 0) * s, Vector3(w, 0.25, d) * s, STONE_DARK)
	# A ring of little flags on top: a friendly touch, not a copy of any statue.
	var flag_colors: Array[Color] = [Color("2f6fde"), WHITE_STONE, Color("e9c46a")]
	for k in 5:
		var x := lerpf(-w + 2.0, w - 2.0, k / 4.0)
		LandmarkMeshes.strut(st, Vector3(x, 29.4, 0) * s, Vector3(x, 33.0, 0) * s, 0.08 * s, RAIL)
		PropMeshes._quad(st, Vector3(x, 32.9, 0) * s, Vector3(x + 1.6, 32.6, 0) * s, Vector3(x + 1.6, 31.6, 0) * s, Vector3(x, 31.8, 0) * s,
			flag_colors[k % flag_colors.size()], Vector3(0, 0, 1))
	var pad: Array[Vector3] = [Vector3(0, 0, 15.0 * s)]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": pad}


## A white domed church on a green hill, seen across the city: a round hill,
## a long nave, a tall central dome on a drum, two small domes and a tower.
static func hill_basilica(size: float) -> Dictionary:
	var st := PropMeshes._begin()
	var s := size
	PropMeshes._blob(st, Vector3(0, -6, 0) * s, Vector3(46, 22, 40) * s, GRASS, 0.0, 41, 0.08, true)
	# Trees dotted on the slopes, part of the same mesh.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 16:
		var a := rng.randf() * TAU
		var r := rng.randf_range(18.0, 38.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 0.85)
		var h := 22.0 * sqrt(maxf(1.0 - pow(r / 46.0, 2.0), 0.0)) - 7.0
		PropMeshes._blob(st, (p + Vector3(0, h + 2.0, 0)) * s, Vector3(2.4, 2.6, 2.4) * s, TREE if k % 2 else GRASS_DARK, 0.0, 300 + k, 0.2)
	var top := 15.5
	PropMeshes._box(st, Vector3(0, top + 5.0, 2.0) * s, Vector3(7.0, 5.0, 11.0) * s, WHITE_STONE)
	PropMeshes._box(st, Vector3(0, top + 3.5, -10.5) * s, Vector3(5.0, 3.5, 2.0) * s, WHITE_STONE)
	# Central drum and dome.
	PropMeshes._frustum(st, Vector3(0, top + 10.0, 0) * s, 5.2 * s, 5.2 * s, 5.0 * s, 12, WHITE_STONE, 0.0)
	PropMeshes._blob(st, Vector3(0, top + 15.0, 0) * s, Vector3(5.4, 7.5, 5.4) * s, WHITE_STONE, 0.0, 5, 0.0, true)
	PropMeshes._frustum(st, Vector3(0, top + 22.3, 0) * s, 1.0 * s, 0.6 * s, 2.4 * s, 8, WHITE_STONE, 0.0)
	PropMeshes._frustum(st, Vector3(0, top + 24.7, 0) * s, 0.7 * s, 0.0, 1.8 * s, 6, STONE_DARK, 0.0)
	for x: float in [-5.5, 5.5]:
		PropMeshes._frustum(st, Vector3(x, top + 10.0, -7.0) * s, 2.0 * s, 2.0 * s, 2.0 * s, 10, WHITE_STONE, 0.0)
		PropMeshes._blob(st, Vector3(x, top + 12.0, -7.0) * s, Vector3(2.1, 3.0, 2.1) * s, WHITE_STONE, 0.0, 8, 0.0, true)
	# Bell tower at the back.
	PropMeshes._box(st, Vector3(0, top + 12.0, 12.5) * s, Vector3(2.6, 12.0, 2.6) * s, WHITE_STONE)
	PropMeshes._blob(st, Vector3(0, top + 24.0, 12.5) * s, Vector3(2.5, 4.0, 2.5) * s, WHITE_STONE, 0.0, 9, 0.0, true)
	var pad: Array[Vector3] = [Vector3(0, 0, 44.0 * s)]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": pad}


## A stretch of river along the road: stone quays, water and two arched
## footbridges across it. Runs along local Z, 150 m long, 22 m wide.
static func river(size: float) -> Dictionary:
	var st := PropMeshes._begin()
	var s := size
	var half_len := 75.0
	var half_w := 11.0
	# Quays: a stone kerb along each bank and a sloped wall down to the water.
	for side: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(side * (half_w + 0.8), 0.35, 0) * s, Vector3(0.8, 0.35, half_len) * s, QUAY)
		PropMeshes._quad(st, Vector3(side * half_w, 0.02, -half_len) * s, Vector3(side * half_w, 0.02, half_len) * s,
			Vector3(side * (half_w - 1.2), -1.2, half_len) * s, Vector3(side * (half_w - 1.2), -1.2, -half_len) * s,
			STONE_DARK, Vector3(-side, 0.6, 0))
		# Little trees in a row along the far bank's promenade: local +X, which
		# is away from the road when the river is snapped to its left side.
		if side > 0.0:
			for k in 9:
				var z := lerpf(-half_len + 8.0, half_len - 8.0, k / 8.0)
				PropMeshes._frustum(st, Vector3(side * (half_w + 4.0), 0, z) * s, 0.25 * s, 0.18 * s, 2.6 * s, 5, PropMeshes.BARK, 0.0)
				PropMeshes._blob(st, Vector3(side * (half_w + 4.0), 4.0, z) * s, Vector3(2.0, 1.9, 2.0) * s, TREE, 0.0, 500 + k, 0.18)
	# Two footbridges crossing with a low stone arch each.
	for bz: float in [-36.0, 34.0]:
		var deck_y := 2.4
		PropMeshes._box(st, Vector3(0, deck_y, bz) * s, Vector3(half_w + 0.8, 0.35, 2.4) * s, STONE)
		for side: float in [-1.0, 1.0]:
			PropMeshes._box(st, Vector3(0, deck_y + 0.85, bz + side * 2.2) * s, Vector3(half_w + 0.8, 0.5, 0.2) * s, STONE_SHADE)
		var steps := 8
		for k in steps:
			var a0 := PI * k / steps
			var a1 := PI * (k + 1) / steps
			var p0 := Vector3(-cos(a0) * half_w, -0.5 + sin(a0) * 2.6, 0)
			var p1 := Vector3(-cos(a1) * half_w, -0.5 + sin(a1) * 2.6, 0)
			for side: float in [-1.0, 1.0]:
				var z := bz + side * 2.4
				PropMeshes._quad(st, (p0 + Vector3(0, 0, z)) * s, (p1 + Vector3(0, 0, z)) * s,
					Vector3(p1.x, deck_y, z) * s, Vector3(p0.x, deck_y, z) * s, STONE_SHADE, Vector3(0, 0, side))
			PropMeshes._quad(st, (p0 + Vector3(0, 0, bz - 2.4)) * s, (p1 + Vector3(0, 0, bz - 2.4)) * s,
				(p1 + Vector3(0, 0, bz + 2.4)) * s, (p0 + Vector3(0, 0, bz + 2.4)) * s, STONE_DARK, Vector3.DOWN)
		# Lamps on the parapets.
		for x: float in [-half_w, half_w]:
			LandmarkMeshes.strut(st, Vector3(x, deck_y + 1.3, bz - 2.2) * s, Vector3(x, deck_y + 4.0, bz - 2.2) * s, 0.09 * s, RAIL)
			PropMeshes._box(st, Vector3(x, deck_y + 4.2, bz - 2.2) * s, Vector3(0.25, 0.3, 0.25) * s, Color("f6e7a1"))
	# The water, drawn with the lake shader.
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	water.set_normal(Vector3.UP)
	var corners: Array[Vector3] = [Vector3(-half_w, 0.06, -half_len), Vector3(half_w, 0.06, -half_len),
		Vector3(half_w, 0.06, half_len), Vector3(-half_w, 0.06, half_len)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		water.set_uv(Vector2(1.0 - absf(corners[k].x) / half_w * 0.6, 0.0))
		water.add_vertex(corners[k] * s)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://game/tracks/scenery/lake.gdshader")
	var pads: Array[Vector3] = []
	for k in 11:
		pads.append(Vector3(0, lerpf(-half_len, half_len, k / 10.0) * s, (half_w + 1.6) * s))
	## Life anchors: river boats and fish on the open stretches either side of
	## the footbridges (z -38.4..-33.6 and 31.6..36.4); each length is how far
	## a bow may go before 1 m short of a bridge or the river's end.
	var anchors: Array[Dictionary] = []
	for a: Vector2 in [Vector2(-57, 17), Vector2(-20, 12.6), Vector2(0, 30.6), Vector2(20, 10.6), Vector2(56, 18)]:
		anchors.append({"at": Vector3(0, 0.06, a.x) * s, "radius": 9.0 * s, "dir": Vector3.FORWARD, "length": a.y * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": pads,
		"extras": [{"name": "Water", "mesh": water.commit(), "material": water_mat}],
		"life_anchors": anchors}
