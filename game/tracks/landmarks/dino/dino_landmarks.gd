class_name DinoLandmarks
## The Dino Valley set pieces (content plan Part B): a mossy stone bridge
## over the road with a friendly long-neck dinosaur standing on it, a reedy
## lake where another one wades, and a smoking volcano far off. Friendly,
## rounded, invented animals; none of them ever stands on the road band.
## Local space: the road runs along Z, +X is left of the road.

const STONE := Color("a89a84")
const STONE_DARK := Color("85796a")
const MOSS := Color("6f9a4a")
const DINO := Color("7cb36a")
const DINO_BELLY := Color("c9dc9a")
const DINO_SPOTS := Color("5a9a52")
const DINO_B := Color("d99a5a")
const DINO_B_BELLY := Color("f2d2a0")
const EYE := Color("2b2d42")
const REED := Color("5f8f3a")
const ROCK := Color("5a4f4c")
const ROCK_TOP := Color("3a3436")
const SMOKE := Color("d8d4d0")

## Half the road (6.5) plus the verge (6) plus the wall gap (1).
const BAND := 13.5
const DECK := 9.0


## The hero: a round-arched stone bridge high over the road on two thick
## piers outside the walls, and a long-neck dinosaur standing on top of it,
## neck curving up and head turned to watch the cars pass underneath.
static func neck_bridge(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var pier_x := BAND + 4.5
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		for side: float in [-1.0, 1.0]:
			LandmarkMeshes.box(st, Vector3(side * pier_x, DECK / 2.0, 0) * s, Vector3(3.0, DECK / 2.0, 4.0) * s, STONE)
			if detail:
				LandmarkMeshes.box(st, Vector3(side * pier_x, 0.8, 0) * s, Vector3(3.6, 0.8, 4.6) * s, STONE_DARK)
		# The arch under the deck and the deck itself, with a mossy top.
		ShapeKit.arch(st, Vector3(0, 0, 0) * s, (pier_x - 3.0) * s, 3.0 * s, 1.4 * s, 7.6 * s, STONE, 10 if detail else 5, (DECK - 3.0) * s)
		LandmarkMeshes.box(st, Vector3(0, DECK + 1.2, 0) * s, Vector3(pier_x + 3.0, 1.0, 4.0) * s, STONE)
		LandmarkMeshes.box(st, Vector3(0, DECK + 2.3, 0) * s, Vector3(pier_x + 3.0, 0.12, 4.05) * s, MOSS)
		_long_neck(st, Vector3(-4.0, DECK + 2.4, 0) * s, s, detail)
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		feet.append(Vector3(side * pier_x * s, 0.0, 4.4 * s))
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"clearance": 6.5 * s}


## A friendly long-neck: round body on four pillar legs, a long neck curving
## up and forward (-Z) to a small head, and a long tail. Standing at `base`.
static func _long_neck(st: SurfaceTool, base: Vector3, s: float, detail: bool) -> void:
	var body := base + Vector3(0, 4.2, 1.0) * s
	PropMeshes._blob(st, body, Vector3(3.0, 2.6, 5.0) * s, DINO, 0.0, 811, 0.05)
	if detail:
		PropMeshes._blob(st, body + Vector3(0, -0.9, 0), Vector3(2.6, 1.8, 4.3) * s, DINO_BELLY, 0.0, 812, 0.03)
		for k in 4:
			PropMeshes._blob(st, body + Vector3(-1.2 + (k % 2) * 2.4, 2.1, -2.0 + k * 1.2) * s, Vector3(0.6, 0.3, 0.6) * s, DINO_SPOTS, 0.0, 820 + k, 0.0)
	for x: float in [-1.6, 1.6]:
		for z: float in [-2.6, 3.4]:
			PropMeshes._frustum(st, base + Vector3(x, 0, z + 1.0) * s, 0.9 * s, 0.8 * s, 3.4 * s, 6, DINO, 0.0)
	# Neck: a chain of short segments curving up and forward.
	var prev := body + Vector3(0, 1.2, -3.8) * s
	var steps := 7 if detail else 4
	for k in steps:
		var t := float(k + 1) / steps
		var p := body + Vector3(0, 1.2 + 9.0 * sin(t * PI * 0.5), -3.8 - 5.5 * t + 2.0 * t * t) * s
		LandmarkMeshes.strut(st, prev, p, (1.0 - 0.45 * t) * s, DINO)
		prev = p
	PropMeshes._blob(st, prev + Vector3(0, 0.2, -0.6) * s, Vector3(0.9, 0.75, 1.4) * s, DINO, 0.0, 830, 0.04)
	if detail:
		for x: float in [-0.55, 0.55]:
			PropMeshes._blob(st, prev + Vector3(x, 0.55, -1.0) * s, Vector3(0.2, 0.2, 0.2) * s, EYE, 0.0, 831, 0.0)
	# Tail tapering back and down.
	prev = body + Vector3(0, 0.2, 4.6) * s
	for k in (5 if detail else 3):
		var t := float(k + 1) / (5 if detail else 3)
		var p := body + Vector3(0.8 * sin(t * 2.0), 0.2 - 2.4 * t, 4.6 + 6.0 * t) * s
		LandmarkMeshes.strut(st, prev, p, (0.9 - 0.7 * t) * s, DINO)
		prev = p


