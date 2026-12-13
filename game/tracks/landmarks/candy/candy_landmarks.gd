class_name CandyLandmarks
## The Candy Land set pieces (content plan Part B): a giant iced donut the
## road drives through, a wafer bridge over a chocolate river, a village of
## gingerbread houses with icing roofs, and a round pond of fizzy soda where
## gummy fish leap (ambient life plan, Part B). Invented shapes, built in code.
## Local space: the road runs along Z, +X is left of the road.

const DOUGH := Color("d9965a")
const DOUGH_DARK := Color("b8763f")
const ICING := Color("f48fb8")
const ICING_WHITE := Color("fbf3ea")
const SPRINKLES := [Color("6fd0e8"), Color("f6d55c"), Color("8fd36f"), Color("fbf3ea"), Color("b58cf0")]
const WAFER := Color("e8c48a")
const WAFER_DARK := Color("cfa266")
const CREAM := Color("fff6e6")
const CANE_RED := Color("e0457b")
const GINGER := Color("b86f3c")
const GINGER_DARK := Color("98572d")
const GUMDROP := [Color("8fd36f"), Color("f6d55c"), Color("b58cf0"), Color("6fd0e8")]

## Height of the wafer bridge deck on game/tracks/candy_land.tscn.
const BRIDGE_DECK := 3.5
## Half the road (6.5) plus the verge (6) plus the wall gap (1).
const BAND := 13.5


## The hero: the top half of a giant ring donut standing across the road,
## its hole wide enough for the road and verges, pink icing over the top
## with sprinkles, and a drip or two of icing down the sides.
static func donut_tunnel(size: float) -> Dictionary:
	var s := size
	var ring := 21.5 * s
	var tube := 6.0 * s
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	ShapeKit.half_torus(near, Vector3.ZERO, ring, tube, 22, 12, DOUGH, ICING, 1.7, 0.45)
	ShapeKit.half_torus(far, Vector3.ZERO, ring, tube, 10, 6, DOUGH, ICING, 1.7, 0.45)
	# Sprinkles: little rods on the icing.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3101
	for k in 90:
		var a := rng.randf_range(0.15, PI - 0.15)
		var b := rng.randf_range(-0.9, 0.9)
		var p := ShapeKit._torus_point(a, b, ring, tube + 0.15 * s, 1.7)
		var out := (p - Vector3(cos(a), sin(a), 0) * ring).normalized()
		var tangent := out.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
		LandmarkMeshes.strut(near, p - tangent * 0.5 * s, p + tangent * 0.5 * s, 0.16 * s, SPRINKLES[k % SPRINKLES.size()])
	# Icing drips down the outside faces.
	for k in 8:
		var a := PI * (k + 0.5) / 8.0
		for face: float in [-1.0, 1.0]:
			var top := ShapeKit._torus_point(a, face * 1.2, ring, tube, 1.7)
			PropMeshes._blob(near, top - Vector3(0, 1.0, 0) * s, Vector3(1.0, 1.8, 0.6) * s, ICING, 0.0, 3200 + k * 2 + int(face), 0.15)
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		feet.append(Vector3(side * ring, 0.0, tube))
		feet.append(Vector3(side * ring, -tube * 1.0, tube * 0.9))
		feet.append(Vector3(side * ring, tube * 1.0, tube * 0.9))
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"clearance": ring - tube}


