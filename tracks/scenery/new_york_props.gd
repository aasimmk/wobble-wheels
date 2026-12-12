class_name NewYorkProps
## The New York street kit (content plan A5, Part C): brownstone fronts with
## stoops and fire escapes, glass office towers and stepped towers for the
## frontage, tall blocks behind, and street furniture (yellow cabs, fire
## hydrants, wooden roof water tanks on the brownstones). Built like
## CityProps: flat faces, sRGB vertex colours, UV.x = 1 on the parts
## prop.gdshader tints per instance. Fronts face -Z, 12 m wide (narrow 6 m),
## 10 m deep. Invented shapes, no real building.

const BROWNSTONE := Color("8a5a44")
const BROWN_SHADE := Color("74493a")
const TRIM := Color("e9dfc9")
const WINDOW := Color("2f3b4a")
const WINDOW_LIT := Color("f2d48f")
const IRON := Color("23272d")
const GLASS := Color("6f9cc0")
const GLASS_DARK := Color("4b7397")
const STONE := Color("d9d2c3")
const STONE_SHADE := Color("bdb4a2")
const WOOD := Color("9b6b44")
const CAB := Color("f4c430")
const CHECKER := Color("2b2d42")
const HYDRANT := Color("c9a227")
const TYRE := Color("2b2d42")

const FACADE_DEPTH := 10.0


static func get_mesh(id: String) -> Mesh:
	match id:
		"brownstone": return brownstone(12.0, 4, 3)
		"brownstone_narrow": return brownstone(6.0, 4, 2)
		"glass_tower": return glass_tower()
		"step_tower": return step_tower()
		"tall_block": return tall_block()
		"yellow_cab": return yellow_cab()
		"hydrant": return hydrant()
	return null


