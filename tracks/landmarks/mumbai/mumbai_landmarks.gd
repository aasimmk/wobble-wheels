class_name MumbaiLandmarks
## The Mumbai set pieces (content plan Part C), at night: a great honey-
## coloured gateway arch on the harbour front with four corner turrets,
## floodlit from below, and a railway terminus with a big central dome,
## pointed gables and rows of warm lit windows. Lights are a steady glow;
## nothing flashes. Stylised and invented, a few big shapes, not copies.
## Local space: the road runs along Z, +X is left of the road.

const STONE := Color("d9b57a")
const STONE_SHADE := Color("b8925a")
const STONE_DARK := Color("8a6a42")
const DOME := Color("8a9a7a")
const ROOF := Color("6a5a5a")
const WINDOW := Color("ffcf7a")
const FLOOD := Color("ffe2a8")
const PIER := Color("7a7a80")

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5


## The hero: a gateway arch about 26 m tall facing the road across a paved
## pier: two massive side blocks, a high pointed arch between them, four
## octagonal turrets with small domes, a pierced parapet, and a strip of
## warm floodlight along its foot (a glow extra).
static func gateway_arch(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		LandmarkMeshes.box(st, Vector3(0, 0.4, 0) * s, Vector3(30.0, 0.4, 16.0) * s, PIER)
		for side: float in [-1.0, 1.0]:
			LandmarkMeshes.box(st, Vector3(side * 13.0, 11.0, 0) * s, Vector3(7.0, 11.0, 8.0) * s, STONE)
			# Turrets at the outer corners.
			for z: float in [-7.0, 7.0]:
				var base := Vector3(side * 19.0, 0.0, z) * s
				PropMeshes._frustum(st, base, 2.2 * s, 2.0 * s, 26.0 * s, 8, STONE_SHADE, 0.0)
				PropMeshes._blob(st, base + Vector3(0, 26.0, 0) * s, Vector3(2.4, 3.0, 2.4) * s, STONE, 0.0, 7200 + int(z), 0.0, true)
				PropMeshes._frustum(st, base + Vector3(0, 28.8, 0) * s, 0.3 * s, 0.05 * s, 2.0 * s, 6, STONE_DARK, 0.0)
			if detail:
				# Small arched windows on the side blocks.
				for y: float in [6.0, 14.0]:
					LandmarkMeshes.box(st, Vector3(side * 13.0, y, -8.05) * s, Vector3(2.0, 2.4, 0.1) * s, STONE_DARK)
					PropMeshes._blob(st, Vector3(side * 13.0, y + 2.4, -8.05) * s, Vector3(2.0, 1.4, 0.12) * s, STONE_DARK, 0.0, 7210, 0.0)
		# The big pointed arch: two leaning slabs meeting above the opening.
		for side: float in [-1.0, 1.0]:
			var a := Vector3(side * 6.0, 14.0, 0)
			var b := Vector3(0, 21.0, 0)
			var mid := (a + b) / 2.0
			var dir := (b - a).normalized()
			var basis := Basis(dir, Vector3.BACK.cross(dir).normalized() * (-1.0 if side < 0 else 1.0), Vector3.BACK).orthonormalized()
			LandmarkMeshes.box(st, mid * s, Vector3(a.distance_to(b) / 2.0 + 0.6, 1.2, 7.6) * s, STONE, basis)
		LandmarkMeshes.box(st, Vector3(0, 24.0, 0) * s, Vector3(20.0, 2.0, 8.0) * s, STONE)
		if detail:
			for k in 9:
				LandmarkMeshes.box(st, Vector3(-16.0 + k * 4.0, 26.8, -7.6) * s, Vector3(1.2, 0.8, 0.4) * s, STONE_SHADE)
			PropMeshes._blob(st, Vector3(0, 26.0, 0) * s, Vector3(5.0, 4.0, 5.0) * s, STONE_SHADE, 0.0, 7220, 0.0, true)
	var lights := PropMeshes._begin()
	for side: float in [-1.0, 1.0]:
		LandmarkMeshes.box(lights, Vector3(side * 13.0, 0.9, -8.6) * s, Vector3(6.0, 0.15, 0.15) * s, FLOOD)
		LandmarkMeshes.box(lights, Vector3(side * 13.0, 0.9, 8.6) * s, Vector3(6.0, 0.15, 0.15) * s, FLOOD)
	for k in 7:
		LandmarkMeshes.box(lights, Vector3(-12.0 + k * 4.0, 24.0, -8.1) * s, Vector3(0.5, 0.5, 0.05) * s, WINDOW)
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(),
		"footprints": [Vector3(-12.0 * s, 0, 13.0 * s), Vector3(12.0 * s, 0, 13.0 * s)],
		"extras": [{"name": "Lights", "mesh": lights.commit(), "material": WaterKit.glow_material(1.2)}]}