## A wafer bridge: striped wafer biscuit panels along the outside of the
## raised straight's walls, candy-cane posts with cream caps, over a
## chocolate river running across under the road.
static func wafer_bridge(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var face := BAND - 0.5
	for side: float in [-1.0, 1.0]:
		for k in 8:
			var z := lerpf(-24.0, 24.0, (k + 0.5) / 8.0)
			# A wafer slab: alternating biscuit and cream layers.
			for l in 4:
				var y := 0.5 + l * (BRIDGE_DECK - 0.5) / 4.0
				var c := WAFER if l % 2 == 0 else CREAM
				LandmarkMeshes.box(st, Vector3(side * (face + 0.5), y, z) * s, Vector3(0.45, (BRIDGE_DECK - 0.5) / 8.0 + 0.02, 2.9) * s, c)
			# Wafer grid lines on the face.
			LandmarkMeshes.box(st, Vector3(side * (face + 0.97), BRIDGE_DECK / 2.0, z) * s, Vector3(0.03, BRIDGE_DECK / 2.0, 0.1) * s, WAFER_DARK)
		# Candy-cane posts at both ends and the middle, red and white bands.
		for z: float in [-25.0, 0.0, 25.0]:
			for b in 6:
				var y0 := b * 1.5
				LandmarkMeshes.strut(st, Vector3(side * (face + 0.9), y0, z) * s, Vector3(side * (face + 0.9), y0 + 1.5, z) * s, 0.45 * s, CANE_RED if b % 2 == 0 else ICING_WHITE)
			PropMeshes._blob(st, Vector3(side * (face + 0.9), 9.5, z) * s, Vector3(0.9, 0.7, 0.9) * s, CREAM, 0.0, 3300 + int(z) + int(side), 0.1)
	# Gumdrops along the river banks.
	var half_w := 7.0
	for i in 10:
		var x := lerpf(-60.0, 60.0, i / 9.0)
		if absf(x) < BAND + 4.0:
			continue
		for side: float in [-1.0, 1.0]:
			PropMeshes._blob(st, Vector3(x, 0.9, side * (half_w + 1.4)) * s, Vector3(1.4, 1.3, 1.4) * s, GUMDROP[(i + int(side + 1)) % GUMDROP.size()], 0.0, 3400 + i * 2 + int(side), 0.05, true)
	var feet := WaterKit.river_footprints(-62.0 * s, 62.0 * s, half_w * s, 1.5 * s)
	var choc := WaterKit.water_material(Color("8a5a3a"), Color("5a3622"))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"clearance": INF,
		"extras": [{"name": "Chocolate", "mesh": WaterKit.river_water(-62.0 * s, 62.0 * s, half_w * s), "material": choc}]}