## A brownstone row house: stone walls, a stoop of steps up to the door,
## tall windows (some lit at dusk), a deep cornice, a black zig-zag fire
## escape and a wooden water tank on the roof.
static func brownstone(width: float, floors: int, bays: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := FACADE_DEPTH / 2.0
	var storey := 3.3
	var top := storey * floors + 0.6
	LondonProps._walls(st, hw, hd, top, Color.WHITE, 1.0)
	PropMeshes._box(st, Vector3(0, top + 0.35, -hd - 0.3), Vector3(hw + 0.1, 0.35, 0.35), TRIM)
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		for f in floors:
			var y := 0.6 + storey * f + 1.7
			var lit := (b * 3 + f * 5) % 7 == 2
			PropMeshes._box(st, Vector3(x, y, -hd - 0.03), Vector3(minf(bay * 0.25, 0.8) + 0.1, 1.05, 0.03), TRIM)
			PropMeshes._box(st, Vector3(x, y, -hd - 0.06), Vector3(minf(bay * 0.25, 0.8), 0.95, 0.03), WINDOW_LIT if lit else WINDOW)
	# Stoop: steps up to a door at one side.
	var door_x := -hw + bay * 0.5
	for k in 5:
		PropMeshes._box(st, Vector3(door_x, 0.12 + k * 0.24, -hd - 2.0 + k * 0.38), Vector3(0.9, 0.12, 0.2 + (4 - k) * 0.19), STONE_SHADE)
	PropMeshes._box(st, Vector3(door_x, 2.6, -hd - 0.05), Vector3(0.6, 1.1, 0.05), BROWN_SHADE.darkened(0.3))
	# Fire escape: landings on each floor and slanted ladders between.
	var fx := hw - bay * 0.9
	for f in range(1, floors):
		var y := 0.6 + storey * f
		PropMeshes._box(st, Vector3(fx, y, -hd - 0.6), Vector3(bay * 0.7, 0.04, 0.6), IRON)
		PropMeshes._box(st, Vector3(fx, y + 0.5, -hd - 1.2), Vector3(bay * 0.7, 0.03, 0.03), IRON)
		for k in 5:
			PropMeshes._box(st, Vector3(fx - bay * 0.7 + k * bay * 0.35, y + 0.25, -hd - 1.2), Vector3(0.02, 0.25, 0.02), IRON)
		if f < floors - 1:
			var s := 1.0 if f % 2 == 0 else -1.0
			PropMeshes._frustum_between(st, Vector3(fx - s * bay * 0.5, y, -hd - 0.9), Vector3(fx + s * bay * 0.5, y + storey, -hd - 0.9), 0.05, 4, IRON)
	# Water tank on legs.
	var tank := Vector3(hw * 0.35, top + 0.7, 1.5)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		PropMeshes._frustum_between(st, tank + Vector3(cos(a), -0.7, sin(a)) * 1.0, tank + Vector3(cos(a), 1.2, sin(a)) * 0.9, 0.06, 4, IRON)
	PropMeshes._frustum(st, tank + Vector3(0, 1.0, 0), 1.1, 1.1, 2.0, 10, WOOD, 0.0)
	PropMeshes._frustum(st, tank + Vector3(0, 3.0, 0), 1.2, 0.0, 0.9, 10, WOOD.darkened(0.25), 0.0)
	for y: float in [1.4, 2.4]:
		PropMeshes._frustum(st, tank + Vector3(0, y, 0), 1.12, 1.12, 0.06, 10, IRON, 0.0)
	return CityProps._tint_white(st.commit())


## A glass office tower about 34 m tall, 12 m wide: blue glass in panes
## with light mullions, a stone base with a lobby and a lit band of
## windows here and there.
static func glass_tower() -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := 6.0
	var hd := FACADE_DEPTH / 2.0
	var top := 34.0
	PropMeshes._box(st, Vector3(0, 2.5, 0), Vector3(hw, 2.5, hd), STONE)
	PropMeshes._box(st, Vector3(0, 2.0, -hd - 0.03), Vector3(hw * 0.7, 1.8, 0.03), GLASS_DARK)
	PropMeshes._box(st, Vector3(0, (top + 5.0) / 2.0, 0), Vector3(hw - 0.2, (top - 5.0) / 2.0, hd - 0.2), Color.WHITE)
	# Mullions and floor bands on the front and sides.
	for k in 7:
		var x := lerpf(-hw + 0.2, hw - 0.2, k / 6.0)
		PropMeshes._box(st, Vector3(x, (top + 5.0) / 2.0, -hd + 0.15), Vector3(0.08, (top - 5.0) / 2.0, 0.08), STONE)
	for f in 9:
		var y := 5.0 + f * 3.2
		var lit := f % 3 == 1
		PropMeshes._box(st, Vector3(0, y, -hd + 0.14), Vector3(hw - 0.2, 0.1, 0.06), WINDOW_LIT if lit else STONE_SHADE)
		for side: float in [-1.0, 1.0]:
			PropMeshes._box(st, Vector3(side * (hw - 0.14), y, 0), Vector3(0.06, 0.1, hd - 0.2), STONE_SHADE)
	PropMeshes._box(st, Vector3(0, top + 0.6, 0), Vector3(hw - 0.6, 0.6, hd - 0.6), STONE_SHADE)
	PropMeshes._box(st, Vector3(1.5, top + 1.8, 1.0), Vector3(1.2, 0.6, 1.2), STONE_SHADE.darkened(0.15))
	return CityProps._tint_white(st.commit())


## A stepped stone tower about 40 m tall that narrows in three setbacks,
## topped with a flat roof and a plain lantern box (no mast, spire or
## crown of any real tower). Tinted walls, rows of dark windows.
static func step_tower() -> ArrayMesh:
	var st := PropMeshes._begin()
	var tiers := [[0.0, 16.0, 6.0, 5.0], [16.0, 28.0, 4.6, 3.8], [28.0, 37.0, 3.2, 2.6]]
	for tier: Array in tiers:
		var y0: float = tier[0]
		var y1: float = tier[1]
		var hw: float = tier[2]
		var hd: float = tier[3]
		var centre := Vector3(0, (y0 + y1) / 2.0, 0)
		PropMeshes._box(st, centre, Vector3(hw, (y1 - y0) / 2.0, hd), Color.WHITE)
		PropMeshes._box(st, Vector3(0, y1, 0), Vector3(hw + 0.2, 0.25, hd + 0.2), STONE_SHADE)
		var rows := int((y1 - y0 - 2.0) / 3.0)
		for r in rows:
			var y := y0 + 2.5 + r * 3.0
			for c in int(hw * 2.0 / 1.6):
				var x := -hw + 0.8 + c * 1.6
				var lit := (r * 7 + c * 3) % 9 == 4
				PropMeshes._box(st, Vector3(x, y, -hd - 0.03), Vector3(0.45, 0.9, 0.03), WINDOW_LIT if lit else WINDOW)
	PropMeshes._box(st, Vector3(0, 38.5, 0), Vector3(2.0, 1.25, 1.6), STONE)
	PropMeshes._box(st, Vector3(0, 39.9, 0), Vector3(2.3, 0.15, 1.9), STONE_SHADE)
	return CityProps._tint_white(st.commit())


## A plain tall block for the streets behind the frontage, 30 to 60 m with
## the scatter's scale: tinted walls, window grid, a roof box.
static func tall_block() -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := 7.0
	var hd := 7.0
	var h := 36.0
	for face in 4:
		var n := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][face] as Vector3
		var along := Vector3(-n.z, 0, n.x)
		var c := n * hd
		PropMeshes._quad(st, c - along * hw, c + along * hw, c + along * hw + Vector3.UP * h, c - along * hw + Vector3.UP * h, Color.WHITE, n, 1.0)
		for row in 10:
			var y := 3.0 + row * 3.3
			var p := c + n * 0.03 + Vector3.UP * y
			var lit := (row * 3 + face) % 5 == 1
			PropMeshes._quad(st, p - along * (hw - 0.8) - Vector3.UP * 0.7, p + along * (hw - 0.8) - Vector3.UP * 0.7,
				p + along * (hw - 0.8) + Vector3.UP * 0.7, p - along * (hw - 0.8) + Vector3.UP * 0.7, WINDOW_LIT if lit else WINDOW, n)
	PropMeshes._box(st, Vector3(0, h + 1.0, 0), Vector3(3.0, 1.0, 3.0), STONE_SHADE)
	return st.commit()


