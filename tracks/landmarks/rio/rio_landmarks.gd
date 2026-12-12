class_name RioLandmarks
## The Rio de Janeiro set pieces (content plan Part C), on a sunny day: a
## tall rounded granite peak with a forested foot and a cable-car line up
## to its summit from a lower hill, two cabins gliding up and down; two
## rounded rock islands in the bay; and a seafront promenade paved in a
## black-and-white wave pattern beside a sandy beach. Stylised and invented,
## a few big shapes, not copies, and no statues of real works. Local space:
## the road runs along Z, +X is left of the road.

const FOREST := Color("3f8a4a")
const FOREST_DARK := Color("2f6f3c")
const ROCK := Color("8a8478")
const ROCK_DARK := Color("6a6458")
const GRANITE := Color("b3a596")
const GRANITE_DARK := Color("8c7f73")
const STATION := Color("f2efe6")
const STATION_ROOF := Color("e8574a")
const CABLE := Color("4a4a50")
const CABINS := [Color("e8574a"), Color("f6c445")]
const CABIN_GLASS := Color("bfe4f2")
const PAVE_DARK := Color("3a3a40")
const PAVE_LIGHT := Color("f2efe6")
const SAND := Color("f0d9a8")
const UMBRELLAS := [Color("f6d55c"), Color("41b3a3"), Color("e8574a"), Color("5b8def")]

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5
## Height of the big peak and its base radius, at size 1.
const PEAK_HEIGHT := 165.0
const PEAK_RADIUS := 70.0
## The lower hill the cable starts from, and where it may stand (tried in
## order until one is off the road band).
const HILL_HEIGHT := 55.0
const HILL_RADIUS := 32.0
const HILL_SPOTS: Array[Vector2] = [Vector2(-30, 105), Vector2(-75, 95), Vector2(40, 110), Vector2(-110, 40)]


## The hero: a tall granite peak with rounded shoulders, leaning a little,
## pale rock streaked darker, with a forested skirt round its foot. A lower
## forested hill stands beside it, and a cable-car line runs from a station
## on the hill to a station on the summit; two cabins (extras) glide along
## it in turn, one going up while the other comes down.
static func granite_peak(size: float, clear: Callable) -> Dictionary:
	var s := size
	var hill2 := HILL_SPOTS[0]
	for spot in HILL_SPOTS:
		if clear.call(spot * s, (HILL_RADIUS + 4.0) * s):
			hill2 = spot
			break
	var hill := Vector3(hill2.x, 0, hill2.y)
	var lean := Vector3(-10.0, 0, 6.0)
	var summit := lean + Vector3(0, PEAK_HEIGHT, 0)
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		_rounded_peak(st, Vector3.ZERO, PEAK_RADIUS * s, PEAK_HEIGHT * s, lean * s, 14 if detail else 8, 12 if detail else 6, 6600)
		_rounded_peak(st, hill * s, HILL_RADIUS * s, HILL_HEIGHT * s, Vector3.ZERO, 10 if detail else 6, 6 if detail else 3, 6610, true)
		# Stations: a white box with a red roof on each top.
		for top: Vector3 in [summit, hill + Vector3(0, HILL_HEIGHT, 0)]:
			LandmarkMeshes.box(st, (top + Vector3(0, 2.5, 0)) * s, Vector3(5.0, 3.5, 4.0) * s, STATION)
			LandmarkMeshes.box(st, (top + Vector3(0, 6.4, 0)) * s, Vector3(5.6, 0.5, 4.6) * s, STATION_ROOF)
		if detail:
			# Trees round the forested skirt of both peaks.
			var rng := RandomNumberGenerator.new()
			rng.seed = 6620
			for k in 26:
				var a := rng.randf() * TAU
				var r := PEAK_RADIUS * rng.randf_range(0.82, 1.0)
				PropMeshes._blob(st, Vector3(cos(a) * r, rng.randf_range(4.0, 16.0), sin(a) * r) * s, Vector3(7.0, 6.0, 7.0) * s, FOREST_DARK, 0.0, 6630 + k, 0.2)
	# The cable: two ropes a few metres apart from station to station.
	var a := hill + Vector3(0, HILL_HEIGHT + 5.0, 0)
	var b := summit + Vector3(0, 5.0, 0)
	var across := (b - a).cross(Vector3.UP).normalized() * 2.2
	for st: SurfaceTool in [near, far]:
		for side: float in [-1.0, 1.0]:
			LandmarkMeshes.strut(st, (a + across * side) * s, (b + across * side) * s, 0.22 * s, CABLE)
	var extras: Array = []
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var from := (a + across * side).lerp(b + across * side, 0.06) * s
		var to := (a + across * side).lerp(b + across * side, 0.94) * s
		extras.append({"name": "Cabin%d" % (k + 1), "mesh": _cabin(s, CABINS[k]), "material": LandmarkMeshes.material(),
			"path": [from, to], "period": 44.0, "phase": 0.5 * k})
	var feet: Array[Vector3] = [Vector3(0, 0, (PEAK_RADIUS + 6.0) * s), Vector3(hill.x * s, hill.z * s, (HILL_RADIUS + 4.0) * s)]
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet, "extras": extras}


