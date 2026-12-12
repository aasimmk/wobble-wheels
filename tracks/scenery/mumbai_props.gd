class_name MumbaiProps
## The Mumbai street kit at night (content plan A5, Part C): pastel
## sea-front apartment blocks with rounded corners and rows of warm lit
## windows, older blocks with long balconies, red double-decker buses,
## and tall sea-front lamps whose round heads glow (PropMeshes.glow, a
## steady light, never flashing). Fronts face -Z, 12 m wide (narrow 6 m),
## 10 m deep. Invented shapes.

const PASTEL := Color("e8d8c0")
const PASTEL_DARK := Color("c8b8a0")
const LIT := Color("ffcf7a")
const DARK_WINDOW := Color("3a3a4a")
const BALCONY := Color("8a7a6a")
const BUS := Color("d0453a")
const BUS_WINDOW := Color("ffe2a8")
const TYRE := Color("2b2d42")
const POLE := Color("5a5a60")
const LAMP := Color("fff0c0")


static func get_mesh(id: String) -> Mesh:
	match id:
		"deco_block": return deco_block(12.0, 5, 4)
		"balcony_block": return balcony_block(12.0, 4)
		"deco_narrow": return deco_block(6.0, 4, 2)
		"red_double_decker": return double_decker()
		"sea_lamp": return sea_lamp()
	return null


## A sea-front apartment block: tinted plaster, a rounded corner, a band
## over each floor and windows, about half of them lit.
static func deco_block(width: float, floors: int, bays: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var storey := 3.2
	var top := storey * floors
	PropMeshes._box(st, Vector3(-0.5, top / 2.0, 0), Vector3(hw - 0.5, top / 2.0, hd), PASTEL)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 1.1, 0.1, -hd - 0.02), Vector3(hw - 1.1, top - 0.1, -hd - 0.02),
		Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), PASTEL, Vector3.FORWARD, 1.0)
	PropMeshes._frustum(st, Vector3(hw - 1.5, 0, -hd + 1.5), 1.5, 1.5, top, 8, PASTEL_DARK, 1.0)
	PropMeshes._box(st, Vector3(0, top + 0.3, -hd + 0.2), Vector3(hw, 0.3, 0.2), PASTEL_DARK)
	var bay := (width - 2.0) / bays
	for f in floors:
		PropMeshes._box(st, Vector3(-0.5, storey * (f + 1) - 0.1, -hd - 0.1), Vector3(hw - 0.5, 0.1, 0.1), PASTEL_DARK)
		for b in bays:
			var x := -hw + bay * (b + 0.5)
			var lit := (b * 3 + f * 5 + int(width)) % 5 < 3
			PropMeshes.glow = 1.0 if lit else 0.0
			PropMeshes._box(st, Vector3(x, storey * f + 1.6, -hd - 0.04), Vector3(0.6, 0.75, 0.03), LIT if lit else DARK_WINDOW)
			PropMeshes.glow = 0.0
	return st.commit()


## An older block with long balconies on every floor and lit doorways.
static func balcony_block(width: float, floors: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var storey := 3.2
	var top := storey * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), PASTEL_DARK)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02),
		Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), PASTEL_DARK, Vector3.FORWARD, 1.0)
	for f in range(1, floors):
		PropMeshes._box(st, Vector3(0, storey * f, -hd - 0.6), Vector3(hw - 0.3, 0.1, 0.6), BALCONY)
		PropMeshes._box(st, Vector3(0, storey * f + 0.5, -hd - 1.15), Vector3(hw - 0.3, 0.45, 0.04), BALCONY)
	for f in floors:
		for b in 4:
			var lit := (b + f * 3) % 4 < 2
			PropMeshes.glow = 1.0 if lit else 0.0
			PropMeshes._box(st, Vector3(-hw + 1.5 + b * 3.0, storey * f + 1.4, -hd - 0.04), Vector3(0.5, 1.0, 0.03), LIT if lit else DARK_WINDOW)
			PropMeshes.glow = 0.0
	return st.commit()


## A red double-decker bus about 10 m long, upper deck windows lit, nose -Z.
static func double_decker() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 2.3, 0), Vector3(1.25, 1.95, 5.0), BUS)
	PropMeshes.glow = 1.0
	for side: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(side * 1.27, 3.3, 0.2), Vector3(0.03, 0.45, 4.3), BUS_WINDOW)
		PropMeshes._box(st, Vector3(side * 1.27, 1.9, 0.6), Vector3(0.03, 0.4, 3.8), BUS_WINDOW)
	PropMeshes._box(st, Vector3(0, 3.3, -5.02), Vector3(1.0, 0.45, 0.03), BUS_WINDOW)
	PropMeshes.glow = 0.0
	for z: float in [-3.4, 3.2]:
		for side: float in [-1.0, 1.0]:
			PropMeshes._drum(st, Vector3(side * 1.1, 0.5, z), 0.5, 0.35, 8, TYRE)
	return st.commit()


## A tall sea-front lamp with a curved arm and a glowing round head.
static func sea_lamp() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.14, 0.09, 6.5, 6, POLE, 0.0)
	PropMeshes._frustum_between(st, Vector3(0, 6.4, 0), Vector3(0, 7.0, -0.9), 0.07, 4, POLE)
	PropMeshes.glow = 1.0
	PropMeshes._blob(st, Vector3(0, 6.75, -1.05), Vector3(0.38, 0.38, 0.38), LAMP, 0.0, 7500, 0.0)
	PropMeshes.glow = 0.0
	return st.commit()
