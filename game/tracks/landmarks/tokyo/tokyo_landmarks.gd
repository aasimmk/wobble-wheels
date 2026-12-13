class_name TokyoLandmarks
## The Tokyo set pieces (content plan Part C), for a night race: a slim
## mint-green and cream lattice tower with one lit round deck, a row of red gates the
## road drives through, a scramble-crossing plaza ringed with neon screens,
## and a snow-capped volcano peak on the horizon. Stylised and invented, not
## copies of any real structure. Neon is static or sweeps slowly
## (neon.gdshader), never flashing. Local space: the road runs along Z, +X
## is left of the road.

## The tower's own colours: mint green and cream bands, a gold top.
const MINT := Color("3fae8c")
const CREAM := Color("f2ead8")
const GOLD := Color("e9b949")
const STEEL := Color("4a4f5a")
const DECK := Color("d9dde3")
const GATE := Color("e2533a")
const GATE_DARK := Color("2b2d42")
const PAVING := Color("5d5f68")
const STRIPE := Color("e9e9e4")
const BUILDING := Color("3a3d4a")
const BUILDING_LIGHT := Color("4a4e5e")
const NEON := [Color("ff5fa2"), Color("5fe8ff"), Color("ffe45f"), Color("8fff7a"), Color("c38bff")]
const PEAK := Color("5b6a8c")
const SNOW := Color("eef2fb")

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5


## The hero: a slim four-legged lattice tower that tapers in a straight
## line (no flared foot), banded mint green and cream two levels at a time,
## with one round deck high up ringed by lit windows, lit strips up its
## corner legs and a gold-tipped aerial. Invented proportions and colours.
static func lattice_tower(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var height := 96.0
	var deck_y := 66.0
	var deck_r := 6.5
	ShapeKit.lattice_tower(near, Vector3.ZERO, height * s, 9.0 * s, 1.4 * s, 4.5 * s, 0.3 * s, MINT, CREAM, 1.0, 2)
	# The far mesh: four solid tapering legs in two colour bands.
	for k in 4:
		var a := PI / 4.0 + PI / 2.0 * k
		var d := Vector3(cos(a), 0, sin(a)) * sqrt(2.0)
		var mid := d * lerpf(9.0, 1.4, 0.5) + Vector3(0, height * 0.5, 0)
		LandmarkMeshes.strut(far, d * 9.0 * s, mid * s, 0.8 * s, MINT)
		LandmarkMeshes.strut(far, mid * s, (d * 1.4 + Vector3(0, height, 0)) * s, 0.55 * s, CREAM)
	var glow := PropMeshes._begin()
	for st: SurfaceTool in [near, far]:
		var sides := 12 if st == near else 8
		# One round deck: a cream drum with a mint rim and a skirt below.
		PropMeshes._frustum(st, Vector3(0, deck_y - 2.0, 0) * s, 3.0 * s, deck_r * s, 2.0 * s, sides, CREAM, 0.0)
		PropMeshes._frustum(st, Vector3(0, deck_y, 0) * s, deck_r * s, deck_r * s, 3.0 * s, sides, DECK, 0.0)
		PropMeshes._frustum(st, Vector3(0, deck_y + 3.0, 0) * s, (deck_r + 0.4) * s, (deck_r - 1.0) * s, 0.8 * s, sides, MINT, 0.0)
		# The aerial with a gold tip.
		LandmarkMeshes.strut(st, Vector3(0, height, 0) * s, Vector3(0, height + 18.0, 0) * s, 0.3 * s, CREAM)
		LandmarkMeshes.strut(st, Vector3(0, height + 14.0, 0) * s, Vector3(0, height + 18.0, 0) * s, 0.2 * s, GOLD)
	# Lit windows round the deck (neon extras).
	PropMeshes._frustum(glow, Vector3(0, deck_y + 0.9, 0) * s, (deck_r + 0.06) * s, (deck_r + 0.06) * s, 1.2 * s, 12, Color("ffe7a8"), 0.0)
	PropMeshes._blob(glow, Vector3(0, height + 18.5, 0) * s, Vector3(0.6, 0.6, 0.6) * s, Color("ff6b5f"), 0.0, 5000, 0.0)
	# Lit strips up the four corner legs, so the tower reads against the
	# night sky from the far end of the start straight.
	for k in 4:
		var a := PI / 4.0 + PI / 2.0 * k
		var d := Vector3(cos(a), 0, sin(a)) * sqrt(2.0)
		LandmarkMeshes.strut(glow, (d * 9.0 + d * 0.35) * s, (d * 1.4 + d * 0.35 + Vector3(0, height, 0)) * s, 0.18 * s, Color("9ff5d8"))
	var feet: Array[Vector3] = []
	for k in 4:
		var a := PI / 4.0 + PI / 2.0 * k
		var d := Vector3(cos(a), 0, sin(a)) * 9.0 * sqrt(2.0) * s
		feet.append(Vector3(d.x, d.z, 2.0 * s))
	feet.append(Vector3(0, 0, 7.0 * s))
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"extras": [{"name": "Lights", "mesh": glow.commit(), "material": neon_material(1.8, 9.0)}]}


