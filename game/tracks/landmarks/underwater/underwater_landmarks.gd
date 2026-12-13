class_name UnderwaterLandmarks
## The Underwater set pieces (content plan Part B): a sunken sailing ship
## broken open so the road runs through its hull, a glass tunnel along the
## seabed, whales circling slowly far overhead, and shafts of light from the
## surface. Invented shapes, built in code. Local space: the road runs along
## Z, +X is left of the road.

const HULL := Color("7a5a44")
const HULL_DARK := Color("5a4232")
const PLANK := Color("94704f")
const MOSS := Color("5f9a7a")
const MAST := Color("6a4e3a")
const SAIL := Color("c8c4b0")
const CORAL := [Color("f27a6a"), Color("f6b25c"), Color("c38de0"), Color("ff9ec4")]
const STEEL := Color("8fb8c8")
const WHALE := Color("4a6a9a")
const WHALE_BELLY := Color("c8d8e4")
const ROCK := Color("6a7a80")

## Half the road (6.5) plus the verge (6) plus the wall gap (1).
const BAND := 13.5


## The hero: an old sailing ship lying on the seabed, split down the middle
## so the road runs straight through it. Each half of the hull stands
## outside the walls; curved ribs arch high over the road between them, a
## broken mast leans over one side and coral grows on the planks.
static func sunken_ship(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var half_len := 22.0
	var hull_x := BAND + 3.5
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		for side: float in [-1.0, 1.0]:
			# A half hull: a long low wall, tilted outward, with a raised stern.
			var tilt := Basis(Vector3.BACK, side * 0.18)
			LandmarkMeshes.box(st, Vector3(side * hull_x, 3.2, 0) * s, Vector3(1.4, 3.2, half_len) * s, HULL, tilt)
			LandmarkMeshes.box(st, Vector3(side * (hull_x + 1.0), 7.0, half_len - 4.0) * s, Vector3(2.2, 2.0, 4.0) * s, HULL_DARK)
			if detail:
				for k in 5:
					LandmarkMeshes.box(st, Vector3(side * (hull_x - 1.45), 1.2 + k * 1.2, 0) * s, Vector3(0.06, 0.08, half_len - 0.5) * s, PLANK, tilt)
				for k in 4:
					var z := -half_len + 6.0 + k * 10.0
					PropMeshes._blob(st, Vector3(side * (hull_x + 2.0), 0.8, z) * s, Vector3(1.4, 1.2, 1.4) * s, CORAL[(k + int(side + 1.0)) % CORAL.size()], 0.0, 9300 + k, 0.25)
			# Bow: a pointed prow at the -Z end.
			PropMeshes._tri(st, Vector3(side * hull_x, 0, -half_len) * s, Vector3(side * hull_x, 6.4, -half_len) * s,
				Vector3(side * (hull_x - 0.5), 4.0, -half_len - 6.0) * s, HULL_DARK, 0.0, Vector3(side, 0, -1))
		# Ribs arching over the road, high enough to drive under.
		for k in (5 if detail else 3):
			var z := lerpf(-half_len + 4.0, half_len - 4.0, float(k) / (4 if detail else 2))
			ShapeKit.arch(st, Vector3(0, 0, z) * s, (hull_x - 1.0) * s, 6.0 * s, 0.7 * s, 0.9 * s, HULL_DARK, 10 if detail else 5, 6.0 * s)
		# A keel beam along the top of the ribs.
		LandmarkMeshes.box(st, Vector3(0, 12.8, 0) * s, Vector3(0.6, 0.4, half_len - 3.0) * s, HULL_DARK)
		# A broken mast leaning out over the left side with a torn sail.
		var foot := Vector3(hull_x + 3.0, 0, 6.0) * s
		var top := Vector3(hull_x + 14.0, 20.0, 2.0) * s
		LandmarkMeshes.strut(st, foot, top, 0.5 * s, MAST)
		if detail:
			var yard := foot.lerp(top, 0.7)
			LandmarkMeshes.strut(st, yard + Vector3(0, 0, -5) * s, yard + Vector3(0, 0, 5) * s, 0.25 * s, MAST)
			PropMeshes._quad(st, yard + Vector3(0, 0, -4.5) * s, yard + Vector3(0, 0, 4.5) * s, yard + Vector3(-1.0, -7.0, 3.0) * s,
				yard + Vector3(-1.0, -6.0, -2.0) * s, SAIL, Vector3.RIGHT)
			PropMeshes._quad(st, yard + Vector3(0, 0, -4.5) * s, yard + Vector3(0, 0, 4.5) * s, yard + Vector3(-1.0, -7.0, 3.0) * s,
				yard + Vector3(-1.0, -6.0, -2.0) * s, SAIL.darkened(0.1), Vector3.LEFT)
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for z: float in [-half_len + 4.0, 0.0, half_len - 4.0]:
			feet.append(Vector3(side * (hull_x + 1.0) * s, z * s, 3.2 * s))
	feet.append(Vector3((hull_x + 8.0) * s, 4.0 * s, 4.0 * s))
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"clearance": 9.0 * s}


