class_name VolcanoLandmarks
## The Volcano set pieces (content plan Part B): the smoking volcano the road
## climbs toward, lava rivers glowing behind the walls, and a stone bridge
## the road jumps across over a lava channel. Lava is scenery only: it lies
## off the road band (the `clear` callable keeps every lava cell off it), so
## no car can ever reach it. Local space: the road runs along Z, +X is left.

const ROCK := Color("4a3f3d")
const ROCK_DARK := Color("352c2b")
const ROCK_LIGHT := Color("6a5c57")
const ASH := Color("8f8682")
const SMOKE := Color("b9b3b0")
const SMOKE_DARK := Color("8d8784")
const STONE := Color("8b7f74")
const STONE_DARK := Color("6d6259")
const EMBER := Color("ff8a2a")

## Height of the bridge deck on game/tracks/volcano.tscn.
const BRIDGE_DECK := 5.0
## Half the road (6.5) plus the verge (6) plus the wall gap (1).
const BAND := 13.5


## The hero: a big volcano cone with a dark crater rim, a lava lake in the
## crater, lava streams down two flanks and a tall plume of smoke (still
## puffs, nothing flashes).
static func volcano_peak(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var radius := 46.0 * s
	var height := 52.0 * s
	var top := 11.0 * s
	ShapeKit.cone(near, Vector3.ZERO, radius, top, height, 18, 7, ROCK, ROCK_DARK, 0.85, 51)
	ShapeKit.cone(far, Vector3.ZERO, radius, top, height, 10, 3, ROCK, ROCK_DARK, 0.85, 51)
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		# Smoke: a leaning stack of puffs, wider as it rises.
		for k in (7 if detail else 4):
			var t := float(k) / 6.0
			var c := Vector3(lerpf(0.0, -14.0, t * t), height / s + 6.0 + k * 7.5, lerpf(0.0, 6.0, t)) * s
			var r := lerpf(6.0, 13.0, t) * s
			PropMeshes._blob(st, c, Vector3(r, r * 0.7, r), SMOKE if k % 2 else SMOKE_DARK, 0.0, 60 + k, 0.22)
	# Ash ridges and boulders round the foot.
	for k in 14:
		var a := TAU * k / 14.0 + 0.2
		PropMeshes._blob(near, Vector3(cos(a), 0.0, sin(a)) * (radius + 2.0 * s) + Vector3(0, 2.0 * s, 0), Vector3(5.0, 3.0, 4.0) * s, ROCK_LIGHT if k % 3 else ASH, 0.0, 90 + k, 0.3)
	# Lava: the crater lake and two streams running down the flanks.
	var lava := PropMeshes._begin()
	for k in 14:
		var a0 := TAU * k / 14.0
		var a1 := TAU * (k + 1) / 14.0
		PropMeshes._tri(lava, Vector3(0, height - 0.6 * s, 0), Vector3(cos(a0), 0, sin(a0)) * top * 0.92 + Vector3(0, height - 0.6 * s, 0),
			Vector3(cos(a1), 0, sin(a1)) * top * 0.92 + Vector3(0, height - 0.6 * s, 0), Color.WHITE, 1.0, Vector3.UP)
	for heading: float in [-2.4, 0.9]:
		var dir := Vector3(cos(heading), 0, sin(heading))
		var side := dir.cross(Vector3.UP)
		var steps := 8
		for k in steps:
			var t0 := float(k) / steps
			var t1 := float(k + 1) / steps
			var w0 := lerpf(2.0, 4.5, t0) * s
			var w1 := lerpf(2.0, 4.5, t1) * s
			var p0 := dir * lerpf(top, radius, pow(t0, 1.25)) + Vector3(0, lerpf(height, 0.0, t0) + 0.4 * s, 0) + side * sin(t0 * 5.0) * 2.0 * s
			var p1 := dir * lerpf(top, radius, pow(t1, 1.25)) + Vector3(0, lerpf(height, 0.0, t1) + 0.4 * s, 0) + side * sin(t1 * 5.0) * 2.0 * s
			var out := (dir * height / radius + Vector3.UP).normalized()
			PropMeshes._tri(lava, p0, p1, p1 + side * w1, Color.WHITE, 1.0, out)
			PropMeshes._tri(lava, p0, p1 + side * w1, p0 + side * w0, Color.WHITE, 0.0, out)
			PropMeshes._tri(lava, p0, p1 - side * w1, p1, Color.WHITE, 0.0, out)
			PropMeshes._tri(lava, p0, p0 - side * w0, p1 - side * w1, Color.WHITE, 0.0, out)
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(),
		"footprints": [Vector3(0, 0, radius + 3.0 * s)],
		"extras": [{"name": "Lava", "mesh": lava.commit(), "material": lava_material()}]}


