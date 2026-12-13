class_name DesertLandmarks
## The Desert Canyon set pieces (content plan Part B): a winding red-rock
## canyon that hugs the road with a natural stone arch over it, a rope-and-
## plank bridge over a dry gorge, and a ghost-town main street of wooden
## false-front buildings. Invented shapes, built in code; see LandmarkMeshes
## for what each returns. Local space: the road runs along Z, +X is left.

const ROCK := [Color("b4553a"), Color("c8693f"), Color("d98a55"), Color("e3a56d")]
const ROCK_DARK := Color("8e4330")
const SAND := Color("e2b47a")
const GORGE := Color("6b3a2a")
const GORGE_DEEP := Color("4c281e")
const WOOD := Color("8a6243")
const WOOD_LIGHT := Color("b08a62")
const WOOD_GREY := Color("9c8f7d")
const ROPE := Color("c9a66b")
const ROOF := Color("6d5546")
const SIGN := Color("e8d6a8")
const WINDOW := Color("2f2a26")

## Height of the bridge deck on game/tracks/desert_canyon.tscn.
const BRIDGE_DECK := 4.0
## Half the road (6.5) plus the verge (6) plus the wall gap (1).
const BAND := 13.5


## The hero: canyon walls of stacked red strata rising either side of the
## road wherever it runs through the landmark's ground (the `clear` callable
## keeps them off the road band and within CANYON_REACH of it), and a
## natural arch of rock spanning the road at the origin.
static func canyon(size: float, clear: Callable) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1701
	var step := 9.0 * s
	var reach := 22.0 * s
	var x := -70.0 * s
	while x <= 70.0 * s:
		var z := -70.0 * s
		while z <= 70.0 * s:
			var jitter := Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0)) * s
			var p := Vector2(x, z) + jitter
			var r := 5.2 * s
			var top := rng.randf_range(13.0, 24.0) * s
			z += step
			# Only columns beside the road: off the band, but within `reach` of it.
			if absf(p.x) < 18.0 * s and absf(p.y) < 6.0 * s:
				continue  # the arch's own feet stand here
			if not clear.call(p, r * 1.1) or clear.call(p, r + reach):
				continue
			var layers := 4
			for l in layers:
				var y0 := top * l / layers
				var y1 := top * (l + 1) / layers
				var inset := (l * 0.45 + rng.randf_range(0.0, 0.4)) * s
				var c: Color = ROCK[l]
				var yaw := Basis(Vector3.UP, rng.randf_range(0.0, PI))
				LandmarkMeshes.box(near, Vector3(p.x, (y0 + y1) / 2.0, p.y), Vector3(r - inset, (y1 - y0) / 2.0, r * 0.9 - inset), c.darkened(rng.randf_range(0.0, 0.12)), yaw)
				if l % 2 == 0:
					LandmarkMeshes.box(far, Vector3(p.x, top * (l + 1) / layers, p.y), Vector3(r - inset, top * (l + 1) / layers, r * 0.9 - inset), c, yaw)
			feet.append(Vector3(p.x, p.y, r * 1.1))
		x += step
	# The arch: feet just outside the band either side, a thick rock rib.
	for st: SurfaceTool in [near, far]:
		var segments := 12 if st == near else 6
		ShapeKit.arch(st, Vector3.ZERO, 21.0 * s, 13.0 * s, 4.5 * s, 7.0 * s, ROCK[1], segments, 0.0)
		for side: float in [-1.0, 1.0]:
			PropMeshes._blob(st, Vector3(side * 24.5, 3.0, 0.0) * s, Vector3(5.0, 4.0, 5.5) * s, ROCK_DARK, 0.0, 1750 + int(side), 0.2)
	for side: float in [-1.0, 1.0]:
		feet.append(Vector3(side * 24.5 * s, 0.0, 5.5 * s))
	return {"rank": Landmark.Rank.HERO, "near": _commit(near), "far": _commit(far), "footprints": feet,
		"clearance": 13.0 * s}