## An invented yellow cab: a rounded little car with a roof sign and a
## checker stripe, parked nose toward -Z.
static func yellow_cab() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.6, 0), Vector3(0.88, 0.35, 2.1), CAB)
	PropMeshes._quad(st, Vector3(-0.82, 0.95, -0.95), Vector3(0.82, 0.95, -0.95), Vector3(0.72, 1.45, -0.35), Vector3(-0.72, 1.45, -0.35), WINDOW, Vector3(0, 1, -1))
	PropMeshes._quad(st, Vector3(-0.72, 1.45, -0.35), Vector3(0.72, 1.45, -0.35), Vector3(0.72, 1.45, 0.95), Vector3(-0.72, 1.45, 0.95), CAB, Vector3.UP)
	PropMeshes._quad(st, Vector3(-0.82, 0.95, 1.6), Vector3(0.82, 0.95, 1.6), Vector3(0.72, 1.45, 0.95), Vector3(-0.72, 1.45, 0.95), WINDOW, Vector3(0, 1, 1))
	for side: float in [-1.0, 1.0]:
		PropMeshes._quad(st, Vector3(side * 0.82, 0.95, -0.95), Vector3(side * 0.82, 0.95, 1.6), Vector3(side * 0.72, 1.45, 0.95), Vector3(side * 0.72, 1.45, -0.35), WINDOW, Vector3(side, 0.4, 0))
		for k in 8:
			PropMeshes._box(st, Vector3(side * 0.885, 0.62, -1.4 + k * 0.4), Vector3(0.01, 0.06, 0.1), CHECKER if k % 2 == 0 else Color("f7f2e6"))
		for z: float in [-1.35, 1.35]:
			PropMeshes._drum(st, Vector3(side * 0.8, 0.32, z), 0.32, 0.25, 8, TYRE)
	PropMeshes._box(st, Vector3(0, 1.6, 0.3), Vector3(0.35, 0.13, 0.12), Color("f7f2e6"))
	PropMeshes._box(st, Vector3(0, 0.62, -2.12), Vector3(0.62, 0.12, 0.04), STONE)
	return st.commit()


## A squat fire hydrant about 0.8 m tall.
static func hydrant() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.2, 0.2, 0.08, 8, HYDRANT.darkened(0.2), 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.08, 0), 0.14, 0.14, 0.55, 8, HYDRANT, 0.0)
	PropMeshes._blob(st, Vector3(0, 0.63, 0), Vector3(0.16, 0.12, 0.16), HYDRANT, 0.0, 4, 0.0, true)
	for side: float in [-1.0, 1.0]:
		PropMeshes._frustum_between(st, Vector3(side * 0.1, 0.42, 0), Vector3(side * 0.24, 0.42, 0), 0.06, 6, HYDRANT.darkened(0.1))
	PropMeshes._frustum_between(st, Vector3(0, 0.38, -0.1), Vector3(0, 0.38, -0.22), 0.08, 6, HYDRANT.darkened(0.1))
	return st.commit()
