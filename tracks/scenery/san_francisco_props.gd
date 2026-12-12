class_name SanFranciscoProps
## The San Francisco street kit on a foggy morning (content plan A5, Part
## C): painted wooden row houses with bay windows, white trim and a gable,
## tall narrow ones in between, little cable cars parked along the kerb,
## and wind-shaped cypress trees. Fronts face -Z, 12 m wide (narrow 6 m),
## 10 m deep. Invented shapes.

const PAINT := Color("f2c8d8")
const TRIM := Color("fbf8ef")
const WINDOW := Color("4a5a6a")
const ROOF := Color("5a5560")
const CAR_RED := Color("c8453a")
const CAR_CREAM := Color("f2e4c8")
const WOOD := Color("8a5a3a")
const CYPRESS := Color("3f6a4a")
const BARK := Color("6a5040")


static func get_mesh(id: String) -> Mesh:
	match id:
		"painted_pair": return painted_house(12.0, 2)
		"painted_tall": return painted_house(12.0, 3)
		"painted_narrow": return painted_house(6.0, 3)
		"cable_car": return cable_car()
		"wind_cypress": return wind_cypress()
	return null


## Painted row houses: a tinted wooden front with one bay window per 6 m,
## white trim bands and a pointed gable over each bay.
static func painted_house(width: float, floors: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var storey := 3.2
	var top := storey * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), PAINT)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02),
		Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), PAINT, Vector3.FORWARD, 1.0)
	var houses := int(width / 6.0)
	for h in houses:
		var cx := -hw + 3.0 + h * 6.0
		# Bay window: a box jutting out, two floors tall, with three panes.
		PropMeshes._box(st, Vector3(cx - 1.0, storey + 0.2, -hd - 0.6), Vector3(1.3, storey - 0.4, 0.6), TRIM)
		for f in floors:
			for k in 3:
				PropMeshes._box(st, Vector3(cx - 1.8 + k * 0.8, storey * f + 1.7, -hd - (1.22 if f < 2 else 0.04)), Vector3(0.28, 0.7, 0.03), WINDOW)
		# Door with steps.
		PropMeshes._box(st, Vector3(cx + 1.7, 1.2, -hd - 0.04), Vector3(0.5, 1.1, 0.03), WOOD)
		PropMeshes._box(st, Vector3(cx + 1.7, 0.2, -hd - 0.5), Vector3(0.7, 0.2, 0.5), TRIM)
		# Gable over the house.
		PropMeshes._tri(st, Vector3(cx - 3.0, top, -hd - 0.05), Vector3(cx + 3.0, top, -hd - 0.05), Vector3(cx, top + 2.4, -hd - 0.05), PAINT, 1.0, Vector3.FORWARD)
		PropMeshes._quad(st, Vector3(cx - 3.0, top, -hd), Vector3(cx, top + 2.4, -hd), Vector3(cx, top + 2.4, hd), Vector3(cx - 3.0, top, hd), ROOF, Vector3(-1, 1, 0))
		PropMeshes._quad(st, Vector3(cx + 3.0, top, -hd), Vector3(cx, top + 2.4, -hd), Vector3(cx, top + 2.4, hd), Vector3(cx + 3.0, top, hd), ROOF, Vector3(1, 1, 0))
	for f in range(1, floors + 1):
		PropMeshes._box(st, Vector3(0, storey * f - 0.05, -hd - 0.08), Vector3(hw, 0.1, 0.06), TRIM)
	return st.commit()


## A little cable car about 8 m long: red lower panels, cream upper body,
## open ends with poles and a slatted roof. Nose -Z.
static func cable_car() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.9, 0), Vector3(1.2, 0.5, 3.8), CAR_RED)
	PropMeshes._box(st, Vector3(0, 2.0, 0), Vector3(1.15, 0.7, 2.6), CAR_CREAM)
	for side: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(side * 1.17, 2.1, 0), Vector3(0.03, 0.45, 2.3), WINDOW)
		for z: float in [-3.4, -2.8, 2.8, 3.4]:
			PropMeshes._frustum(st, Vector3(side * 1.0, 1.4, z), 0.04, 0.04, 1.6, 4, WOOD, 0.0)
	PropMeshes._box(st, Vector3(0, 3.05, 0), Vector3(1.35, 0.15, 4.0), CAR_RED.darkened(0.2))
	for z: float in [-2.6, 2.6]:
		PropMeshes._drum(st, Vector3(0, 0.3, z), 0.3, 2.0, 8, Color("2b2d42"))
	return st.commit()


## A cypress bent by the sea wind: a leaning trunk and flat wind-swept
## layers of crown, about 8 m.
static func wind_cypress() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum_between(st, Vector3.ZERO, Vector3(1.4, 4.4, 0), 0.35, 6, BARK)
	for k in 3:
		PropMeshes._blob(st, Vector3(1.4 + k * 0.8, 4.2 + k * 1.0, 0), Vector3(3.0 - k * 0.6, 0.8, 2.2 - k * 0.4), CYPRESS.lightened(0.05 * k), 1.0, 7700 + k, 0.2)
	return st.commit()
