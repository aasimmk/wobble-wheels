class_name RomeProps
## The Rome street kit for a warm afternoon (content plan A5, Part C):
## ochre and terracotta houses with green shutters, tiled roofs and
## balconies, tall dark cypresses, flat-topped umbrella pines and parked
## scooters. Built like CityProps: flat faces, sRGB vertex colours, UV.x = 1
## on parts tinted per instance (the house walls, the scooter body). Fronts
## face -Z, 12 m wide (narrow 6 m), 10 m deep. Invented shapes.

const OCHRE := Color("e0a35c")
const TRIM := Color("f2e4c8")
const SHUTTER := Color("4f7a52")
const ROOF := Color("b8603e")
const WINDOW := Color("3a3330")
const IRON := Color("2f2b2c")
const CYPRESS := Color("2f5a3a")
const PINE := Color("4a7a44")
const BARK := Color("7a5a44")
const SCOOTER := Color("7fc4b8")
const TYRE := Color("2b2d42")
const SEAT := Color("5a4636")


static func get_mesh(id: String) -> Mesh:
	match id:
		"ochre_house": return ochre_house(12.0, 4, 4)
		"ochre_house_low": return ochre_house(12.0, 3, 3)
		"ochre_narrow": return ochre_house(6.0, 4, 2)
		"cypress": return cypress()
		"umbrella_pine": return umbrella_pine()
		"scooter": return scooter()
	return null


## A plastered house with a tinted wall, shuttered windows, a small iron
## balcony on the first floor and a low tiled roof with deep eaves.
static func ochre_house(width: float, floors: int, bays: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var storey := 3.4
	var top := storey * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), OCHRE)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02), Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), OCHRE, Vector3.FORWARD, 1.0)
	PropMeshes._box(st, Vector3(0, top + 0.15, -hd - 0.4), Vector3(hw + 0.3, 0.15, 0.5), TRIM)
	for side: float in [-1.0, 1.0]:
		PropMeshes._quad(st, Vector3(-hw - 0.3, top + 0.3, side * (hd + 0.6)), Vector3(hw + 0.3, top + 0.3, side * (hd + 0.6)), Vector3(hw + 0.3, top + 2.0, 0), Vector3(-hw - 0.3, top + 2.0, 0), ROOF, Vector3(0, 1, side))
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		for f in floors:
			var y := storey * f + 1.8
			if f == 0 and b % 2 == 0:
				PropMeshes._box(st, Vector3(x, 1.2, -hd - 0.04), Vector3(bay * 0.28, 1.2, 0.03), WINDOW)
				continue
			PropMeshes._box(st, Vector3(x, y, -hd - 0.04), Vector3(bay * 0.16, 0.85, 0.03), WINDOW)
			for s: float in [-1.0, 1.0]:
				PropMeshes._box(st, Vector3(x + s * bay * 0.27, y, -hd - 0.06), Vector3(bay * 0.1, 0.85, 0.03), SHUTTER)
	# A balcony over the middle of the first floor.
	PropMeshes._box(st, Vector3(0, storey + 0.4, -hd - 0.7), Vector3(minf(hw, 2.4), 0.08, 0.7), TRIM)
	PropMeshes._box(st, Vector3(0, storey + 0.9, -hd - 1.38), Vector3(minf(hw, 2.4), 0.45, 0.03), IRON)
	return st.commit()


## A slim dark cypress about 9 m tall.
static func cypress() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.2, 0.15, 0.8, 5, BARK, 0.0)
	PropMeshes._blob(st, Vector3(0, 4.6, 0), Vector3(0.95, 4.2, 0.95), CYPRESS, 1.0, 201, 0.1)
	return st.commit()


## An umbrella pine: a tall bare leaning trunk and a flat wide crown,
## about 10 m tall and 9 m across.
static func umbrella_pine() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum_between(st, Vector3.ZERO, Vector3(0.8, 7.5, 0.2), 0.35, 6, BARK)
	PropMeshes._frustum_between(st, Vector3(0.6, 5.5, 0.15), Vector3(-1.2, 7.6, -0.3), 0.2, 5, BARK)
	PropMeshes._blob(st, Vector3(0.4, 8.4, 0), Vector3(4.6, 1.1, 4.2), PINE, 1.0, 211, 0.15)
	return st.commit()


## A small parked scooter, nose to -Z, tinted body.
static func scooter() -> ArrayMesh:
	var st := PropMeshes._begin()
	for z: float in [-0.65, 0.65]:
		PropMeshes._drum(st, Vector3(0, 0.25, z), 0.25, 0.12, 8, TYRE)
	PropMeshes._blob(st, Vector3(0, 0.55, 0.3), Vector3(0.28, 0.25, 0.55), SCOOTER, 1.0, 221, 0.05)
	PropMeshes._box(st, Vector3(0, 0.4, -0.3), Vector3(0.18, 0.06, 0.35), SCOOTER)
	PropMeshes._frustum_between(st, Vector3(0, 0.3, -0.65), Vector3(0, 1.05, -0.55), 0.05, 4, IRON)
	PropMeshes._box(st, Vector3(0, 1.05, -0.55), Vector3(0.32, 0.03, 0.03), IRON)
	PropMeshes._box(st, Vector3(0, 0.83, 0.35), Vector3(0.18, 0.05, 0.3), SEAT)
	return st.commit()