## A rope-and-plank bridge: tall timber posts just outside the walls of the
## raised straight, sagging rope rails between them, over a dry gorge that
## runs across under the road (laid only off the road band).
static func plank_bridge(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var post_x := 13.6
	var top := BRIDGE_DECK + 5.0
	var posts: Array[float] = [-20.0, -7.0, 7.0, 20.0]
	for side: float in [-1.0, 1.0]:
		for z in posts:
			PropMeshes._frustum(st, Vector3(side * post_x, 0, z) * s, 0.45 * s, 0.35 * s, top * s, 6, WOOD, 0.0)
		for i in posts.size() - 1:
			JungleLandmarks._sag(st, Vector3(side * post_x, top - 0.3, posts[i]) * s, Vector3(side * post_x, top - 0.3, posts[i + 1]) * s, 2.0 * s, 8, 0.08 * s, ROPE)
			JungleLandmarks._sag(st, Vector3(side * post_x, BRIDGE_DECK + 1.8, posts[i]) * s, Vector3(side * post_x, BRIDGE_DECK + 1.8, posts[i + 1]) * s, 0.4 * s, 4, 0.08 * s, ROPE)
		# Plank skirt hung on the outside of the wall under the deck.
		for k in 12:
			var z := lerpf(-21.0, 21.0, (k + 0.5) / 12.0)
			LandmarkMeshes.box(st, Vector3(side * (post_x - 0.25), BRIDGE_DECK * 0.55, z) * s, Vector3(0.12, BRIDGE_DECK * 0.45, 1.65) * s, WOOD_LIGHT if k % 2 else WOOD_GREY)
	# The gorge: a dark crack across the ground with rubble on its lips.
	var half_w := 7.0
	ShapeKit.ground_patch(st, Vector3(0, 0, 0), Vector2(70.0, half_w) * s, 3.5 * s, 0.05, [GORGE, GORGE_DEEP], clear,
		func(i: int, j: int) -> int: return 1 if j > 0 and j < 3 else 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1777
	for i in 22:
		var x := lerpf(-68.0, 68.0, i / 21.0)
		for side: float in [-1.0, 1.0]:
			var p := Vector2(x + rng.randf_range(-2, 2), side * (half_w + 1.2)) * s
			if clear.call(p, 1.6 * s):
				PropMeshes._blob(st, Vector3(p.x, 0.5 * s, p.y), Vector3(1.7, 0.9, 1.3) * s, ROCK[i % 3], 0.0, 1800 + i * 2 + int(side), 0.25)
	var feet := WaterKit.river_footprints(-70.0 * s, 70.0 * s, half_w * s, 1.5 * s)
	return {"rank": Landmark.Rank.SECONDARY, "near": _commit(st), "footprints": feet, "crosses_road": true,
		"clearance": top * s}


## A ghost-town main street: wooden false-front buildings either side of the
## road with porches and faded signs, a water tower and a windpump. The
## fronts face the road just beyond the walls.
static func ghost_town(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var front := BAND + 4.0
	var k := 0
	for side: float in [-1.0, 1.0]:
		for z: float in [-30.0, -17.0, -4.0, 12.0, 26.0]:
			if side > 0.0 and z == 12.0:
				continue  # a gap for the water tower
			var w := 4.0 + (k % 3) * 0.8
			var h := 6.5 + (k * 7 % 4)
			var depth := 9.0
			var cx := side * (front + depth / 2.0)
			var wall := WOOD_GREY if k % 2 else WOOD_LIGHT
			var face := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
			# Body, pitched roof behind, and the tall square false front.
			LandmarkMeshes.box(st, Vector3(cx, h * 0.4, z) * s, Vector3(depth / 2.0, h * 0.4, w) * s, wall)
			LandmarkMeshes.box(st, Vector3(cx + side * 0.5, h * 0.8 + 0.3, z) * s, Vector3(depth / 2.0 - 0.5, 0.35, w - 0.3) * s, ROOF)
			LandmarkMeshes.box(st, Vector3(side * (front + 0.15), h * 0.55, z) * s, Vector3(0.15, h * 0.55, w + 0.2) * s, wall.lightened(0.08))
			# Sign board, windows and a door on the front.
			LandmarkMeshes.box(st, Vector3(side * (front - 0.05), h * 0.86, z) * s, Vector3(0.08, 0.6, w * 0.7) * s, SIGN)
			for wz: float in [-w * 0.5, w * 0.5]:
				LandmarkMeshes.box(st, Vector3(side * (front - 0.05), h * 0.5, z + wz) * s, Vector3(0.06, 0.8, 0.7) * s, WINDOW)
			LandmarkMeshes.box(st, Vector3(side * (front - 0.05), 1.3, z) * s, Vector3(0.06, 1.3, 0.8) * s, WINDOW)
			# A porch roof on posts.
			LandmarkMeshes.box(st, Vector3(side * (front - 1.4), 3.1, z) * s, Vector3(1.4, 0.1, w) * s, ROOF.lightened(0.1))
			for pz: float in [-w + 0.3, w - 0.3]:
				LandmarkMeshes.strut(st, Vector3(side * (front - 2.6), 0, z + pz) * s, Vector3(side * (front - 2.6), 3.0, z + pz) * s, 0.12 * s, WOOD)
			feet.append(Vector3(cx * s, z * s, maxf(w, depth / 2.0) * s))
			k += 1
	# Water tower on stilts in the gap on the left.
	var tower := Vector3(front + 6.0, 0, 12.0)
	for dx: float in [-2.2, 2.2]:
		for dz: float in [-2.2, 2.2]:
			LandmarkMeshes.strut(st, (tower + Vector3(dx, 0, dz)) * s, (tower + Vector3(dx * 0.7, 9.0, dz * 0.7)) * s, 0.18 * s, WOOD)
	PropMeshes._frustum(st, (tower + Vector3(0, 9.0, 0)) * s, 3.0 * s, 3.0 * s, 4.0 * s, 10, WOOD_LIGHT, 0.0)
	PropMeshes._frustum(st, (tower + Vector3(0, 13.0, 0)) * s, 3.3 * s, 0.0, 1.6 * s, 10, ROOF, 0.0)
	feet.append(Vector3(tower.x * s, tower.z * s, 4.0 * s))
	# A windpump beyond the right-hand row.
	var pump := Vector3(-(front + 16.0), 0, 0.0)
	LandmarkMeshes.strut(st, pump * s, (pump + Vector3(0, 11, 0)) * s, 0.25 * s, WOOD_GREY)
	for k2 in 8:
		var a := TAU * k2 / 8.0
		LandmarkMeshes.strut(st, (pump + Vector3(0.6, 11, 0)) * s, (pump + Vector3(0.6, 11 + sin(a) * 2.4, cos(a) * 2.4)) * s, 0.12 * s, SIGN)
	feet.append(Vector3(pump.x * s, pump.z * s, 2.5 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": _commit(st), "footprints": feet}


## Commits a SurfaceTool that may hold no faces: an empty ArrayMesh then.
static func _commit(st: SurfaceTool) -> ArrayMesh:
	return st.commit()