## A railway terminus beside the road: a long stone front with pointed
## gables, a tall central block under a big ribbed dome with a statue on
## top, a clock face, and rows of warm lit windows (a glow extra).
static func rail_terminus(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var lights := PropMeshes._begin()
	var half_len := 45.0
	var x := 12.0
	LandmarkMeshes.box(st, Vector3(x + 8.0, 9.0, 0) * s, Vector3(8.0, 9.0, half_len) * s, STONE)
	LandmarkMeshes.box(st, Vector3(x + 8.0, 18.6, 0) * s, Vector3(8.2, 0.6, half_len + 0.2) * s, STONE_SHADE)
	for k in 7:
		var z := -half_len + 6.0 + k * 13.0
		# Pointed gables along the roofline.
		PropMeshes._tri(st, Vector3(x, 19.2, z - 4.0) * s, Vector3(x, 19.2, z + 4.0) * s, Vector3(x, 25.0, z) * s, STONE_SHADE, 0.0, Vector3.RIGHT * -1.0)
		PropMeshes._tri(st, Vector3(x + 16.0, 19.2, z - 4.0) * s, Vector3(x + 16.0, 19.2, z + 4.0) * s, Vector3(x + 16.0, 25.0, z) * s, STONE_SHADE, 0.0, Vector3.RIGHT)
		PropMeshes._quad(st, Vector3(x, 19.2, z - 4.0) * s, Vector3(x, 25.0, z) * s, Vector3(x + 16.0, 25.0, z) * s, Vector3(x + 16.0, 19.2, z - 4.0) * s, ROOF, Vector3(0, 1, -1))
		PropMeshes._quad(st, Vector3(x, 19.2, z + 4.0) * s, Vector3(x, 25.0, z) * s, Vector3(x + 16.0, 25.0, z) * s, Vector3(x + 16.0, 19.2, z + 4.0) * s, ROOF, Vector3(0, 1, 1))
		for f in 3:
			if k == 3:
				continue
			LandmarkMeshes.box(lights, Vector3(x - 0.05, 3.5 + f * 5.0, z) * s, Vector3(0.05, 1.4, 1.6) * s, WINDOW)
	# The central block, dome and statue.
	LandmarkMeshes.box(st, Vector3(x + 8.0, 15.0, 0) * s, Vector3(10.0, 15.0, 9.0) * s, STONE)
	PropMeshes._frustum(st, Vector3(x + 8.0, 30.0, 0) * s, 8.0 * s, 8.0 * s, 4.0 * s, 8, STONE_SHADE, 0.0)
	_ribbed_dome(st, Vector3(x + 8.0, 34.0, 0) * s, 8.5 * s, 11.0 * s)
	PropMeshes._frustum(st, Vector3(x + 8.0, 45.0, 0) * s, 0.9 * s, 0.5 * s, 4.0 * s, 6, STONE_DARK, 0.0)
	PropMeshes._blob(st, Vector3(x + 8.0, 49.5, 0) * s, Vector3(0.7, 0.8, 0.7) * s, STONE_DARK, 0.0, 7300, 0.0)
	LandmarkMeshes.box(lights, Vector3(x - 2.1, 22.0, 0) * s, Vector3(0.05, 2.2, 2.2) * s, FLOOD)
	for f in 3:
		LandmarkMeshes.box(lights, Vector3(x - 2.05, 5.0 + f * 6.0, -4.0) * s, Vector3(0.05, 1.6, 1.4) * s, WINDOW)
		LandmarkMeshes.box(lights, Vector3(x - 2.05, 5.0 + f * 6.0, 4.0) * s, Vector3(0.05, 1.6, 1.4) * s, WINDOW)
	var feet: Array[Vector3] = []
	for z in range(-40, 41, 16):
		feet.append(Vector3((x + 8.0) * s, z * s, 10.0 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet,
		"extras": [{"name": "Windows", "mesh": lights.commit(), "material": WaterKit.glow_material(1.1)}]}


## A dome of `rings` bands with darker ribs, sitting on `base`.
static func _ribbed_dome(st: SurfaceTool, base: Vector3, radius: float, height: float) -> void:
	var rings := 5
	for k in rings:
		var t0 := float(k) / rings
		var t1 := float(k + 1) / rings
		var r0 := radius * cos(t0 * PI / 2.0)
		var r1 := radius * cos(t1 * PI / 2.0)
		PropMeshes._frustum(st, base + Vector3.UP * height * sin(t0 * PI / 2.0), r0, maxf(r1, 0.01), height * (sin(t1 * PI / 2.0) - sin(t0 * PI / 2.0)), 8,
			DOME if k % 2 == 0 else DOME.darkened(0.12), 0.0)
