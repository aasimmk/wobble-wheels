class_name CairoLandmarks
## The Cairo set pieces (content plan Part C), at golden hour: three great
## pyramids with a resting stone lion in front of them across the desert, a
## palm-lined river with sailing boats, and a mud-brick market gate the road
## drives through under striped awnings. Stylised and invented, a few big
## shapes, not copies. Local space: the road runs along Z, +X is left.

const STONE := Color("e0b46c")
const STONE_SHADE := Color("c99a55")
const STONE_DARK := Color("a87d42")
const CAP := Color("f2d7a0")
const LION := Color("d6a865")
const LION_DARK := Color("b38448")
const MUD := Color("c79a6a")
const MUD_DARK := Color("a9794d")
const AWNINGS := [Color("e8574a"), Color("41b3a3"), Color("f6d55c"), Color("fbf3e4")]
const PALM_TRUNK := Color("8f6a45")
const PALM_LEAF := Color("4f9a4a")
const SAIL := Color("fbf6ea")
const HULL := Color("8a5a3a")
const BANK := Color("b9a27a")
const SAND_DUNE := Color("e8c48c")
const SAND_DUNE_DARK := Color("d9b078")

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5


## The hero: three pyramids in a staggered line, biggest in the middle, each
## with a pale cap, and a resting lion statue with a head-dress in front,
## all far across the sand from the desert-edge straight that faces them.
static func pyramids(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var spots: Array[Vector4] = [Vector4(-62, 0, 26, 34), Vector4(0, -8, 38, 52), Vector4(58, 6, 30, 40)]
	var feet: Array[Vector3] = []
	for st: SurfaceTool in [near, far]:
		for p in spots:
			var base := Vector3(p.x, 0, p.y) * s
			ShapeKit.pyramid(st, base, p.z * s, p.w * s, STONE, 0.12)
			if st == near:
				# A pale cap on top.
				ShapeKit.pyramid(st, base + Vector3(0, p.w * 0.82, 0) * s, p.z * 0.18 * s, p.w * 0.18 * s, CAP, 0.12)
	for p in spots:
		feet.append(Vector3(p.x * s, p.y * s, p.z * 1.3 * s))
	# The lion: body, paws stretched forward (-Z), a head with a striped
	# head-dress, resting in front of the middle pyramid.
	var lion := Vector3(-6, 0, -58)
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		LandmarkMeshes.box(st, (lion + Vector3(0, 3.5, 6)) * s, Vector3(4.5, 3.5, 10.0) * s, LION)
		LandmarkMeshes.box(st, (lion + Vector3(0, 1.4, -7.5)) * s, Vector3(4.0, 1.4, 4.0) * s, LION_DARK)
		LandmarkMeshes.box(st, (lion + Vector3(0, 9.0, -2.0)) * s, Vector3(2.8, 3.0, 2.6) * s, LION)
		if detail:
			for side: float in [-1.0, 1.0]:
				LandmarkMeshes.box(st, (lion + Vector3(side * 3.6, 7.6, -1.6)) * s, Vector3(0.7, 3.2, 1.8) * s, LION_DARK)
				for k in 3:
					LandmarkMeshes.box(st, (lion + Vector3(side * 3.65, 6.0 + k * 1.2, -1.6)) * s, Vector3(0.72, 0.18, 1.82) * s, CAP)
			LandmarkMeshes.box(st, (lion + Vector3(0, 8.6, -4.7)) * s, Vector3(0.6, 1.0, 0.3) * s, LION_DARK)
			LandmarkMeshes.box(st, (lion + Vector3(0, 10.2, -4.65)) * s, Vector3(1.6, 0.25, 0.1) * s, STONE_DARK)
			LandmarkMeshes.box(st, (lion + Vector3(0, 3.2, 16.5)) * s, Vector3(0.6, 0.6, 2.0) * s, LION)
	feet.append(Vector3(lion.x * s, lion.z * s, 11.0 * s))
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet}