## A glass tunnel along the seabed: a half tube of glass the road runs
## through, held by steel hoops standing outside the walls, with a sand
## berm and sea grass along its feet.
static func glass_tunnel(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var half_len := 36.0
	var r := BAND + 3.0
	var hoops := 7
	for k in hoops:
		var z := lerpf(-half_len, half_len, float(k) / (hoops - 1))
		ShapeKit.arch(st, Vector3(0, 0, z) * s, r * s, r * 0.75 * s, 0.6 * s, 1.0 * s, STEEL, 12, 0.0)
		for side: float in [-1.0, 1.0]:
			LandmarkMeshes.box(st, Vector3(side * (r + 0.3), 0.6, z) * s, Vector3(1.0, 0.6, 1.0) * s, STEEL.darkened(0.3))
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 12
	for k in segs:
		var a0 := PI * float(k) / segs
		var a1 := PI * float(k + 1) / segs
		var p0 := Vector3(cos(a0) * r, sin(a0) * r * 0.75, 0) * s
		var p1 := Vector3(cos(a1) * r, sin(a1) * r * 0.75, 0) * s
		var zf := Vector3(0, 0, half_len) * s
		var out := (p0 + p1) / 2.0
		for face: Vector3 in [out, -out]:
			PropMeshes._quad(glass, p0 - zf, p1 - zf, p1 + zf, p0 + zf, Color.WHITE, face)
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for k in hoops:
			feet.append(Vector3(side * (r + 0.3) * s, lerpf(-half_len, half_len, float(k) / (hoops - 1)) * s, 1.2 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "clearance": 7.0 * s,
		"extras": [{"name": "Glass", "mesh": glass.commit(), "material": WaterKit.glass_material(Color(0.75, 0.95, 1.0, 0.16))}]}


## Two whales circling slowly far overhead and a third far out over the
## seabed, each its own turning extra so they swim round for ever.
static func whales(size: float) -> Dictionary:
	var s := size
	var extras: Array[Dictionary] = []
	var mat := LandmarkMeshes.material()
	var specs: Array[Vector4] = [Vector4(0, 42, 150, 0.05), Vector4(0, 58, 210, -0.035), Vector4(0, 34, 260, 0.03)]
	var k := 0
	for w in specs:
		var st := PropMeshes._begin()
		var scale := (1.0 if k != 1 else 1.4) * s
		_whale(st, Vector3(w.z, w.y, 0) * s, scale, w.w < 0.0)
		extras.append({"name": "Whale%d" % k, "mesh": st.commit(), "material": mat, "spin": w.w,
			"position": Vector3.ZERO})
		k += 1
	var empty := PropMeshes._begin()
	PropMeshes._tri(empty, Vector3.ZERO, Vector3(0.01, 0, 0), Vector3(0, 0, 0.01), ROCK, 0.0, Vector3.UP)
	return {"rank": Landmark.Rank.SECONDARY, "near": empty.commit(), "footprints": [], "extras": extras}


## A whale at `at`, swimming along +Z (or -Z when `back`) round the centre:
## a long round body, a pale belly, a tail fluke and two flippers.
static func _whale(st: SurfaceTool, at: Vector3, s: float, back: bool) -> void:
	var d := -1.0 if back else 1.0
	PropMeshes._blob(st, at, Vector3(4.0, 3.6, 12.0) * s, WHALE, 0.0, 9500, 0.04)
	PropMeshes._blob(st, at + Vector3(0, -1.4, d * 1.0) * s, Vector3(3.2, 2.2, 9.5) * s, WHALE_BELLY, 0.0, 9501, 0.03)
	var tail := at + Vector3(0, 0.6, -d * 14.0) * s
	LandmarkMeshes.strut(st, at + Vector3(0, 0, -d * 8.0) * s, tail, 1.4 * s, WHALE)
	for x: float in [-1.0, 1.0]:
		PropMeshes._quad(st, tail, tail + Vector3(x * 5.0, 0.3, -d * 2.5) * s, tail + Vector3(x * 4.0, 0, -d * 0.2) * s,
			tail + Vector3(x * 1.0, 0, d * 1.0) * s, WHALE, Vector3.UP)
		PropMeshes._quad(st, tail, tail + Vector3(x * 5.0, 0.3, -d * 2.5) * s, tail + Vector3(x * 4.0, 0, -d * 0.2) * s,
			tail + Vector3(x * 1.0, 0, d * 1.0) * s, WHALE.darkened(0.2), Vector3.DOWN)
		var root := at + Vector3(x * 3.2, -1.6, d * 4.0) * s
		PropMeshes._quad(st, root, root + Vector3(x * 5.5, -2.0, -d * 1.5) * s, root + Vector3(x * 4.5, -2.2, -d * 3.5) * s,
			root + Vector3(0, 0, -d * 2.5) * s, WHALE, Vector3.UP)
		PropMeshes._quad(st, root, root + Vector3(x * 5.5, -2.0, -d * 1.5) * s, root + Vector3(x * 4.5, -2.2, -d * 3.5) * s,
			root + Vector3(0, 0, -d * 2.5) * s, WHALE.darkened(0.2), Vector3.DOWN)
		PropMeshes._blob(st, at + Vector3(x * 3.5, 0.8, d * 8.5) * s, Vector3(0.35, 0.35, 0.35) * s, Color("1d2333"), 0.0, 9502, 0.0)


## Shafts of light slanting down from the surface, spread round the middle
## of the track: tall additive quads, no footprints and no collision.
static func light_rays(size: float) -> Dictionary:
	var s := size
	var rays := SurfaceTool.new()
	rays.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9600
	var lean := Vector3(14.0, 0.0, 6.0)
	for k in 16:
		var a := rng.randf() * TAU
		var dist := rng.randf_range(30.0, 170.0)
		var foot := Vector3(cos(a) * dist * 1.3, 0.0, sin(a) * dist * 0.8)
		var w := rng.randf_range(3.0, 7.0)
		var top := foot + lean + Vector3.UP * 60.0
		# Face the shaft roughly toward the middle so it reads from the road.
		var across := Vector3(-sin(a), 0, cos(a)) * w
		var id := Color(rng.randf(), 0, 0)
		for v: Array in [[top - across, 0.0, 0.0], [top + across, 1.0, 0.0], [foot + across, 1.0, 1.0],
				[top - across, 0.0, 0.0], [foot + across, 1.0, 1.0], [foot - across, 0.0, 1.0]]:
			rays.set_color(id)
			rays.set_uv(Vector2(v[1], v[2]))
			rays.add_vertex((v[0] as Vector3) * s)
	rays.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/landmarks/shared/light_rays.gdshader")
	var empty := PropMeshes._begin()
	PropMeshes._tri(empty, Vector3.ZERO, Vector3(0.01, 0, 0), Vector3(0, 0, 0.01), ROCK, 0.0, Vector3.UP)
	return {"rank": Landmark.Rank.SECONDARY, "near": empty.commit(), "footprints": [],
		"extras": [{"name": "Rays", "mesh": rays.commit(), "material": mat}]}
