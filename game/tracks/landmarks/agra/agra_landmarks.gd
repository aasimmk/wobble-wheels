class_name AgraLandmarks
## The Agra set pieces (content plan Part C), at sunrise: a white domed
## garden tomb on a broad terrace with four slim towers at its corners, a
## long reflecting pool between rows of dark cypresses that the start
## straight runs beside, and a riverside with stone steps and rowing boats.
## Stylised and invented, a few big shapes, not copies. Local space: the
## road runs along Z, +X is left of the road.

const MARBLE := Color("f6f1e8")
const MARBLE_SHADE := Color("e4dccd")
const NICHE := Color("b8ad9c")
const INLAY := Color("c9b48e")
const SANDSTONE := Color("c4704f")
const SANDSTONE_DARK := Color("a65a3e")
const CYPRESS := Color("2f5f3a")
const LAWN := Color("6fa85a")
const PATH := Color("e6d6b8")
const BOAT := Color("8a5a3a")
const STEP := Color("d8c4a0")

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5


## The hero: a white tomb on a square terrace. A tall block with a deep
## arched niche in each face, a big onion dome on a drum, four little
## domed kiosks on the roof corners and four slim towers at the terrace
## corners, each with balconies and a small cap.
static func white_dome(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		LandmarkMeshes.box(st, Vector3(0, 1.5, 0) * s, Vector3(36.0, 1.5, 36.0) * s, SANDSTONE)
		LandmarkMeshes.box(st, Vector3(0, 4.0, 0) * s, Vector3(30.0, 1.0, 30.0) * s, MARBLE_SHADE)
		# The main block, bevelled corners suggested by a second turned box.
		LandmarkMeshes.box(st, Vector3(0, 15.0, 0) * s, Vector3(16.0, 10.0, 16.0) * s, MARBLE)
		if detail:
			LandmarkMeshes.box(st, Vector3(0, 15.0, 0) * s, Vector3(19.0, 9.6, 12.0) * s, MARBLE_SHADE, Basis(Vector3.UP, PI / 4.0))
			# A tall arched niche in the middle of each face, smaller ones either side.
			for f in 4:
				var b := Basis(Vector3.UP, f * PI / 2.0)
				LandmarkMeshes.box(st, b * Vector3(0, 13.0, -16.05) * s, Vector3(4.0, 7.0, 0.1) * s, NICHE, b)
				PropMeshes._blob(st, b * Vector3(0, 20.0, -16.05) * s, (b * Vector3(4.0, 3.0, 0.12)).abs() * s, NICHE, 0.0, 7100 + f, 0.0)
				LandmarkMeshes.box(st, b * Vector3(0, 13.0, -16.12) * s, Vector3(5.0, 9.0, 0.06) * s, INLAY, b)
				LandmarkMeshes.box(st, b * Vector3(0, 13.0, -16.15) * s, Vector3(4.0, 7.0, 0.08) * s, NICHE, b)
				for x: float in [-10.0, 10.0]:
					LandmarkMeshes.box(st, b * Vector3(x, 10.0, -16.05) * s, Vector3(2.0, 3.0, 0.1) * s, NICHE, b)
					LandmarkMeshes.box(st, b * Vector3(x, 19.0, -16.05) * s, Vector3(2.0, 3.0, 0.1) * s, NICHE, b)
		# Drum and onion dome with a pointed finial.
		PropMeshes._frustum(st, Vector3(0, 25.0, 0) * s, 10.0 * s, 10.0 * s, 6.0 * s, 12, MARBLE_SHADE, 0.0)
		_onion(st, Vector3(0, 31.0, 0) * s, 12.0 * s, 16.0 * s, MARBLE, 12 if detail else 8)
		PropMeshes._frustum(st, Vector3(0, 46.5, 0) * s, 0.5 * s, 0.05 * s, 6.0 * s, 6, INLAY, 0.0)
		# Kiosks on the roof corners.
		for x: float in [-12.0, 12.0]:
			for z: float in [-12.0, 12.0]:
				for k in (4 if detail else 0):
					var a := TAU * k / 4.0 + PI / 4.0
					LandmarkMeshes.strut(st, Vector3(x + cos(a) * 2.6, 25.0, z + sin(a) * 2.6) * s, Vector3(x + cos(a) * 2.6, 29.0, z + sin(a) * 2.6) * s, 0.3 * s, MARBLE)
				PropMeshes._frustum(st, Vector3(x, 29.0, z) * s, 3.4 * s, 3.4 * s, 0.6 * s, 8, MARBLE_SHADE, 0.0)
				_onion(st, Vector3(x, 29.6, z) * s, 3.0 * s, 4.0 * s, MARBLE, 8 if detail else 6)
		# Four slim towers at the terrace corners.
		for x: float in [-27.0, 27.0]:
			for z: float in [-27.0, 27.0]:
				var base := Vector3(x, 5.0, z) * s
				PropMeshes._frustum(st, base, 2.4 * s, 1.8 * s, 34.0 * s, 8, MARBLE, 0.0)
				if detail:
					for k in 3:
						PropMeshes._frustum(st, base + Vector3(0, 9.0 + k * 10.0, 0) * s, 2.9 * s, 2.9 * s, 0.8 * s, 8, MARBLE_SHADE, 0.0)
				PropMeshes._frustum(st, base + Vector3(0, 34.0, 0) * s, 2.6 * s, 2.6 * s, 0.6 * s, 8, MARBLE_SHADE, 0.0)
				_onion(st, base + Vector3(0, 34.6, 0) * s, 2.2 * s, 3.0 * s, MARBLE, 8 if detail else 6)
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": [Vector3(0, 0, 40.0 * s)]}


## An onion dome standing on `base`: rings bulging out past `radius` then
## drawing in to a point, `height` tall.
static func _onion(st: SurfaceTool, base: Vector3, radius: float, height: float, color: Color, sides: int) -> void:
	var profile: Array[Vector2] = [Vector2(0.85, 0.0), Vector2(1.08, 0.18), Vector2(1.1, 0.35), Vector2(0.95, 0.55),
		Vector2(0.62, 0.74), Vector2(0.28, 0.9), Vector2(0.0, 1.0)]
	for k in profile.size() - 1:
		var a := profile[k]
		var b := profile[k + 1]
		PropMeshes._frustum(st, base + Vector3.UP * a.y * height, a.x * radius, b.x * radius, (b.y - a.y) * height, sides,
			color.darkened(0.03 * (k % 2)), 0.0)


## The reflecting pool: a long narrow pool beside the road (local Z), with a
## pale path either side, lawns, a row of dark cypresses down each edge and
## little fountains along the middle. Laid only off the road band.
static func reflecting_pool(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var half_len := 60.0
	var pool_w := 5.0
	var feet: Array[Vector3] = []
	ShapeKit.ground_patch(st, Vector3.ZERO, Vector2(18.0, half_len) * s, 3.0 * s, 0.03, [LAWN, PATH], clear,
		func(i: int, _j: int) -> int: return 1 if i == 3 or i == 8 else 0)
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var x := side * pool_w * s
		WaterKit._tri(water, [Vector3(0, 0.08, -half_len * s), Vector3(x, 0.08, -half_len * s), Vector3(x, 0.08, half_len * s)], [1.0, 0.0, 0.0], Vector3.UP)
		WaterKit._tri(water, [Vector3(0, 0.08, -half_len * s), Vector3(x, 0.08, half_len * s), Vector3(0, 0.08, half_len * s)], [1.0, 0.0, 1.0], Vector3.UP)
		LandmarkMeshes.box(st, Vector3(side * (pool_w + 0.4), 0.2, 0) * s, Vector3(0.4, 0.2, half_len) * s, MARBLE)
	var k := 0
	var z := -half_len + 4.0
	while z < half_len:
		for side: float in [-1.0, 1.0]:
			var p := Vector2(side * (pool_w + 6.0), z) * s
			if clear.call(p, 1.6 * s):
				PropMeshes._frustum(st, Vector3(p.x, 0, p.y), 1.4 * s, 0.0, 9.0 * s, 6, CYPRESS.darkened(0.05 * (k % 2)), 0.0)
				k += 1
		if int(z) % 24 == 0:
			PropMeshes._frustum(st, Vector3(0, 0, z) * s, 0.5 * s, 0.2 * s, 1.2 * s, 6, MARBLE, 0.0)
		z += 8.0
	feet.append_array([Vector3(0, -half_len * 0.5 * s, 12.0 * s), Vector3(0, 0, 12.0 * s), Vector3(0, half_len * 0.5 * s, 12.0 * s)])
	## Life anchors: 0-3 are the pool between its little fountains (z -48,
	## -24, 0, 24, 48); 4 is the lawn beside the pool on the side away from the
	## road, between the rim and the cypresses, where a peacock stands; 5-10
	## are more of that lawn on both sides (+X first) at z -24, 0 and 24.
	var anchors: Array[Dictionary] = []
	for az: float in [-36.0, -12.0, 12.0, 36.0]:
		anchors.append({"at": Vector3(0, 0.08, az * s), "radius": 3.5 * s, "dir": Vector3.FORWARD})
	anchors.append({"at": Vector3(-7.9, 0.03, -44.0) * s, "radius": 1.5 * s})
	for x: float in [7.9, -7.9]:
		for az: float in [-24.0, 0.0, 24.0]:
			anchors.append({"at": Vector3(x, 0.03, az) * s, "radius": 1.5 * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "life_anchors": anchors,
		"extras": [{"name": "Pool", "mesh": water.commit(), "material": WaterKit.water_material(Color("b8dcec"), Color("7ab4d4"))}]}


## A broad river along local X with stepped stone banks down to the water
## and a few small rowing boats. It never crosses the road.
static func riverside(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var half_len := 130.0
	var half_w := 22.0
	for side: float in [-1.0, 1.0]:
		for k in 4:
			# Low steps (1.2 m at the top), so the water shows over them from the road.
			LandmarkMeshes.box(st, Vector3(0, 0.15 + k * 0.15, side * (half_w + 1.0 + k * 1.6)) * s, Vector3(half_len, 0.15 + k * 0.15, 0.8) * s, STEP.darkened(0.04 * k))
		for x in range(-110, 111, 44):
			PropMeshes._frustum(st, Vector3(x, 0, side * (half_w + 9.0)) * s, 2.2 * s, 2.2 * s, 4.0 * s, 8, SANDSTONE, 0.0)
			ShapeKit.cone(st, Vector3(x, 4.0, side * (half_w + 9.0)) * s, 2.8 * s, 0.2 * s, 3.0 * s, 8, 2, MARBLE, MARBLE)
	for b: Vector3 in [Vector3(-50, 0, -8), Vector3(20, 0, 6), Vector3(75, 0, -4)]:
		LandmarkMeshes.box(st, (b + Vector3(0, 0.4, 0)) * s, Vector3(3.2, 0.35, 1.0) * s, BOAT)
		LandmarkMeshes.box(st, (b + Vector3(0, 0.9, 0)) * s, Vector3(0.8, 0.2, 0.9) * s, SANDSTONE)
	## Life anchors: boats on the mid-stream lane; each length is how far a bow
	## may go before 1 m short of the river's end or the rowing boat at x 75
	## (the one moored nearest the lane).
	var anchors: Array[Dictionary] = []
	for p: Vector2 in [Vector2(-105, 24), Vector2(-80, 49), Vector2(-25, 104), Vector2(0, 70), Vector2(47, 23), Vector2(100, 20)]:
		anchors.append({"at": Vector3(p.x * s, WaterKit.LEVEL, 0), "radius": (half_w - 2.0) * s, "dir": Vector3.RIGHT, "length": p.y * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "life_anchors": anchors,
		"footprints": WaterKit.river_footprints(-half_len * s, half_len * s, (half_w + 8.0) * s, 2.0 * s),
		"extras": [{"name": "River", "mesh": WaterKit.river_water(-half_len * s, half_len * s, half_w * s),
			"material": WaterKit.water_material(Color("a8c8c0"), Color("5a8a8a"))}]}
