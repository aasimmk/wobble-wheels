class_name CairoProps
## The Cairo street kit at golden hour (content plan A5, Part C): flat-roofed
## mud-brick houses with small arched windows and wooden screens, a domed
## corner house, date palms, resting camels and market stalls under striped
## cloth. Built like CityProps: flat faces, sRGB vertex colours, UV.x = 1 on
## parts tinted per instance. Fronts face -Z, 12 m wide (narrow 6 m), 10 m
## deep. Invented shapes.

const MUD := Color("d2a675")
const MUD_LIGHT := Color("e2bd8c")
const MUD_DARK := Color("b38455")
const WINDOW := Color("4a3a2e")
const SCREEN := Color("8a5a3a")
const DOME := Color("e9dcc2")
const TRUNK := Color("8f6a45")
const FROND := Color("5a9a4a")
const DATES := Color("c9772e")
const CAMEL := Color("c99a62")
const CAMEL_DARK := Color("a97c48")
const CLOTH: Array[Color] = [Color("e8574a"), Color("41b3a3"), Color("f6d55c"), Color("fbf3e4")]


static func get_mesh(id: String) -> Mesh:
	match id:
		"mud_house": return mud_house(12.0, 3, 4)
		"mud_house_tall": return mud_house(12.0, 4, 3)
		"mud_narrow": return mud_house(6.0, 3, 2)
		"domed_house": return domed_house()
		"date_palm": return date_palm()
		"camel": return camel()
		"market_stall": return market_stall()
	return null


## A flat-roofed house with a tinted plaster front, small arched windows,
## a wooden window screen and a low parapet on the roof.
static func mud_house(width: float, floors: int, bays: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var storey := 3.3
	var top := storey * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), MUD)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02), Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), MUD, Vector3.FORWARD, 1.0)
	PropMeshes._box(st, Vector3(0, top + 0.4, -hd + 0.15), Vector3(hw, 0.4, 0.15), MUD_DARK)
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		for f in floors:
			var y := storey * f + 1.7
			PropMeshes._box(st, Vector3(x, y, -hd - 0.04), Vector3(0.45, 0.7, 0.03), WINDOW)
			PropMeshes._blob(st, Vector3(x, y + 0.7, -hd - 0.04), Vector3(0.45, 0.35, 0.03), WINDOW, 0.0, 230 + b, 0.0)
	# A carved wooden screen jutting out on the first floor.
	PropMeshes._box(st, Vector3(-hw + bay * 0.5, storey + 1.8, -hd - 0.5), Vector3(0.9, 1.2, 0.5), SCREEN)
	return st.commit()


## A corner house with a white dome on the roof, 6 m wide.
static func domed_house() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 4.0, 0), Vector3(3.0, 4.0, 5.0), MUD_LIGHT)
	PropMeshes._frustum(st, Vector3(0, 8.0, 0), 2.2, 2.2, 0.8, 10, MUD_LIGHT, 0.0)
	PropMeshes._blob(st, Vector3(0, 8.8, 0), Vector3(2.2, 2.0, 2.2), DOME, 0.0, 241, 0.0, true)
	for f in 2:
		PropMeshes._box(st, Vector3(0, 1.7 + f * 3.4, -5.04), Vector3(0.5, 0.8, 0.03), WINDOW)
	return st.commit()


## A date palm about 9 m tall with hanging bunches of dates.
static func date_palm() -> ArrayMesh:
	var st := PropMeshes._begin()
	var top := Vector3(0.4, 8.5, 0.2)
	PropMeshes._frustum_between(st, Vector3.ZERO, top, 0.3, 6, TRUNK)
	for k in 8:
		var a := TAU * k / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var tip := top + d * 3.6 + Vector3.DOWN * 1.6
		var mid := top + d * 1.9 + Vector3.UP * 0.5
		var side := d.cross(Vector3.UP) * 0.5
		PropMeshes._quad(st, top, mid + side, tip, mid - side, FROND, Vector3.UP, 1.0)
		PropMeshes._quad(st, top, mid - side, tip, mid + side, FROND.darkened(0.25), Vector3.DOWN, 1.0)
	for k in 3:
		var a := TAU * k / 3.0
		PropMeshes._blob(st, top + Vector3(cos(a) * 0.5, -0.7, sin(a) * 0.5), Vector3(0.3, 0.45, 0.3), DATES, 0.0, 250 + k, 0.15)
	return st.commit()


## A camel resting on the sand with its legs folded, head toward -Z.
static func camel() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.75, 0.3), Vector3(0.8, 0.65, 1.4), CAMEL, 0.0, 261, 0.08)
	PropMeshes._blob(st, Vector3(0, 1.45, 0.3), Vector3(0.55, 0.5, 0.6), CAMEL, 0.0, 262, 0.1)
	PropMeshes._frustum_between(st, Vector3(0, 1.0, -0.9), Vector3(0, 2.1, -1.5), 0.22, 6, CAMEL)
	PropMeshes._blob(st, Vector3(0, 2.15, -1.8), Vector3(0.22, 0.22, 0.45), CAMEL_DARK, 0.0, 263, 0.05)
	PropMeshes._box(st, Vector3(0, 1.5, 0.3), Vector3(0.6, 0.05, 0.55), CLOTH[0])
	return st.commit()


## A market stall: a wooden counter heaped with goods under a striped cloth
## roof on four poles. Front faces -Z.
static func market_stall() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.5, 0), Vector3(1.6, 0.5, 0.8), SCREEN)
	for k in 3:
		PropMeshes._blob(st, Vector3(-1.0 + k * 1.0, 1.2, 0), Vector3(0.45, 0.3, 0.45), CLOTH[(k + 1) % 3], 0.0, 270 + k, 0.25)
	for x: float in [-1.7, 1.7]:
		for z: float in [-0.9, 0.9]:
			PropMeshes._frustum(st, Vector3(x, 0, z), 0.05, 0.05, 2.5, 4, TRUNK, 0.0)
	for k in 4:
		var x0 := -1.9 + k * 0.95
		PropMeshes._quad(st, Vector3(x0, 2.5, -1.1), Vector3(x0 + 0.95, 2.5, -1.1), Vector3(x0 + 0.95, 2.8, 1.0), Vector3(x0, 2.8, 1.0), CLOTH[3] if k % 2 else CLOTH[0], Vector3.UP, 1.0)
		PropMeshes._quad(st, Vector3(x0, 2.5, -1.1), Vector3(x0, 2.8, 1.0), Vector3(x0 + 0.95, 2.8, 1.0), Vector3(x0 + 0.95, 2.5, -1.1), CLOTH[3] if k % 2 else CLOTH[0], Vector3.DOWN, 1.0)
	return st.commit()
