class_name LondonProps
## The London street kit (content plan A5, Part C): brick terrace fronts and
## cream stucco terraces for the frontage, plainer brick blocks behind, and
## street furniture (red phone boxes, red pillar post boxes, a parked red
## double-decker bus). Built like CityProps: flat faces, sRGB vertex colours,
## UV.x = 1 on the parts prop.gdshader tints per instance (brick, doors,
## shop fascias). Fronts face -Z, 12 m wide (narrow 6 m) and 10 m deep.
## The reds are deeper than the player red so a player's car never blends in.

const SASH := Color("f4f1e8")
const WINDOW := Color("33414f")
const STUCCO := Color("efe6d2")
const STUCCO_SHADE := Color("ddd2b9")
const SLATE := Color("5d6773")
const SLATE_DARK := Color("4b545e")
const RAIL := Color("23272d")
const CHIMNEY_POT := Color("b86a4a")
const PILLAR_RED := Color("a8232d")
const GLASS := Color("4a6378")
const GOLD := Color("e2b04a")
const TYRE := Color("2b2d42")

const FACADE_DEPTH := 10.0


static func get_mesh(id: String) -> Mesh:
	match id:
		"terrace_brick": return terrace(12.0, 4, 4, false)
		"terrace_stucco": return terrace(12.0, 4, 3, true)
		"terrace_shop": return shop_terrace(12.0, 3, 4)
		"terrace_narrow": return terrace(6.0, 4, 2, false)
		"phone_box": return phone_box()
		"post_box": return post_box()
		"red_bus": return red_bus()
	return null


## A row of terraced houses: brick walls tinted per instance (or cream
## stucco with a pillared porch), white sash windows, a parapet, a grey
## slate roof and chimney stacks with pots. Doors take the tint too.
static func terrace(width: float, floors: int, bays: int, stucco: bool) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := FACADE_DEPTH / 2.0
	var storey := 3.2
	var top := storey * floors
	var wall := STUCCO if stucco else Color.WHITE
	_walls(st, hw, hd, top, wall, 0.0 if stucco else 1.0)
	if stucco:
		# Ground floor scored like stone and a cornice band.
		PropMeshes._box(st, Vector3(0, storey, -hd - 0.08), Vector3(hw, 0.12, 0.1), STUCCO_SHADE)
	PropMeshes._box(st, Vector3(0, top + 0.5, -hd - 0.05), Vector3(hw + 0.05, 0.5, 0.12), STUCCO_SHADE if stucco else SASH.darkened(0.08))
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		# Front door with a fanlight, every other bay.
		if b % 2 == 0:
			PropMeshes._box(st, Vector3(x, 1.2, -hd - 0.04), Vector3(0.55, 1.2, 0.04), Color.WHITE if stucco else WINDOW)
			PropMeshes._box(st, Vector3(x, 2.55, -hd - 0.04), Vector3(0.55, 0.15, 0.04), SASH)
			if stucco:
				for side: float in [-1.0, 1.0]:
					PropMeshes._box(st, Vector3(x + side * 0.85, 1.4, -hd - 0.55), Vector3(0.14, 1.4, 0.14), SASH)
				PropMeshes._box(st, Vector3(x, 2.9, -hd - 0.55), Vector3(1.1, 0.12, 0.65), SASH)
		else:
			_sash(st, Vector3(x, 1.6, -hd), bay)
		for f in range(1, floors):
			_sash(st, Vector3(x, storey * f + 1.6, -hd), bay)
	# Black railings along the front area.
	PropMeshes._box(st, Vector3(0, 0.55, -hd - 1.3), Vector3(hw, 0.03, 0.03), RAIL)
	for k in int(width / 0.6):
		var x := -hw + 0.3 + k * 0.6
		PropMeshes._box(st, Vector3(x, 0.5, -hd - 1.3), Vector3(0.02, 0.5, 0.02), RAIL)
	_slate_roof(st, hw, hd, top + 1.0, 2.6)
	for x: float in [-hw + 0.6, hw - 0.6]:
		PropMeshes._box(st, Vector3(x, top + 3.2, 0), Vector3(0.45, 1.2, 0.9), SASH.darkened(0.25) if stucco else Color("9a5a44"))
		for z: float in [-0.45, 0.0, 0.45]:
			PropMeshes._frustum(st, Vector3(x, top + 4.4, z), 0.13, 0.11, 0.4, 6, CHIMNEY_POT, 0.0)
	return CityProps._tint_white(st.commit())