## A rounded peak: rings from `radius` at the foot closing to a point at
## `height`, the profile bulging out like a loaf so the top is round, not
## pointed. The middle drifts by `lean` toward the top. Pale granite with
## darker vertical streaks, and the lowest quarter green (a forested foot);
## `wooded` makes it green all over.
static func _rounded_peak(st: SurfaceTool, base: Vector3, radius: float, height: float, lean: Vector3, sides: int,
		rings: int, seed_: int, wooded := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var jitter: Array[float] = []
	for k in sides:
		jitter.append(rng.randf_range(0.92, 1.08))
	var prev: Array[Vector3] = []
	for r in rings + 1:
		var t := float(r) / rings
		var ring_r := radius * sqrt(maxf(1.0 - pow(t, 2.4), 0.0))
		var centre := base + lean * t + Vector3(0, height * t, 0)
		var ring: Array[Vector3] = []
		for k in sides:
			var ang := TAU * k / sides
			ring.append(centre + Vector3(cos(ang), 0, sin(ang)) * ring_r * jitter[k])
		if r > 0:
			for k in sides:
				var k1 := (k + 1) % sides
				var green := wooded or t <= 0.25
				var c := (FOREST if r % 2 else FOREST_DARK) if green else (GRANITE_DARK if k % 3 == 0 else GRANITE)
				var out := ((prev[k] + prev[k1]) / 2.0 - (base + lean * t)).normalized()
				out.y = 0.0
				PropMeshes._quad(st, prev[k], prev[k1], ring[k1], ring[k], c, out.normalized() + Vector3.UP * (0.3 + t))
		prev = ring


## One cable-car cabin hanging from its grip at the origin: a hanger, a
## coloured box with a band of windows and a little roof.
static func _cabin(s: float, color: Color) -> ArrayMesh:
	var st := PropMeshes._begin()
	LandmarkMeshes.strut(st, Vector3.ZERO, Vector3(0, -3.0, 0) * s, 0.15 * s, CABLE)
	LandmarkMeshes.box(st, Vector3(0, -3.2, 0) * s, Vector3(1.6, 0.25, 1.6) * s, CABLE)
	LandmarkMeshes.box(st, Vector3(0, -5.4, 0) * s, Vector3(2.0, 2.0, 2.6) * s, color)
	LandmarkMeshes.box(st, Vector3(0, -4.9, 0) * s, Vector3(2.05, 0.7, 2.65) * s, CABIN_GLASS)
	return st.commit()


## Two rounded rock islands in the bay, forest on their shoulders: a big
## one and a smaller one beside it. No cable here; the line is on the hero.
static func bay_dome(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0, 0), Vector3(36.0, 44.0, 32.0) * s, ROCK, 0.0, 6700, 0.06, true)
	PropMeshes._blob(st, Vector3(0, 2.0, 0), Vector3(40.0, 12.0, 36.0) * s, FOREST, 0.0, 6701, 0.12, true)
	PropMeshes._blob(st, Vector3(-80, 0, 20) * s, Vector3(34.0, 24.0, 30.0) * s, ROCK_DARK, 0.0, 6702, 0.1, true)
	PropMeshes._blob(st, Vector3(-80, 1.0, 20) * s, Vector3(37.0, 10.0, 33.0) * s, FOREST, 0.0, 6703, 0.12, true)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(),
		"footprints": [Vector3(0, 0, 42.0 * s), Vector3(-80.0 * s, 20.0 * s, 36.0 * s)]}


## The seafront: a promenade paved in black and white waves along the road
## (local Z, off the road band), then a strip of beach with umbrellas.
## Place it with side_offset to put it on the sea side; the beach is narrow
## so it fits between the paving and Rio's shoreline (keep_on_land drops
## whatever would still stand in the water).
static func wave_promenade(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var half_len := 60.0
	ShapeKit.ground_patch(st, Vector3(-6.0, 0, 0) * s, Vector2(6.0, half_len) * s, 1.5 * s, 0.04, [PAVE_LIGHT, PAVE_DARK], clear,
		func(i: int, j: int) -> int: return 1 if int(floor(float(j) / 2.0 + 1.6 * sin(float(i) * 0.9))) % 2 == 0 else 0)
	ShapeKit.ground_patch(st, Vector3(-16.5, 0, 0) * s, Vector2(4.5, half_len) * s, 3.0 * s, 0.03, [SAND, SAND.darkened(0.04)], clear,
		func(i: int, j: int) -> int: return (i + j) % 2)
	var feet: Array[Vector3] = []
	var k := 0
	for z in range(-54, 55, 12):
		var p := Vector2(-14.5 - (k % 2) * 2.5, float(z)) * s
		if not clear.call(p, 2.5 * s):
			continue
		LandmarkMeshes.strut(st, Vector3(p.x, 0, p.y), Vector3(p.x, 3.0 * s, p.y), 0.08 * s, PAVE_LIGHT)
		PropMeshes._frustum(st, Vector3(p.x, 2.4 * s, p.y), 2.2 * s, 0.0, 1.0 * s, 8, UMBRELLAS[k % UMBRELLAS.size()], 0.0)
		feet.append(Vector3(p.x, p.y, 2.4 * s))
		k += 1
	for z in range(-50, 51, 20):
		feet.append(Vector3(-14.0 * s, z * s, 8.0 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}
