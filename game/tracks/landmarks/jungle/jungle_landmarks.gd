class_name JungleLandmarks
## The Jungle set pieces (content plan Part B): a waterfall the road passes
## behind, a rope bridge over a jungle river, and a row of giant carved
## stone heads. Invented shapes, built in code; see LandmarkMeshes for what
## each returns. Local space: origin at ground level on the road's centre
## line, the road runs along Z, +X is left of the road.

const ROCK := Color("857f6b")
const ROCK_DARK := Color("67624f")
const ROCK_LIGHT := Color("a39c83")
const MOSS := Color("5f9440")
const LEAF := Color("3f7f3a")
const LEAF_LIGHT := Color("70ad4a")
const VINE := Color("4c7a33")
const WOOD := Color("8a5a35")
const ROPE := Color("c9a66b")
const STONE := Color("a7a48f")
const STONE_DARK := Color("7f7c69")
const FLOWER := Color("ef5d8b")

## Height of the jungle track's raised west straight (game/tracks/jungle.tscn).
const BRIDGE_DECK := 3.5
## Road band a landmark keeps clear of: half the road (6) plus verge (5).
const BAND := 11.0


## The hero: a mossy rock overhang spanning the road at 10 m, with a curtain
## of water falling past its left edge (+X) into a pool. Cars drive behind
## the water, between it and the boulder cliff on the right (-X).
static func waterfall(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		# The cliff on the right of the road (-X): a stack of big boulders.
		var cliff: Array[Vector4] = [
			Vector4(-21, 4, -14, 7), Vector4(-22, 5, 0, 8), Vector4(-21, 4, 14, 7),
			Vector4(-26, 11, -8, 7), Vector4(-26, 12, 7, 7), Vector4(-31, 6, 0, 8),
			Vector4(-30, 4, -20, 6), Vector4(-30, 4, 20, 6)]
		var k := 0
		for c in cliff:
			if detail or k % 2 == 0:
				PropMeshes._blob(st, Vector3(c.x, c.y, c.z) * s, Vector3(c.w, c.w * 1.1, c.w) * s, ROCK if k % 3 else ROCK_DARK, 0.0, 40 + k, 0.2)
			k += 1
		# The overhang: wide flat boulders bridging the road at about 11 m,
		# from the cliff top over to two pillars on the left past the water.
		for x in range(-20, 20, 4):
			var r := Vector3(3.4, 1.6, 9.5)
			PropMeshes._blob(st, Vector3(x, 12.0, 0) * s, r * s, ROCK if x % 8 == 0 else ROCK_LIGHT, 0.0, 70 + x, 0.12)
			# Moss and ferns on the top.
			if detail:
				PropMeshes._blob(st, Vector3(x + 1.0, 13.6, -3.0 + (x % 3)) * s, Vector3(2.6, 1.2, 3.0) * s, MOSS, 0.0, 90 + x, 0.25)
				PropMeshes._blob(st, Vector3(x - 1.0, 13.8, 4.0) * s, Vector3(2.2, 1.4, 2.4) * s, LEAF, 0.0, 120 + x, 0.25)
		# Two rock pillars on the left hold up the lip, either side of the water.
		for z: float in [-10.5, 10.5]:
			for y: float in [2.5, 6.5, 10.0]:
				PropMeshes._blob(st, Vector3(16.5, y, z) * s, Vector3(3.0, 2.6, 3.0) * s, ROCK_DARK if y < 5 else ROCK, 0.0, int(200 + y * 7 + z), 0.15)
		if not detail:
			continue
		# Vines hanging off the lip over the verges only, never over the road.
		for i in 14:
			var x := -14.0 + i * 2.3
			if absf(x) < BAND + 1.0:
				continue
			for z: float in [-8.5, -3.0, 3.5, 8.0]:
				var top := Vector3(x, 10.6, z + (i % 3) * 0.6) * s
				LandmarkMeshes.strut(near, top, top + Vector3(0.2, -3.5 - (i % 4), 0) * s, 0.09 * s, VINE)
		# Leaves along the lip's edges, the jungle growing over the rock.
		for i in 12:
			var x := lerpf(-19.0, 19.0, i / 11.0)
			for z: float in [-9.8, 9.8]:
				PropMeshes._blob(near, Vector3(x, 11.0, z) * s, Vector3(1.6, 1.0, 1.2) * s, LEAF_LIGHT if i % 2 else LEAF, 0.0, 300 + i + int(z), 0.3)
		# Rocks round the pool and a few pink flowers.
		for i in 10:
			var a := TAU * i / 10.0
			var p := Vector3(20.0 + cos(a) * 6.5, 0.4, sin(a) * 6.5)
			if p.x < 14.5:
				continue
			PropMeshes._blob(near, p * s, Vector3(1.6, 1.0, 1.4) * s, ROCK_DARK, 0.0, 400 + i, 0.25)
			PropMeshes._blob(near, (p + Vector3(0.5, 1.2, 0.3)) * s, Vector3(0.4, 0.35, 0.4) * s, FLOWER, 0.0, 450 + i, 0.2)
	var feet: Array[Vector3] = [
		Vector3(16.5, -10.5, 3.6), Vector3(16.5, 10.5, 3.6), Vector3(20.0, 0.0, 6.0),
		Vector3(-22.0, 0.0, 8.0), Vector3(-22.0, -14.0, 7.0), Vector3(-22.0, 14.0, 7.0),
		Vector3(-30.0, -20.0, 6.0), Vector3(-30.0, 20.0, 6.0), Vector3(-31.0, 0.0, 8.0)]
	for i in feet.size():
		feet[i] = Vector3(feet[i].x * s, feet[i].y * s, feet[i].z * s)
	## Life anchors: the pool at the foot of the falls, where fish leap.
	var anchors: Array[Dictionary] = [{"at": Vector3(20.0 * s, WaterKit.LEVEL, 0), "radius": 4.5 * s}]
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"clearance": 10.0 * s, "life_anchors": anchors,
		"extras": [
			{"name": "Waterfall", "mesh": WaterKit.curtain(14.0 * s, -8.0 * s, 8.0 * s, 10.6 * s, -1.0),
				"material": WaterKit.waterfall_material(16.0 * s, 10.6 * s)},
			{"name": "Pool", "mesh": WaterKit.pool_water(Vector3(20, 0, 0) * s, 6.0 * s),
				"material": WaterKit.water_material(Color("7cc7b8"), Color("2f8a86"))}]}