## A lava river behind the walls: a glowing channel along local Z, laid
## only where it keeps off the road band, with dark rock banks and steam
## vents. Placed beside the road with side_offset.
static func lava_river(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var lava := PropMeshes._begin()
	var half_w := 4.0 * s
	var cells := lava_strip(lava, Vector3.ZERO, 55.0 * s, half_w, 3.0 * s, clear, Vector3.BACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	var feet: Array[Vector3] = []
	var z := -54.0 * s
	while z <= 54.0 * s:
		for side: float in [-1.0, 1.0]:
			var p := Vector2(side * (half_w + 1.4 * s), z + rng.randf_range(-1.5, 1.5) * s)
			if clear.call(p, 1.8 * s):
				PropMeshes._blob(st, Vector3(p.x, 0.6 * s, p.y), Vector3(2.0, 1.1, 1.8) * s, ROCK_DARK if rng.randf() < 0.5 else ROCK, 0.0, rng.randi() % 9000, 0.3)
		feet.append(Vector3(0, z, half_w + 2.0 * s))
		z += 6.0 * s
	# Two steam vents: low grey puffs on the banks.
	for vz: float in [-24.0, 30.0]:
		var p := Vector2(-(half_w / s + 4.0), vz) * s
		if clear.call(p, 3.0 * s):
			for k in 3:
				PropMeshes._blob(st, Vector3(p.x, (2.0 + k * 2.6) * s, p.y), Vector3(1.8 + k, 1.4 + k * 0.6, 1.8 + k) * s, SMOKE, 0.0, 300 + k, 0.25)
	if cells == 0:
		PropMeshes._box(lava, Vector3(0, -5, 0), Vector3(0.01, 0.01, 0.01), Color.WHITE)
	## Life anchors: spots on the lava surface where embers rise, every 15 m.
	var anchors: Array[Dictionary] = []
	for az: float in [-45.0, -30.0, -15.0, 0.0, 15.0, 30.0, 45.0]:
		anchors.append({"at": Vector3(0, 0.07, az * s), "radius": 3.0 * s, "dir": Vector3.BACK})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"life_anchors": anchors,
		"extras": [{"name": "Lava", "mesh": lava.commit(), "material": lava_material()}]}


## A stone bridge: the raised straight's deck (built by the track) gets
## stone piers and arches on its sides, over a lava channel that runs across
## under it. The track's walls close the bridge in, and the lava is laid
## only off the road band, so the jump over it is safe.
static func lava_bridge(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var lava := PropMeshes._begin()
	var face := BAND - 0.6
	for side: float in [-1.0, 1.0]:
		var basis := Basis(Vector3.UP, PI / 2.0)
		# Three arches along the side of the deck, with piers between.
		for z: float in [-26.0, -9.0, 9.0, 26.0]:
			LandmarkMeshes.box(st, Vector3(side * (face + 0.9), BRIDGE_DECK / 2.0, z) * s, Vector3(1.0, BRIDGE_DECK / 2.0, 1.6) * s, STONE_DARK)
		for z: float in [-17.5, 0.0, 17.5]:
			ShapeKit.arch(st, Vector3(side * (face + 0.7), 0, z) * s, 7.2 * s, 2.6 * s, 1.2 * s, 1.4 * s, STONE, 8, 1.0 * s, basis)
		# A parapet of big blocks on top of the walls.
		for k in 10:
			var z := lerpf(-30.0, 30.0, (k + 0.5) / 10.0)
			LandmarkMeshes.box(st, Vector3(side * (face + 1.0), BRIDGE_DECK + 1.6, z) * s, Vector3(0.6, 0.35, 2.7) * s, STONE if k % 2 else STONE_DARK)
	var cells := lava_strip(lava, Vector3.ZERO, 70.0 * s, 6.0 * s, 3.0 * s, clear, Vector3.RIGHT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2301
	for i in 18:
		var x := lerpf(-68.0, 68.0, i / 17.0)
		for side: float in [-1.0, 1.0]:
			var p := Vector2(x + rng.randf_range(-1.5, 1.5), side * 7.6) * s
			if clear.call(p, 1.8 * s):
				PropMeshes._blob(st, Vector3(p.x, 0.6 * s, p.y), Vector3(1.8, 1.0, 1.4) * s, ROCK_DARK, 0.0, 2400 + i * 2 + int(side), 0.28)
	if cells == 0:
		PropMeshes._box(lava, Vector3(0, -5, 0), Vector3(0.01, 0.01, 0.01), Color.WHITE)
	var feet := WaterKit.river_footprints(-70.0 * s, 70.0 * s, 6.0 * s, 2.0 * s)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"clearance": INF,
		"extras": [{"name": "Lava", "mesh": lava.commit(), "material": lava_material()}]}


## Lava cells along `along` (Vector3.BACK: local Z, RIGHT: local X) through
## `centre`, `half_length` each way and `half_width` across, in `cell`
## squares kept only where `clear` says they are off the road band. UV.x is
## 1 mid-channel and 0 at the banks, for lava.gdshader. Returns cells kept.
static func lava_strip(st: SurfaceTool, centre: Vector3, half_length: float, half_width: float, cell: float,
		clear: Callable, along: Vector3) -> int:
	var across := Vector3.UP.cross(along).normalized()
	var n_along := maxi(int(half_length * 2.0 / cell), 1)
	var n_across := maxi(int(half_width * 2.0 / cell), 1)
	var kept := 0
	for i in n_along:
		for j in n_across:
			var a0 := -half_length + i * cell
			var c0 := -half_width + j * cell * half_width * 2.0 / (n_across * cell)
			var c1 := c0 + half_width * 2.0 / n_across
			var mid := centre + along * (a0 + cell / 2.0) + across * (c0 + c1) / 2.0
			if not clear.call(Vector2(mid.x, mid.z), cell * 0.75):
				continue
			var y := 0.07
			var p0 := centre + along * a0 + across * c0 + Vector3.UP * y
			var p1 := centre + along * (a0 + cell) + across * c0 + Vector3.UP * y
			var p2 := centre + along * (a0 + cell) + across * c1 + Vector3.UP * y
			var p3 := centre + along * a0 + across * c1 + Vector3.UP * y
			var u0 := 1.0 - absf(c0) / half_width
			var u1 := 1.0 - absf(c1) / half_width
			PropMeshes._tri_uv(st, [p0, p1, p2], [u0, u0, u1], Color.WHITE, Vector3.UP)
			PropMeshes._tri_uv(st, [p0, p2, p3], [u0, u1, u1], Color.WHITE, Vector3.UP)
			kept += 1
	return kept


static func lava_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/tracks/landmarks/shared/lava.gdshader")
	return mat