## A brick terrace over a row of shops: tinted fascia boards, big shop
## windows, sash windows above.
static func shop_terrace(width: float, floors: int, bays: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := FACADE_DEPTH / 2.0
	var shop := 4.0
	var storey := 3.2
	var top := shop + storey * (floors - 1)
	_walls(st, hw, hd, top, Color("b9654d"), 0.0)
	PropMeshes._box(st, Vector3(0, top + 0.5, -hd - 0.05), Vector3(hw + 0.05, 0.5, 0.12), SASH.darkened(0.08))
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		PropMeshes._box(st, Vector3(x, 1.6, -hd - 0.04), Vector3(bay * 0.42, 1.4, 0.04), GLASS)
		PropMeshes._box(st, Vector3(x, 3.4, -hd - 0.12), Vector3(bay * 0.48, 0.38, 0.1), Color.WHITE)
		PropMeshes._box(st, Vector3(x, 3.4, -hd - 0.23), Vector3(bay * 0.3, 0.14, 0.01), SASH)
		for f in range(1, floors):
			_sash(st, Vector3(x, shop + storey * (f - 1) + 1.6, -hd), bay)
	_slate_roof(st, hw, hd, top + 1.0, 2.4)
	PropMeshes._box(st, Vector3(hw * 0.4, top + 4.2, 0), Vector3(0.45, 1.1, 0.8), Color("9a5a44"))
	return CityProps._tint_white(st.commit())


## Four walls of the house block, with windows down the sides.
static func _walls(st: SurfaceTool, hw: float, hd: float, top: float, color: Color, tint: float) -> void:
	for face in 4:
		var n := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][face] as Vector3
		var along := Vector3(-n.z, 0, n.x)
		var half_along := hw if face % 2 == 0 else hd
		var c := n * (hd if face % 2 == 0 else hw)
		PropMeshes._quad(st, c - along * half_along, c + along * half_along, c + along * half_along + Vector3.UP * top,
			c - along * half_along + Vector3.UP * top, color, n, tint)
	PropMeshes._quad(st, Vector3(-hw, top, -hd), Vector3(hw, top, -hd), Vector3(hw, top, hd), Vector3(-hw, top, hd), SLATE_DARK, Vector3.UP)


## A white-framed sash window centred at `at` on the front (z = -hd).
static func _sash(st: SurfaceTool, at: Vector3, bay: float) -> void:
	var w := minf(bay * 0.22, 0.75)
	PropMeshes._box(st, at + Vector3(0, 0, -0.03), Vector3(w + 0.1, 1.0, 0.03), SASH)
	PropMeshes._box(st, at + Vector3(0, 0, -0.06), Vector3(w, 0.9, 0.03), WINDOW)
	PropMeshes._box(st, at + Vector3(0, 0, -0.1), Vector3(w, 0.04, 0.02), SASH)
	PropMeshes._box(st, at + Vector3(0, -1.05, -0.1), Vector3(w + 0.15, 0.06, 0.1), SASH)


## A pitched slate roof behind the parapet, ridge along X.
static func _slate_roof(st: SurfaceTool, hw: float, hd: float, base: float, height: float) -> void:
	for side: float in [-1.0, 1.0]:
		PropMeshes._quad(st, Vector3(-hw, base, side * (hd - 0.3)), Vector3(hw, base, side * (hd - 0.3)),
			Vector3(hw, base + height, 0), Vector3(-hw, base + height, 0), SLATE, Vector3(0, 1, side))
	for side: float in [-1.0, 1.0]:
		PropMeshes._tri(st, Vector3(side * hw, base, -hd + 0.3), Vector3(side * hw, base, hd - 0.3), Vector3(side * hw, base + height, 0),
			SLATE_DARK, 0.0, Vector3(side, 0, 0))


