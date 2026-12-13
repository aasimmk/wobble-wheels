class_name ArcticLandmarks
## The Arctic set pieces (content plan Part B): an ice cave the road runs
## through and the frozen lake either side of the long straight. Invented
## shapes, built in code; see LandmarkMeshes for what each returns. Local
## space: origin at ground level on the road's centre line, the road runs
## along Z, +X is left of the road.

const ICE := Color("bfe6f5")
const ICE_DEEP := Color("8cc9e6")
const ICE_DARK := Color("6aa9cf")
const SNOW := Color("f4f8fb")
const SNOW_SHADE := Color("dbe6ef")
const CRYSTAL := Color("9be7ff")
const CRYSTAL_PINK := Color("d9b8ff")
const WOOD := Color("9a6440")
const HUT_RED := Color("c84a3c")

## Road band a landmark keeps clear of: half the road (6.5) plus verge (6).
const BAND := 12.5
const CAVE_R := 18.5
## Short enough that the bend the cave sits on stays inside its walls.
const CAVE_HALF := 13.0


## The hero: a tunnel of ice arches over the road, snow on top, glowing
## crystals along its walls (outside the road band) and icicles high up.
static func ice_cave(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var glow := PropMeshes._begin()
	var arches := 8
	for i in arches:
		var z := lerpf(-CAVE_HALF, CAVE_HALF, float(i) / (arches - 1))
		var mouth := i == 0 or i == arches - 1
		var r := CAVE_R + (2.0 if mouth else 0.0)
		var blobs := 9
		for k in blobs:
			var a := PI * k / (blobs - 1)
			var p := Vector3(cos(a) * r, sin(a) * r, z)
			var radii := Vector3(3.6, 3.2, 2.6) * (1.25 if mouth else 1.0)
			var color := ICE if (i + k) % 3 else ICE_DEEP
			PropMeshes._blob(near, p * s, radii * s, color, 0.0, 1000 + i * 13 + k, 0.18)
			if i % 3 == 0 and k % 2 == 0:
				PropMeshes._blob(far, p * s, Vector3(4.5, 4.0, 6.0) * s, color, 0.0, 1000 + i * 13 + k, 0.1)
			# Snow on the upper blobs.
			if k >= 2 and k <= blobs - 3:
				PropMeshes._blob(near, (p + Vector3(0, 2.4, 0)) * s, Vector3(3.0, 1.4, 2.4) * s, SNOW, 0.0, 1100 + i * 13 + k, 0.2, true)
		# Icicles from the roof, short enough to stay well above the road.
		if not mouth:
			for k in 5:
				var x := lerpf(-8.0, 8.0, k / 4.0) + (i % 2) * 1.3
				var roof := sqrt(maxf((r - 3.0) * (r - 3.0) - x * x, 0.0))
				var base := Vector3(x, roof + 0.4, z + (k % 2) * 1.5)
				PropMeshes._frustum(near, base * s, 0.45 * s, 0.0, -1.6 * s, 4, CRYSTAL, 0.0)
	# Glowing crystal clusters on the cave floor outside the road band.
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var z := lerpf(-CAVE_HALF + 3.0, CAVE_HALF - 3.0, i / 3.0)
			var base := Vector3(side * (BAND + 2.0 + (i % 2)), 0, z)
			var tint := CRYSTAL if (i + int(side)) % 2 else CRYSTAL_PINK
			for k in 3:
				var lean := Vector3(side * 0.4 * (k - 1), 1.0, 0.3 * (k - 1)).normalized()
				var h := 2.0 + k * 0.8 + (i % 3) * 0.5
				LandmarkMeshes.strut(glow, base * s, (base + lean * h) * s, 0.35 * s, tint)
	# Snowdrifts banked against both mouths.
	for end: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			PropMeshes._blob(near, Vector3(side * (CAVE_R + 4.0), 1.5, end * (CAVE_HALF + 2.0)) * s, Vector3(7.0, 3.5, 5.0) * s, SNOW_SHADE, 0.0, 1200 + int(end * 3 + side), 0.2, true)
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for i in 8:
			var z := lerpf(-CAVE_HALF, CAVE_HALF, i / 7.0)
			feet.append(Vector3(side * (CAVE_R + 1.5) * s, z * s, 3.5 * s))
	var glow_mat := WaterKit.glow_material(1.15)
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"clearance": sqrt((CAVE_R - 3.6 * 1.18) * (CAVE_R - 3.6 * 1.18) - BAND * BAND) * s,
		"extras": [{"name": "Crystals", "mesh": glow.commit(), "material": glow_mat}]}