## A round lake with reeds round its edge, mossy rocks, and an orange
## three-horned dinosaur wading in the shallows (a gentle grazer).
static func dino_lake(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var r := 30.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 8840
	for k in 26:
		var a := TAU * k / 26.0 + rng.randf_range(-0.05, 0.05)
		var p := Vector3(cos(a), 0, sin(a)) * (r + rng.randf_range(-1.0, 1.5)) * s
		for j in 3:
			var q := p + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)) * s
			LandmarkMeshes.strut(st, q, q + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(1.6, 2.8), 0) * s, 0.06 * s, REED)
		if k % 5 == 0:
			PropMeshes._blob(st, p * 1.06 + Vector3(0, 0.5, 0) * s, Vector3(1.8, 1.0, 1.4) * s, STONE_DARK, 0.0, 8850 + k, 0.2)
			PropMeshes._blob(st, p * 1.06 + Vector3(0, 1.1, 0) * s, Vector3(1.4, 0.3, 1.1) * s, MOSS, 0.0, 8870 + k, 0.2, true)
	_horned_grazer(st, Vector3(-10, 0, 6) * s, s, 0.6)
	## Life anchors: 0-2 are open water where fish leap (clear of the grazer
	## at x -10, z 6); 3 is the shore ground past the reeds and rocks, where a
	## long-neck dinosaur grazes.
	var anchors: Array[Dictionary] = [
		{"at": Vector3(8.0, WaterKit.LEVEL, -6.0) * s, "radius": 14.0 * s},
		{"at": Vector3(12.0, WaterKit.LEVEL, 12.0) * s, "radius": 8.0 * s},
		{"at": Vector3(-8.0, WaterKit.LEVEL, -16.0) * s, "radius": 8.0 * s},
		{"at": Vector3(38.5, 0.0, 0.0) * s, "radius": 2.5 * s}]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [Vector3(0, 0, (r + 3.0) * s)],
		"life_anchors": anchors,
		"extras": [{"name": "Lake", "mesh": WaterKit.pool_water(Vector3.ZERO, r * s, 20),
			"material": WaterKit.water_material(Color("7cc4b8"), Color("3a8a8f"))}]}


## A three-horned grazer: chunky body, frill, three horns, stubby legs.
## Facing -Z, turned `yaw` radians.
static func _horned_grazer(st: SurfaceTool, at: Vector3, s: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var body := at + b * (Vector3(0, 2.0, 0) * s)
	PropMeshes._blob(st, body, Vector3(2.4, 1.7, 2.8) * s, DINO_B, 0.0, 890, 0.05)
	PropMeshes._blob(st, body + b * (Vector3(0, -0.6, 0) * s), Vector3(1.8, 1.2, 2.8) * s, DINO_B_BELLY, 0.0, 891, 0.03)
	var head := body + b * (Vector3(0, 0.4, -3.4) * s)
	PropMeshes._blob(st, head, Vector3(1.3, 1.1, 1.5) * s, DINO_B, 0.0, 892, 0.04)
	PropMeshes._blob(st, head + b * (Vector3(0, 1.0, 0.8) * s), Vector3(2.0, 1.6, 0.4) * s, DINO_B_BELLY, 0.0, 893, 0.02)
	for h: Vector3 in [Vector3(-0.6, 0.9, -0.6), Vector3(0.6, 0.9, -0.6), Vector3(0, 0.2, -1.4)]:
		var root := head + b * (h * s)
		LandmarkMeshes.strut(st, root, root + b * (Vector3(0, 0.6, -1.2) * s), 0.18 * s, DINO_B_BELLY)
	for x: float in [-1.2, 1.2]:
		for z: float in [-1.8, 1.8]:
			PropMeshes._frustum(st, at + b * (Vector3(x, 0, z) * s), 0.55 * s, 0.5 * s, 1.4 * s, 6, DINO_B, 0.0)


## A volcano far beyond the valley with a dark crater rim and a soft plume
## of smoke leaning away on the wind. Scenery only, never near the road.
static func far_volcano(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	ShapeKit.cone(st, Vector3.ZERO, 110.0 * s, 26.0 * s, 95.0 * s, 12, 6, Color("6a5a52"), ROCK_TOP, 0.8, 8801)
	for k in 5:
		var t := float(k)
		PropMeshes._blob(st, Vector3(t * 6.0, 105.0 + t * 12.0, t * 3.0) * s, Vector3(14.0 + t * 3.0, 9.0 + t * 1.5, 14.0 + t * 3.0) * s,
			SMOKE.darkened(0.04 * t), 0.0, 8810 + k, 0.12)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [Vector3(0, 0, 115.0 * s)]}
