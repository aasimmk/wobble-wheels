class_name RioProps
## The Rio de Janeiro street kit on a sunny day (content plan A5, Part C):
## pastel apartment blocks with deep balconies, small bright houses dotted
## up the green hills, coconut kiosks on the seafront and almond trees.
## Fronts face -Z, 12 m wide (narrow 6 m), 10 m deep. Invented shapes.

const WALL := Color("f2e6d0")
const WALL_SHADE := Color("d8ccb4")
const BALCONY := Color("fbf8ef")
const WINDOW := Color("4a5a6a")
const HOUSES := [Color("f6d55c"), Color("41b3a3"), Color("f28c8c"), Color("8fd0f2"), Color("c38de0")]
const ROOF := Color("c46a4a")
const KIOSK := Color("2f9a5a")
const THATCH := Color("d8b878")
const COCONUT := Color("6a8a3a")
const ALMOND := Color("4f9a3e")
const BARK := Color("7a5a3e")


static func get_mesh(id: String) -> Mesh:
	match id:
		"balcony_flats": return balcony_flats(12.0, 6)
		"balcony_flats_low": return balcony_flats(12.0, 4)
		"flats_narrow": return balcony_flats(6.0, 4)
		"hill_house": return hill_house()
		"coconut_kiosk": return coconut_kiosk()
		"almond_tree": return almond_tree()
	return null


## An apartment block with a deep white balcony band on every floor.
static func balcony_flats(width: float, floors: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var storey := 3.0
	var top := storey * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), WALL)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02),
		Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), WALL, Vector3.FORWARD, 1.0)
	for f in floors:
		PropMeshes._box(st, Vector3(0, storey * f + 1.6, -hd - 0.04), Vector3(hw - 0.8, 0.7, 0.03), WINDOW)
		if f > 0:
			PropMeshes._box(st, Vector3(0, storey * f + 0.4, -hd - 0.7), Vector3(hw - 0.2, 0.4, 0.7), BALCONY)
	PropMeshes._box(st, Vector3(0, top + 0.2, 0), Vector3(hw, 0.2, hd), WALL_SHADE)
	return st.commit()


## A small bright house with a tiled roof, about 5 m, for the hillsides.
static func hill_house() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 1.6, 0), Vector3(2.4, 1.6, 2.0), HOUSES[0])
	PropMeshes._quad(st, Vector3(-2.5, 0.05, -2.02), Vector3(2.5, 0.05, -2.02), Vector3(2.5, 3.15, -2.02), Vector3(-2.5, 3.15, -2.02), HOUSES[0], Vector3.FORWARD, 1.0)
	PropMeshes._box(st, Vector3(0, 3.45, 0), Vector3(2.6, 0.25, 2.2), ROOF)
	PropMeshes._box(st, Vector3(-1.0, 1.8, -2.05), Vector3(0.5, 0.5, 0.03), WINDOW)
	PropMeshes._box(st, Vector3(1.0, 1.0, -2.05), Vector3(0.45, 1.0, 0.03), WINDOW)
	return st.commit()


## A green seafront kiosk with a thatched round roof and coconuts.
static func coconut_kiosk() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 1.2, 1.2, 1.1, 8, KIOSK, 0.0)
	for k in 4:
		var a := TAU * k / 4.0
		PropMeshes._frustum(st, Vector3(cos(a), 1.1, sin(a)), 0.06, 0.06, 1.3, 4, BARK, 0.0)
	PropMeshes._frustum(st, Vector3(0, 2.4, 0), 1.9, 0.0, 1.1, 8, THATCH, 0.0)
	for k in 5:
		PropMeshes._blob(st, Vector3(-0.6 + k * 0.3, 1.3, -0.9), Vector3(0.2, 0.2, 0.2), COCONUT, 0.0, 7600 + k, 0.1)
	return st.commit()


## An almond tree: a leaning trunk and layered flat crowns, about 7 m.
static func almond_tree() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum_between(st, Vector3.ZERO, Vector3(0.4, 3.6, 0.2), 0.3, 6, BARK)
	for k in 3:
		PropMeshes._blob(st, Vector3(0.4, 3.6 + k * 1.1, 0.2), Vector3(3.2 - k * 0.8, 0.6, 3.0 - k * 0.8), ALMOND.lightened(0.06 * k), 1.0, 7610 + k, 0.15)
	return st.commit()