## The frozen lake either side of the long straight: pale ice to the
## horizon line, snowbanks along the shore, a fishing hut and an ice hole.
static func frozen_lake(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var ice := SurfaceTool.new()
	ice.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_x := 55.0
	var half_z := 75.0
	var inner := BAND + 1.5
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		# An oval sheet on each side, in strips across, cut off at the band.
		var strips := 10
		for k in strips:
			var z0 := lerpf(-half_z, half_z, float(k) / strips)
			var z1 := lerpf(-half_z, half_z, float(k + 1) / strips)
			var w0 := _oval(z0, half_x, half_z)
			var w1 := _oval(z1, half_x, half_z)
			if w0 <= inner and w1 <= inner:
				continue
			w0 = maxf(w0, inner)
			w1 = maxf(w1, inner)
			var q: Array[Vector3] = [Vector3(side * inner, WaterKit.LEVEL, z0), Vector3(side * w0, WaterKit.LEVEL, z0),
				Vector3(side * w1, WaterKit.LEVEL, z1), Vector3(side * inner, WaterKit.LEVEL, z1)]
			var u: Array = [1.0, 0.0, 0.0, 1.0]
			WaterKit._tri(ice, [q[0] * s, q[1] * s, q[2] * s], [u[0], u[1], u[2]], Vector3.UP)
			WaterKit._tri(ice, [q[0] * s, q[2] * s, q[3] * s], [u[0], u[2], u[3]], Vector3.UP)
			# Snowbank along the outer shore.
			var shore := Vector3(side * (w0 + w1) / 2.0 + side * 1.5, 0.5, (z0 + z1) / 2.0)
			PropMeshes._blob(st, shore * s, Vector3(3.5, 1.2, 8.0) * s, SNOW_SHADE, 0.0, 1300 + k * 2 + int(side), 0.2, true)
			# Small circles across the strip, so the ones near the road can be
			# dropped without leaving the rest of the ice open to the scatter.
			var x := inner + 4.0
			while x < maxf(w0, w1):
				feet.append(Vector3(side * x * s, (z0 + z1) / 2.0 * s, 8.0 * s))
				x += 9.0
	# A red fishing hut on the ice, left side, with a hole and a stool.
	var hut := Vector3(26, 0, 18)
	PropMeshes._box(st, (hut + Vector3(0, 1.4, 0)) * s, Vector3(1.8, 1.4, 1.5) * s, HUT_RED)
	PropMeshes._quad(st, (hut + Vector3(-2.1, 2.8, -1.8)) * s, (hut + Vector3(2.1, 2.8, -1.8)) * s,
		(hut + Vector3(2.1, 3.9, 0)) * s, (hut + Vector3(-2.1, 3.9, 0)) * s, SNOW, Vector3(0, 1, -1))
	PropMeshes._quad(st, (hut + Vector3(-2.1, 2.8, 1.8)) * s, (hut + Vector3(2.1, 2.8, 1.8)) * s,
		(hut + Vector3(2.1, 3.9, 0)) * s, (hut + Vector3(-2.1, 3.9, 0)) * s, SNOW, Vector3(0, 1, 1))
	PropMeshes._box(st, (hut + Vector3(-1.85, 1.0, 0)) * s, Vector3(0.05, 0.9, 0.5) * s, WOOD)
	PropMeshes._frustum(st, (hut + Vector3(-4.0, 0.02, 0)) * s, 0.9 * s, 0.9 * s, 0.04 * s, 10, ICE_DARK, 0.0)
	PropMeshes._frustum(st, (hut + Vector3(-4.0, 0.0, 2.0)) * s, 0.3 * s, 0.25 * s, 0.6 * s, 6, WOOD, 0.0)
	# Cracks drawn as thin dark lines on the ice, away from the road.
	for k in 6:
		var a := Vector3(18.0 + k * 5.0, 0.08, -50.0 + k * 17.0)
		for side: float in [-1.0, 1.0]:
			var p := Vector3(a.x * side, a.y, a.z)
			PropMeshes._quad(st, p * s, (p + Vector3(side * 4.0, 0, 2.5)) * s, (p + Vector3(side * 4.0, 0, 2.7)) * s, (p + Vector3(0, 0, 0.2)) * s, ICE_DARK, Vector3.UP)
	var mat := WaterKit.water_material(Color("e6f5fb"), Color("a6d6ea"))
	## Life anchors: where a seal pokes out. 0 is the fishing hole by the hut;
	## 1 and 2 are the middle of the ice sheet on either side of the road.
	var anchors: Array[Dictionary] = [
		{"at": Vector3(22.0, WaterKit.LEVEL, 18.0) * s, "radius": 0.8 * s},
		{"at": Vector3(32.0, WaterKit.LEVEL, -12.0) * s, "radius": 8.0 * s},
		{"at": Vector3(-32.0, WaterKit.LEVEL, 10.0) * s, "radius": 8.0 * s}]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"life_anchors": anchors,
		"extras": [{"name": "Ice", "mesh": ice.commit(), "material": mat}]}


## Half-width of an oval of half-sizes (hx, hz) at `z`.
static func _oval(z: float, hx: float, hz: float) -> float:
	var t := clampf(z / hz, -1.0, 1.0)
	return hx * sqrt(1.0 - t * t)