## An invented red telephone box about 2.6 m tall: a crown roof, glazed
## sides and a little lit sign band.
static func phone_box() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.08, 0), Vector3(0.55, 0.08, 0.55), PILLAR_RED.darkened(0.2))
	for face in 4:
		var n := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][face] as Vector3
		var along := Vector3(-n.z, 0, n.x)
		var c := n * 0.48
		PropMeshes._quad(st, c - along * 0.48 + Vector3.UP * 0.16, c + along * 0.48 + Vector3.UP * 0.16,
			c + along * 0.48 + Vector3.UP * 2.2, c - along * 0.48 + Vector3.UP * 2.2, PILLAR_RED, n)
		for row in 4:
			var y := 0.8 + row * 0.33
			PropMeshes._quad(st, c + n * 0.01 - along * 0.32 + Vector3.UP * (y - 0.13), c + n * 0.01 + along * 0.32 + Vector3.UP * (y - 0.13),
				c + n * 0.01 + along * 0.32 + Vector3.UP * (y + 0.13), c + n * 0.01 - along * 0.32 + Vector3.UP * (y + 0.13), GLASS, n)
		PropMeshes._quad(st, c + n * 0.02 - along * 0.34 + Vector3.UP * 2.0, c + n * 0.02 + along * 0.34 + Vector3.UP * 2.0,
			c + n * 0.02 + along * 0.34 + Vector3.UP * 2.14, c + n * 0.02 - along * 0.34 + Vector3.UP * 2.14, SASH, n)
	PropMeshes._box(st, Vector3(0, 2.28, 0), Vector3(0.56, 0.08, 0.56), PILLAR_RED)
	PropMeshes._blob(st, Vector3(0, 2.36, 0), Vector3(0.5, 0.28, 0.5), PILLAR_RED, 0.0, 5, 0.0, true)
	PropMeshes._box(st, Vector3(0, 2.7, 0), Vector3(0.06, 0.06, 0.06), GOLD)
	return st.commit()


## A round red pillar post box about 1.5 m tall with a black base.
static func post_box() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.3, 0.3, 0.15, 10, RAIL, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.15, 0), 0.27, 0.27, 1.15, 10, PILLAR_RED, 0.0)
	PropMeshes._blob(st, Vector3(0, 1.3, 0), Vector3(0.3, 0.22, 0.3), PILLAR_RED, 0.0, 9, 0.0, true)
	PropMeshes._box(st, Vector3(0, 1.08, -0.27), Vector3(0.14, 0.025, 0.02), RAIL)
	return st.commit()


## An invented double-decker bus, about 10 m long and 4.3 m tall, parked
## with its nose toward -Z: deep red with cream bands and two rows of
## windows. A rounded toy shape, not a copy of any real bus.
static func red_bus() -> ArrayMesh:
	var st := PropMeshes._begin()
	var hl := 5.0
	var hw := 1.25
	PropMeshes._box(st, Vector3(0, 2.3, 0), Vector3(hw, 1.95, hl), PILLAR_RED)
	PropMeshes._blob(st, Vector3(0, 4.15, 0), Vector3(hw, 0.25, hl), PILLAR_RED, 0.0, 3, 0.0, true)
	for y: float in [1.55, 3.45]:
		PropMeshes._box(st, Vector3(0, y, 0), Vector3(hw + 0.02, 0.07, hl + 0.02), STUCCO)
	for side: float in [-1.0, 1.0]:
		for y: float in [2.25, 3.85]:
			for k in 6:
				var z := -hl + 0.9 + k * 1.6
				PropMeshes._box(st, Vector3(side * (hw + 0.01), y, z), Vector3(0.02, 0.4, 0.65), GLASS)
		for z: float in [-hl + 1.4, hl - 1.6]:
			PropMeshes._drum(st, Vector3(side * (hw - 0.1), 0.5, z), 0.5, 0.32, 10, TYRE)
	for y: float in [2.25, 3.85]:
		PropMeshes._box(st, Vector3(0, y, -hl - 0.01), Vector3(hw - 0.15, 0.42, 0.02), GLASS)
	PropMeshes._box(st, Vector3(0, 4.15, -hl - 0.02), Vector3(0.8, 0.15, 0.02), Color("2b2d42"))
	for x: float in [-0.85, 0.85]:
		PropMeshes._box(st, Vector3(x, 0.95, -hl - 0.02), Vector3(0.16, 0.1, 0.02), Color("fff1b8"))
	return st.commit()
