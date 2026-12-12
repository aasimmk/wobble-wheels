class_name DubaiProps
## The Dubai street kit at sunset (content plan A5, Part C): white villas
## with pointed-arch windows and a square wind tower on the roof, glass
## office towers with pale bands, and low sand-coloured walls. Date palms
## come from CairoProps. Fronts face -Z, 12 m wide (narrow 6 m), 10 m deep.
## Invented shapes.

const WHITE := Color("f4efe4")
const WHITE_SHADE := Color("e2d8c6")
const ARCH := Color("6a7a8a")
const WOOD := Color("9a6a42")
const GLASS := Color("7fa0b8")
const GLASS_LIGHT := Color("b8cede")
const BAND := Color("e8eef2")


static func get_mesh(id: String) -> Mesh:
	match id:
		"wind_tower_villa": return villa(12.0, 2, 3, true)
		"arch_villa": return villa(12.0, 3, 4, false)
		"villa_narrow": return villa(6.0, 2, 1, false)
		"glass_tower": return glass_tower(12.0, 14)
	return null


## A white villa: tinted plaster front, pointed-arch windows, a parapet,
## and (optionally) a square wind tower with slatted openings on the roof.
static func villa(width: float, floors: int, bays: int, wind_tower: bool) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var top := 3.4 * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), WHITE)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02),
		Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), WHITE, Vector3.FORWARD, 1.0)
	PropMeshes._box(st, Vector3(0, top + 0.35, -hd + 0.15), Vector3(hw, 0.35, 0.15), WHITE_SHADE)
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		for f in floors:
			var y := 3.4 * f + 1.6
			PropMeshes._box(st, Vector3(x, y, -hd - 0.04), Vector3(0.55, 0.8, 0.03), ARCH)
			PropMeshes._tri(st, Vector3(x - 0.55, y + 0.8, -hd - 0.05), Vector3(x + 0.55, y + 0.8, -hd - 0.05), Vector3(x, y + 1.5, -hd - 0.05), ARCH, 0.0, Vector3.FORWARD)
	if wind_tower:
		var tx := hw - 2.0
		PropMeshes._box(st, Vector3(tx, top + 2.5, 0), Vector3(1.3, 2.5, 1.3), WHITE_SHADE)
		for k in 3:
			PropMeshes._box(st, Vector3(tx - 0.6 + k * 0.6, top + 3.2, -1.32), Vector3(0.12, 1.2, 0.03), WOOD)
	return st.commit()


## A glass office tower `floors` storeys tall: a tinted glass box with pale
## bands at every third floor and a lighter crown.
static func glass_tower(width: float, floors: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var top := 3.6 * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), GLASS)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02),
		Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), GLASS, Vector3.FORWARD, 1.0)
	for f in range(3, floors, 3):
		PropMeshes._box(st, Vector3(0, 3.6 * f, -hd - 0.05), Vector3(hw, 0.25, 0.05), BAND)
	PropMeshes._box(st, Vector3(0, top + 1.5, 0), Vector3(hw - 1.0, 1.5, hd - 1.0), GLASS_LIGHT)
	return st.commit()