## A rope bridge: the raised straight's deck (built by the track) gets tall
## timber posts and sagging rope rails, over a jungle river that runs from
## a pool inside the loop (+X) out past the track (-X).
static func rope_bridge(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var post_x := 10.0
	var top := BRIDGE_DECK + 5.5
	var posts: Array[float] = [-24.0, -8.0, 8.0, 24.0]
	for side: float in [-1.0, 1.0]:
		for z in posts:
			var base := Vector3(side * post_x, 0, z)
			PropMeshes._frustum(st, base * s, 0.45 * s, 0.35 * s, top * s, 6, WOOD, 0.0)
			# A cross-tie at deck height so the post reads as part of the bridge.
			LandmarkMeshes.strut(st, Vector3(side * post_x, BRIDGE_DECK - 0.2, z) * s, Vector3(side * (post_x - 1.4), BRIDGE_DECK - 0.2, z) * s, 0.2 * s, WOOD)
		for i in posts.size() - 1:
			# Two rope rails per span: one sags from the post tops, one runs
			# at hand height; short ropes tie them together.
			_sag(st, Vector3(side * post_x, top - 0.3, posts[i]) * s, Vector3(side * post_x, top - 0.3, posts[i + 1]) * s, 2.2 * s, 8, 0.08 * s, ROPE)
			_sag(st, Vector3(side * post_x, BRIDGE_DECK + 1.6, posts[i]) * s, Vector3(side * post_x, BRIDGE_DECK + 1.6, posts[i + 1]) * s, 0.4 * s, 4, 0.08 * s, ROPE)
			for k in range(1, 4):
				var t := k / 4.0
				var z := lerpf(posts[i], posts[i + 1], t)
				var sag := 4.0 * t * (1.0 - t)
				LandmarkMeshes.strut(st, Vector3(side * post_x, top - 0.3 - sag * 2.2, z) * s, Vector3(side * post_x, BRIDGE_DECK + 1.6 - sag * 0.4, z) * s, 0.05 * s, ROPE)
	# River banks: boulders and ferns along both banks, outside the road band.
	var half_w := 8.0
	for i in 16:
		var x := lerpf(-70.0, 30.0, i / 15.0)
		if absf(x) < BAND + 3.0:
			continue
		for side: float in [-1.0, 1.0]:
			PropMeshes._blob(st, Vector3(x + (i % 3), 0.5, side * (half_w + 0.8)) * s, Vector3(1.8, 1.0, 1.4) * s, ROCK if i % 2 else ROCK_DARK, 0.0, 500 + i * 2 + int(side), 0.25)
			if i % 3 == 0:
				PropMeshes._blob(st, Vector3(x + 1.5, 1.4, side * (half_w + 2.4)) * s, Vector3(1.6, 1.2, 1.6) * s, LEAF_LIGHT, 0.0, 560 + i, 0.3)
	# The pool the river runs out of, ringed with rocks.
	var pool := Vector3(42, 0, 0)
	for i in 14:
		var a := TAU * i / 14.0
		if absf(a - PI) < 0.45:
			continue
		PropMeshes._blob(st, (pool + Vector3(cos(a), 0, sin(a)) * 13.5 + Vector3(0, 0.5, 0)) * s, Vector3(2.0, 1.1, 1.8) * s, ROCK_DARK, 0.0, 600 + i, 0.25)
	var feet := WaterKit.river_footprints(-70.0 * s, 28.0 * s, half_w * s, 1.5 * s)
	feet.append(Vector3(pool.x * s, 0.0, 15.0 * s))
	feet.append(Vector3((pool.x - 8.0) * s, 9.0 * s, 8.0 * s))
	feet.append(Vector3((pool.x - 8.0) * s, -9.0 * s, 8.0 * s))
	var water := WaterKit.water_material(Color("7cc7b8"), Color("2f8a86"))
	## Life anchors: stretches of the river either side of the road and the
	## pool, where crocodiles float (Landmark drops any near the road).
	var anchors: Array[Dictionary] = [
		{"at": Vector3(-34.0 * s, WaterKit.LEVEL, 0), "radius": 5.5 * s, "dir": Vector3.RIGHT},
		{"at": Vector3(-54.0 * s, WaterKit.LEVEL, 0), "radius": 5.5 * s, "dir": Vector3.RIGHT},
		{"at": Vector3(22.0 * s, WaterKit.LEVEL, 0), "radius": 5.0 * s, "dir": Vector3.RIGHT},
		{"at": pool * s + Vector3(0, WaterKit.LEVEL, 0), "radius": 9.0 * s}]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"clearance": top * s, "life_anchors": anchors,
		"extras": [
			{"name": "River", "mesh": WaterKit.river_water(-70.0 * s, 32.0 * s, half_w * s), "material": water},
			{"name": "Pool", "mesh": WaterKit.pool_water(pool * s, 14.0 * s, 20), "material": water}]}