## A gingerbread village: six little houses with white icing roof edges,
## gumdrop chimneys and candy doors, round a gingerbread clock tower.
static func gingerbread_village(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var spots: Array[Vector3] = [Vector3(-12, 0, -10), Vector3(0, 0, -14), Vector3(12, 0, -10),
		Vector3(-14, 0, 6), Vector3(13, 0, 7), Vector3(-2, 0, 14)]
	var k := 0
	for p in spots:
		var yaw := atan2(-p.x, -p.z)
		var b := Basis(Vector3.UP, yaw)
		var w := 3.2
		var h := 3.6
		LandmarkMeshes.box(st, (p + Vector3(0, h / 2.0, 0)) * s, Vector3(w, h / 2.0, w * 0.9) * s, GINGER if k % 2 else GINGER_DARK, b)
		# Pitched roof as two slabs with icing along the ridge and eaves.
		for side: float in [-1.0, 1.0]:
			var roof_basis := b * Basis(Vector3.BACK, side * 0.62)
			LandmarkMeshes.box(st, (p + Vector3(0, h + 1.2, 0) + b * Vector3(side * w * 0.48, 0, 0)) * s, Vector3(w * 0.62, 0.22, w + 0.3) * s, GINGER_DARK, roof_basis)
			LandmarkMeshes.box(st, (p + Vector3(0, h + 0.15, 0) + b * Vector3(side * (w + 0.35), 0, 0)) * s, Vector3(0.2, 0.2, w + 0.3) * s, ICING_WHITE, b)
		LandmarkMeshes.box(st, (p + Vector3(0, h + 2.25, 0)) * s, Vector3(0.25, 0.25, w + 0.4) * s, ICING_WHITE, b)
		# Door and windows on the front (-Z of the house, toward the middle).
		var front := b * Vector3(0, 0, -1)
		LandmarkMeshes.box(st, (p + front * (w * 0.9 + 0.05) + Vector3(0, 1.2, 0)) * s, Vector3(0.7, 1.2, 0.08) * s, CANE_RED, b)
		for wx: float in [-1.8, 1.8]:
			LandmarkMeshes.box(st, (p + front * (w * 0.9 + 0.05) + b * Vector3(wx, 2.4, 0)) * s, Vector3(0.55, 0.55, 0.08) * s, ICING_WHITE, b)
		PropMeshes._blob(st, (p + b * Vector3(-w * 0.5, h + 2.6, w * 0.4)) * s, Vector3(0.8, 0.8, 0.8) * s, GUMDROP[k % GUMDROP.size()], 0.0, 3500 + k, 0.05, true)
		feet.append(Vector3(p.x * s, p.z * s, 5.0 * s))
		k += 1
	# Clock tower in the middle.
	LandmarkMeshes.box(st, Vector3(0, 5.0, 0) * s, Vector3(2.2, 5.0, 2.2) * s, GINGER)
	PropMeshes._frustum(st, Vector3(0, 10.0, 0) * s, 3.0 * s, 0.0, 4.5 * s, 4, ICING, 0.0)
	for f in 4:
		var d := Basis(Vector3.UP, PI / 2.0 * f) * Vector3(0, 0, -2.25)
		PropMeshes._blob(st, (d + Vector3(0, 7.5, 0)) * s, Vector3(1.3, 1.3, 0.2) * s, ICING_WHITE, 0.0, 3600 + f, 0.0)
	feet.append(Vector3(0, 0, 3.5 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}


## A round pond of orange fizzy soda about 20 m across, ringed with pink
## icing and a few lollipop reeds, for the gummy fish to leap in (ambient
## life plan, Part B: Candy Land had no water).
static func soda_pond(size: float) -> Dictionary:
	var s := size
	var r := 10.0
	var st := PropMeshes._begin()
	var sides := 20
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var color := ICING if k % 2 == 0 else ICING_WHITE
		# A low icing kerb round the soda.
		PropMeshes._quad(st, (d0 * r + Vector3.UP * 0.5) * s, (d1 * r + Vector3.UP * 0.5) * s,
			(d1 * (r + 1.4) + Vector3.UP * 0.5) * s, (d0 * (r + 1.4) + Vector3.UP * 0.5) * s, color, Vector3.UP)
		PropMeshes._quad(st, (d0 * (r + 1.4)) * s, (d1 * (r + 1.4)) * s,
			(d1 * (r + 1.4) + Vector3.UP * 0.5) * s, (d0 * (r + 1.4) + Vector3.UP * 0.5) * s, color.darkened(0.1), d0 + d1)
		PropMeshes._quad(st, (d0 * r) * s, (d1 * r) * s,
			(d1 * r + Vector3.UP * 0.5) * s, (d0 * r + Vector3.UP * 0.5) * s, color.darkened(0.15), -(d0 + d1))
	# Lollipop reeds on the far side of the pond.
	for k in 5:
		var a := PI * 0.15 + PI * 0.7 * k / 4.0
		var at := Vector3(cos(a), 0, sin(a)) * (r + 2.6)
		var h := 3.0 + (k % 3) * 0.8
		PropMeshes._frustum(st, at * s, 0.12 * s, 0.1 * s, h * s, 5, CREAM, 0.0)
		PropMeshes._drum(st, (at + Vector3.UP * (h + 0.6)) * s, 0.9 * s, 0.3 * s, 10, SPRINKLES[k % SPRINKLES.size()])
	var water := WaterKit.pool_water(Vector3.ZERO, r * s, 20)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [Vector3(0, 0, (r + 4.0) * s)],
		"extras": [{"name": "Soda", "mesh": water, "material": WaterKit.water_material(Color(1.0, 0.72, 0.42), Color(0.96, 0.46, 0.36))}],
		# The soda, where the gummy fish leap.
		"life_anchors": [{"at": Vector3(0, WaterKit.LEVEL, 0), "radius": (r - 1.5) * s}]}
