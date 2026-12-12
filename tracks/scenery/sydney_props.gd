class_name SydneyProps
## The Sydney street kit for a sunny morning (content plan A5, Part C):
## two-storey terraces with lace-iron verandas, pale modern harbour blocks,
## big shady fig trees, purple-flowered jacarandas and surfboard racks.
## Built like CityProps: flat faces, sRGB vertex colours, UV.x = 1 on parts
## tinted per instance. Fronts face -Z, 12 m wide (narrow 6 m), 10 m deep.

const TERRACE := Color("e9d8bd")
const TRIM := Color("fbf8ef")
const IRON := Color("2f5d50")
const ROOF := Color("8c4a3a")
const WINDOW := Color("3f5f78")
const BLOCK := Color("f1eee6")
const GLASS := Color("7fb4d0")
const FIG := Color("3f7f45")
const FIG_DARK := Color("2f6537")
const BARK := Color("7a6a58")
const JACARANDA := Color("9a7fe0")
const BOARD_COLORS: Array[Color] = [Color("f6d55c"), Color("41b3a3"), Color("f28c8c"), Color("fbf8ef")]


static func get_mesh(id: String) -> Mesh:
	match id:
		"lace_terrace": return lace_terrace(12.0, 3)
		"lace_terrace_narrow": return lace_terrace(6.0, 2)
		"harbour_block": return harbour_block()
		"fig_tree": return fig_tree()
		"jacaranda": return jacaranda()
		"surf_rack": return surf_rack()
	return null


## A two-storey terrace with a veranda of thin posts and lace railings on
## the upper floor, a tinted front wall and a red iron roof.
static func lace_terrace(width: float, bays: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var top := 7.2
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), TERRACE)
	PropMeshes._quad(st, Vector3(-hw, top, -hd), Vector3(hw, top, -hd), Vector3(hw, top + 1.8, 0), Vector3(-hw, top + 1.8, 0), ROOF, Vector3(0, 1, -1))
	PropMeshes._quad(st, Vector3(-hw, top, hd), Vector3(hw, top, hd), Vector3(hw, top + 1.8, 0), Vector3(-hw, top + 1.8, 0), ROOF, Vector3(0, 1, 1))
	# Tinted front panel so each house in the row gets its own colour.
	PropMeshes._quad(st, Vector3(-hw + 0.2, 0.2, -hd - 0.02), Vector3(hw - 0.2, 0.2, -hd - 0.02), Vector3(hw - 0.2, top - 0.2, -hd - 0.02), Vector3(-hw + 0.2, top - 0.2, -hd - 0.02), TERRACE, Vector3.FORWARD, 1.0)
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		for y: float in [1.6, 5.0]:
			PropMeshes._box(st, Vector3(x, y, -hd - 0.05), Vector3(bay * 0.22, 0.9, 0.03), WINDOW)
	# Veranda: floor slab, roof, posts and a lace railing.
	PropMeshes._box(st, Vector3(0, 3.4, -hd - 1.2), Vector3(hw, 0.12, 1.2), TRIM)
	PropMeshes._box(st, Vector3(0, 6.6, -hd - 1.2), Vector3(hw, 0.08, 1.25), ROOF)
	for k in bays + 1:
		var x := -hw + 0.15 + k * (width - 0.3) / bays
		PropMeshes._box(st, Vector3(x, 3.3, -hd - 2.3), Vector3(0.08, 3.3, 0.08), IRON)
	PropMeshes._box(st, Vector3(0, 4.0, -hd - 2.35), Vector3(hw, 0.45, 0.03), IRON)
	return st.commit()


## A pale modern block of flats, seven floors with long balconies.
static func harbour_block() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 12.0, 0), Vector3(8.0, 12.0, 7.0), BLOCK)
	for f in 7:
		var y := 2.5 + f * 3.2
		PropMeshes._box(st, Vector3(0, y, -7.04), Vector3(7.2, 1.0, 0.03), GLASS)
		PropMeshes._box(st, Vector3(0, y - 1.2, -7.6), Vector3(7.6, 0.1, 0.6), BLOCK.darkened(0.06))
	return st.commit()


## A broad fig tree about 9 m tall and 12 m across, on thick roots.
static func fig_tree() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 1.0, 0.6, 3.6, 7, BARK, 0.0)
	for k in 4:
		var a := TAU * k / 4.0 + 0.3
		PropMeshes._frustum_between(st, Vector3(0, 1.0, 0), Vector3(cos(a) * 1.8, 0, sin(a) * 1.8), 0.35, 5, BARK)
	PropMeshes._blob(st, Vector3(0, 6.2, 0), Vector3(5.6, 2.8, 5.6), FIG, 1.0, 171, 0.18)
	PropMeshes._blob(st, Vector3(1.5, 7.8, -1.0), Vector3(3.0, 1.6, 3.0), FIG_DARK, 1.0, 172, 0.2)
	return st.commit()


## A jacaranda about 7 m tall with a wide purple crown.
static func jacaranda() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.3, 0.2, 3.4, 6, BARK, 0.0)
	PropMeshes._blob(st, Vector3(0, 4.8, 0), Vector3(3.2, 1.6, 3.2), JACARANDA, 1.0, 181, 0.22)
	PropMeshes._blob(st, Vector3(-0.8, 5.8, 0.6), Vector3(1.8, 1.0, 1.8), JACARANDA.lightened(0.12), 1.0, 182, 0.22)
	return st.commit()


## A wooden rack with four surfboards standing in it.
static func surf_rack() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.5, 0), Vector3(1.6, 0.06, 0.3), BARK)
	for x: float in [-1.6, 1.6]:
		PropMeshes._box(st, Vector3(x, 0.5, 0), Vector3(0.06, 0.5, 0.3), BARK)
	for k in 4:
		var x := -1.2 + k * 0.8
		PropMeshes._blob(st, Vector3(x, 1.1, 0), Vector3(0.12, 1.1, 0.3), BOARD_COLORS[k], 0.0, 190 + k, 0.0)
	return st.commit()