## A palm-lined river along local X (place it by scene transform beside a
## straight), stone banks, and two sailing boats with tall pointed sails.
## It never crosses the road.
static func river_boats(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var half_len := 120.0
	var half_w := 16.0
	WaterKit.embankments(st, -half_len * s, half_len * s, half_w * s, BANK, 0.0, BANK)
	var k := 0
	var x := -half_len + 6.0
	while x < half_len:
		for side: float in [-1.0, 1.0]:
			_palm(st, Vector3(x + side * 3.0, 0, side * (half_w + 4.0)) * s, (8.0 + (k % 3)) * s, k)
			k += 1
		x += 18.0
	for b: Vector3 in [Vector3(-40, 0, -5), Vector3(35, 0, 6)]:
		var hull := b + Vector3(0, 0.5, 0)
		LandmarkMeshes.box(st, hull * s, Vector3(4.5, 0.45, 1.4) * s, HULL)
		LandmarkMeshes.strut(st, hull * s, (hull + Vector3(1.0, 11, 0)) * s, 0.12 * s, HULL)
		var foot_a := (hull + Vector3(-3.6, 1.0, 0)) * s
		var tip := (hull + Vector3(2.0, 12.0, 0)) * s
		var foot_b := (hull + Vector3(3.4, 1.0, 0)) * s
		PropMeshes._tri(st, foot_a, tip, foot_b, SAIL, 0.0, Vector3.BACK)
		PropMeshes._tri(st, foot_a, foot_b, tip, SAIL.darkened(0.1), 0.0, Vector3.FORWARD)
	var water := WaterKit.water_material(Color("5fb3b8"), Color("2c7f8f"))
	## Life anchors: sailing boats on the mid-stream lane (the moored boats sit
	## 3.6 m or more off it); each length is how far a bow may go before 1 m
	## short of the river's end.
	var anchors: Array[Dictionary] = []
	for p: Vector2 in [Vector2(-95, 24), Vector2(-65, 54), Vector2(0, 119), Vector2(70, 49), Vector2(100, 19)]:
		anchors.append({"at": Vector3(p.x * s, WaterKit.LEVEL, 0), "radius": 14.0 * s, "dir": Vector3.RIGHT, "length": p.y * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "life_anchors": anchors,
		"footprints": WaterKit.river_footprints(-half_len * s, half_len * s, half_w * s, 3.0 * s),
		"extras": [{"name": "River", "mesh": WaterKit.river_water(-half_len * s, half_len * s, half_w * s), "material": water}]}


## Open desert on the outside of the desert-edge straight: rows of low
## sand dunes whose footprints keep the street's houses away, so the view
## across to the pyramids stays open. Place it with side_offset to the
## right of the road; local +X points back toward the road.
static func dunes(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var z := -110.0
	while z <= 110.0:
		var x := -55.0 + rng.randf_range(0.0, 8.0)
		while x <= 26.0:
			var r := rng.randf_range(6.0, 9.0)
			var p := Vector2(x, z + rng.randf_range(-3.0, 3.0)) * s
			if clear.call(p, r * s):
				var c := SAND_DUNE if rng.randf() < 0.6 else SAND_DUNE_DARK
				PropMeshes._blob(st, Vector3(p.x, 0.0, p.y), Vector3(r, rng.randf_range(1.2, 2.6), r * 0.7) * s, c, 0.0, rng.randi() % 9000, 0.12, true)
				feet.append(Vector3(p.x, p.y, r * s))
			x += 16.0
		z += 14.0
	## Life anchors: open sand along the far edge of the dune field (dunes end
	## by x = -64), where camels walk in a line parallel to the rows.
	var anchors: Array[Dictionary] = []
	for az: float in [-90.0, -45.0, 0.0, 45.0, 90.0]:
		anchors.append({"at": Vector3(-76.0, 0.0, az) * s, "radius": 10.0 * s, "dir": Vector3.FORWARD, "length": 20.0 * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "life_anchors": anchors}


## A date palm: a slightly leaning trunk and a crown of drooping fronds.
static func _palm(st: SurfaceTool, base: Vector3, height: float, seed_: int) -> void:
	var top := base + Vector3(0.6 * sin(seed_), height, 0.6 * cos(seed_))
	LandmarkMeshes.strut(st, base, top, height * 0.035, PALM_TRUNK)
	for k in 6:
		var a := TAU * k / 6.0 + seed_
		var dir := Vector3(cos(a), 0, sin(a))
		var tip := top + dir * height * 0.42 + Vector3.DOWN * height * 0.18
		var mid := top + dir * height * 0.22 + Vector3.UP * height * 0.06
		var side := dir.cross(Vector3.UP) * height * 0.07
		PropMeshes._quad(st, top, mid + side, tip, mid - side, PALM_LEAF, Vector3.UP)
		PropMeshes._quad(st, top, mid - side, tip, mid + side, PALM_LEAF.darkened(0.25), Vector3.DOWN)


## A market gate over the road: two square mud-brick towers just outside the
## walls with crenellated tops, joined by a high pointed arch, and striped
## market awnings and stalls along the street either side.
static func market_gate(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var tower_x := BAND + 3.0
	for side: float in [-1.0, 1.0]:
		LandmarkMeshes.box(st, Vector3(side * tower_x, 8.0, 0) * s, Vector3(2.6, 8.0, 3.0) * s, MUD)
		for k in 3:
			LandmarkMeshes.box(st, Vector3(side * tower_x, 16.6, -2.0 + k * 2.0) * s, Vector3(2.7, 0.6, 0.5) * s, MUD_DARK)
		feet.append(Vector3(side * tower_x * s, 0.0, 3.0 * s))
	# The pointed arch: two leaning slabs meeting high over the road, and a
	# wall band across the top.
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * (tower_x - 2.6), 9.0, 0)
		var b := Vector3(0, 13.0, 0)
		var mid := (a + b) / 2.0
		var dir := (b - a).normalized()
		var basis := Basis(dir, Vector3.BACK.cross(dir).normalized() * -1.0 if side < 0 else Vector3.BACK.cross(dir).normalized(), Vector3.BACK)
		LandmarkMeshes.box(st, mid * s, Vector3(a.distance_to(b) / 2.0 + 0.4, 0.7, 2.4) * s, MUD, basis.orthonormalized())
	LandmarkMeshes.box(st, Vector3(0, 14.6, 0) * s, Vector3(tower_x, 1.6, 2.4) * s, MUD_DARK)
	# Stalls with striped awnings along both sides of the street beyond the gate.
	var k := 0
	for z in range(-46, 47, 9):
		if absi(z) < 6:
			continue
		for side: float in [-1.0, 1.0]:
			var p := Vector2(side * (BAND + 2.8), float(z))
			if not clear.call(p * s, 2.6 * s):
				continue
			var c: Color = AWNINGS[k % AWNINGS.size()]
			LandmarkMeshes.box(st, Vector3(p.x + side * 0.8, 0.6, p.y) * s, Vector3(1.4, 0.6, 3.6) * s, MUD_DARK)
			for stripe in 4:
				var col := c if stripe % 2 == 0 else AWNINGS[3]
				var zz := p.y - 3.6 + stripe * 2.4 + 1.2
				LandmarkMeshes.box(st, Vector3(p.x, 2.9, zz) * s, Vector3(2.4, 0.1, 1.2) * s, col, Basis(Vector3.BACK, -side * 0.25))
			for pz: float in [-3.4, 3.4]:
				LandmarkMeshes.strut(st, Vector3(p.x - side * 2.0, 0, p.y + pz) * s, Vector3(p.x - side * 2.0, 2.4, p.y + pz) * s, 0.08 * s, PALM_TRUNK)
			# A heap of goods on the counter.
			PropMeshes._blob(st, Vector3(p.x + side * 0.8, 1.5, p.y - 1.4) * s, Vector3(0.9, 0.5, 0.9) * s, AWNINGS[(k + 2) % 3], 0.0, 7000 + k, 0.2)
			feet.append(Vector3(p.x * s, p.y * s, 2.6 * s))
			k += 1
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "clearance": 9.0 * s}