## Three giant carved stone heads in a row on the left of the road, half
## swallowed by the jungle: round faces with big eyes and leafy crowns.
static func stone_heads(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var spots: Array[Vector3] = [Vector3(18, 0, -14), Vector3(21, 0, 0), Vector3(18, 0, 14)]
	var k := 0
	for p in spots:
		var h := 7.5 + k * 1.2
		var face := Basis(Vector3.UP, (k - 1) * 0.35 - PI / 2.0)
		# Head: a stack of tapering blocks, then the brow, nose and eyes on
		# the side that faces the road (-X).
		LandmarkMeshes.box(st, (p + Vector3(0, h * 0.35, 0)) * s, Vector3(2.6, h * 0.35, 2.4) * s, STONE, face)
		LandmarkMeshes.box(st, (p + Vector3(0, h * 0.82, 0)) * s, Vector3(2.4, h * 0.12, 2.2) * s, STONE_DARK, face)
		var front := face * Vector3(0, 0, -1)
		var across := face * Vector3(1, 0, 0)
		LandmarkMeshes.box(st, (p + front * 2.5 + Vector3(0, h * 0.68, 0)) * s, Vector3(2.0, 0.35, 0.3) * s, STONE_DARK, face)
		LandmarkMeshes.box(st, (p + front * 2.7 + Vector3(0, h * 0.45, 0)) * s, Vector3(0.45, 1.1, 0.5) * s, STONE, face)
		for e: float in [-1.0, 1.0]:
			var eye := p + front * 2.45 + across * e * 1.1 + Vector3(0, h * 0.58, 0)
			PropMeshes._blob(st, eye * s, Vector3(0.55, 0.55, 0.3) * s, Color("efece0"), 0.0, 700 + k * 2 + int(e), 0.05)
			PropMeshes._blob(st, (eye + front * 0.25) * s, Vector3(0.28, 0.28, 0.15) * s, Color("33302a"), 0.0, 710 + k * 2 + int(e), 0.05)
		LandmarkMeshes.box(st, (p + front * 2.5 + Vector3(0, h * 0.25, 0)) * s, Vector3(1.2, 0.2, 0.25) * s, STONE_DARK, face)
		# Leafy crown and moss.
		for i in 5:
			var a := TAU * i / 5.0 + k
			PropMeshes._blob(st, (p + Vector3(cos(a) * 1.6, h + 0.4, sin(a) * 1.6)) * s, Vector3(1.6, 0.9, 1.6) * s, LEAF if i % 2 else LEAF_LIGHT, 0.0, 720 + k * 5 + i, 0.3)
		PropMeshes._blob(st, (p + Vector3(0, 0.6, 0) - front * 1.5) * s, Vector3(3.2, 1.4, 2.8) * s, MOSS, 0.0, 760 + k, 0.3)
		feet.append(Vector3(p.x * s, p.z * s, 4.2 * s))
		k += 1
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}


## A rope or cable hanging from a to b, sagging `sag` metres in the middle,
## in `segments` straight pieces.
static func _sag(st: SurfaceTool, a: Vector3, b: Vector3, sag: float, segments: int, radius: float, color: Color) -> void:
	var prev := a
	for k in range(1, segments + 1):
		var t := float(k) / segments
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		LandmarkMeshes.strut(st, prev, p, radius, color)
		prev = p