## A row of five red gates spanning the road: two round posts just outside
## the walls, a curved black-topped lintel and a tie beam, each a little
## taller than the last. Paper lanterns hang from the posts.
static func torii_row(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var glow := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var post_x := BAND + 2.0
	var lowest := INF
	for k in 5:
		var z := (k - 2) * 11.0
		var h := 9.0 + k * 0.3
		for side: float in [-1.0, 1.0]:
			PropMeshes._frustum(st, Vector3(side * post_x, 0, z) * s, 0.75 * s, 0.6 * s, h * s, 8, GATE, 0.0)
			PropMeshes._frustum(st, Vector3(side * post_x, 0, z) * s, 0.95 * s, 0.95 * s, 0.8 * s, 8, GATE_DARK, 0.0)
			feet.append(Vector3(side * post_x * s, z * s, 1.0 * s))
			# A lantern on the outside of each post.
			PropMeshes._blob(glow, Vector3(side * (post_x + 1.2), 3.2, z) * s, Vector3(0.5, 0.7, 0.5) * s, Color("ffb35f"), 0.0, 5100 + k * 2 + int(side), 0.0)
		# Tie beam, then the lintel that curves up at the ends.
		LandmarkMeshes.box(st, Vector3(0, h - 1.6, z) * s, Vector3(post_x + 0.6, 0.35, 0.4) * s, GATE)
		lowest = minf(lowest, (h - 1.95) * s)
		for seg in 6:
			var x0 := lerpf(-(post_x + 2.6), post_x + 2.6, seg / 6.0)
			var x1 := lerpf(-(post_x + 2.6), post_x + 2.6, (seg + 1) / 6.0)
			var lift0 := pow(absf(x0) / (post_x + 2.6), 3.0) * 0.9
			var lift1 := pow(absf(x1) / (post_x + 2.6), 3.0) * 0.9
			LandmarkMeshes.strut(st, Vector3(x0, h + lift0, z) * s, Vector3(x1, h + lift1, z) * s, 0.45 * s, GATE)
			LandmarkMeshes.strut(st, Vector3(x0, h + 0.55 + lift0, z) * s, Vector3(x1, h + 0.55 + lift1, z) * s, 0.3 * s, GATE_DARK)
		LandmarkMeshes.box(st, Vector3(0, h - 0.6, z) * s, Vector3(0.4, 0.6, 0.3) * s, GATE_DARK)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "clearance": lowest,
		"extras": [{"name": "Lanterns", "mesh": glow.commit(), "material": neon_material(1.6, 12.0)}]}


## A scramble-crossing plaza: wide paved corners either side of the road
## with diagonal crossing stripes, ringed by dark buildings wearing big neon
## screens and vertical signs.
static func scramble_plaza(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var glow := PropMeshes._begin()
	var feet: Array[Vector3] = []
	ShapeKit.ground_patch(st, Vector3.ZERO, Vector2(30.0, 26.0) * s, 2.0 * s, 0.04, [PAVING, STRIPE], clear,
		func(i: int, j: int) -> int: return 1 if (i + j) % 6 < 2 and absi(i - j) < 14 else 0)
	var k := 0
	for side: float in [-1.0, 1.0]:
		for z: float in [-18.0, 0.0, 18.0]:
			var x := side * 34.0
			var h := 22.0 + (k * 7 % 12)
			LandmarkMeshes.box(st, Vector3(x, h / 2.0, z) * s, Vector3(7.0, h / 2.0, 7.5) * s, BUILDING if k % 2 else BUILDING_LIGHT)
			# A big screen facing the plaza and a tall vertical sign at the corner.
			var face := x - side * 7.06
			var c: Color = NEON[k % NEON.size()]
			LandmarkMeshes.box(glow, Vector3(face, h * 0.62, z) * s, Vector3(0.05, h * 0.18, 5.0) * s, c)
			LandmarkMeshes.box(glow, Vector3(face - side * 0.3, h * 0.35, z + 6.2) * s, Vector3(0.3, h * 0.2, 0.9) * s, NEON[(k + 2) % NEON.size()])
			# Rows of lit windows up the front.
			for f in int(h / 4.0) - 1:
				LandmarkMeshes.box(glow, Vector3(face, 2.5 + f * 4.0, z - 4.5) * s, Vector3(0.04, 0.6, 1.2) * s, Color("ffe7a8"))
			feet.append(Vector3(x * s, z * s, 8.0 * s))
			k += 1
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet,
		"extras": [{"name": "Neon", "mesh": glow.commit(), "material": neon_material(2.0, 7.0)}]}


## A snow-capped volcano far off on the horizon, seen across the city.
static func snow_peak(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	ShapeKit.cone(st, Vector3.ZERO, 150.0 * s, 14.0 * s, 95.0 * s, 16, 5, PEAK, SNOW, 0.62, 77)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [Vector3(0, 0, 150.0 * s)]}


## Self-lit neon for signs, lanterns and windows: a slow brightness sweep,
## one cycle every `period` seconds (never a flash).
static func neon_material(strength := 2.0, period := 6.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/tracks/landmarks/shared/neon.gdshader")
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("period", period)
	return mat
