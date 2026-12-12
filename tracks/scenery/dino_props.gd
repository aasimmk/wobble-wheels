class_name DinoProps
## Dino Valley scenery (content plan Part B): big ferns, palm-like cycads,
## horsetail reeds, mossy boulders, and two kinds of small friendly grazing
## dinosaurs (a plated back-spiker and a duck-billed walker). Grazers stand
## well off the road; the scatter never puts anything on the road band.
## Built like the other prop kits: flat faces, sRGB vertex colours, UV.x = 1
## on parts tinted per instance.

const FROND := Color("4f9a3e")
const FROND_DARK := Color("3a7a30")
const TRUNK := Color("7a5a3a")
const REED := Color("6a9a3a")
const STONE := Color("8a8478")
const MOSS := Color("6f9a4a")
const PLATED := Color("8aa860")
const PLATES := Color("e0a050")
const DUCKBILL := Color("6fa8c8")
const BELLY := Color("e8e0c0")
const EYE := Color("2b2d42")


static func get_mesh(id: String) -> Mesh:
	match id:
		"giant_fern": return giant_fern()
		"cycad": return cycad()
		"horsetail": return horsetail()
		"mossy_boulder": return mossy_boulder()
		"plated_grazer": return plated_grazer()
		"duckbill": return duckbill()
	return null


## A clump of long arching fern fronds about 3 m across.
static func giant_fern() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 9:
		var a := TAU * k / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		var mid := d * 1.0 + Vector3.UP * 1.4
		var tip := d * 2.2 + Vector3.UP * 0.4
		var side := d.cross(Vector3.UP) * 0.35
		PropMeshes._quad(st, Vector3.UP * 0.2, mid + side, tip, mid - side, FROND, Vector3.UP, 1.0)
		PropMeshes._quad(st, Vector3.UP * 0.2, mid - side, tip, mid + side, FROND_DARK, Vector3.DOWN, 1.0)
	return st.commit()


## A cycad: a short scaly trunk and a crown of stiff fronds, about 5 m.
static func cycad() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.6, 0.45, 3.4, 7, TRUNK, 0.0)
	var top := Vector3(0, 3.4, 0)
	for k in 10:
		var a := TAU * k / 10.0
		var d := Vector3(cos(a), 0, sin(a))
		var tip := top + d * 2.8 + Vector3.UP * (0.6 if k % 2 else 1.4)
		var side := d.cross(Vector3.UP) * 0.3
		var mid := top + d * 1.4 + Vector3.UP * 1.0
		PropMeshes._quad(st, top, mid + side, tip, mid - side, FROND, Vector3.UP, 1.0)
		PropMeshes._quad(st, top, mid - side, tip, mid + side, FROND_DARK, Vector3.DOWN, 1.0)
	return st.commit()


## A tuft of tall jointed horsetail stems.
static func horsetail() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 7:
		var a := TAU * k / 7.0
		var base := Vector3(cos(a), 0, sin(a)) * 0.35
		var top := base * 1.8 + Vector3.UP * (1.6 + (k % 3) * 0.4)
		PropMeshes._frustum_between(st, base, top, 0.05, 4, REED)
		PropMeshes._frustum_between(st, top, top + Vector3.UP * 0.25, 0.08, 4, REED.darkened(0.25))
	return st.commit()


## A big round boulder with a cap of moss.
static func mossy_boulder() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.9, 0), Vector3(1.6, 1.1, 1.3), STONE, 0.0, 9101, 0.2)
	PropMeshes._blob(st, Vector3(0, 1.5, 0), Vector3(1.2, 0.5, 1.0), MOSS, 1.0, 9102, 0.2, true)
	return st.commit()


## A small plated grazer about 5 m long: a round body with a row of soft
## orange plates down the back, a small head low to the ground (-Z), grazing.
static func plated_grazer() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 1.5, 0), Vector3(1.2, 1.0, 2.2), PLATED, 1.0, 9201, 0.05)
	PropMeshes._blob(st, Vector3(0, 1.1, 0), Vector3(1.0, 0.7, 1.9), BELLY, 0.0, 9202, 0.03)
	for k in 5:
		var z := -1.4 + k * 0.7
		var h := 0.6 + 0.3 * sin(float(k + 1) / 6.0 * PI)
		PropMeshes._tri(st, Vector3(0, 2.3, z - 0.35), Vector3(0, 2.3, z + 0.35), Vector3(0, 2.3 + h, z), PLATES, 0.0, Vector3.RIGHT)
		PropMeshes._tri(st, Vector3(0, 2.3, z - 0.35), Vector3(0, 2.3, z + 0.35), Vector3(0, 2.3 + h, z), PLATES, 0.0, Vector3.LEFT)
	PropMeshes._frustum_between(st, Vector3(0, 1.4, -1.8), Vector3(0, 0.6, -2.8), 0.32, 6, PLATED)
	PropMeshes._blob(st, Vector3(0, 0.55, -3.0), Vector3(0.4, 0.35, 0.55), PLATED, 1.0, 9203, 0.05)
	PropMeshes._frustum_between(st, Vector3(0, 1.5, 1.8), Vector3(0, 0.8, 3.6), 0.35, 6, PLATED)
	for x: float in [-0.6, 0.6]:
		for z: float in [-1.0, 1.0]:
			PropMeshes._frustum(st, Vector3(x, 0, z), 0.3, 0.28, 1.0, 6, PLATED, 0.0)
	return st.commit()


## A duck-billed walker about 6 m tall, standing upright on two legs with a
## long tail, head up and looking round. Facing -Z.
static func duckbill() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 2.8, 0), Vector3(1.0, 1.3, 1.6), DUCKBILL, 1.0, 9301, 0.05)
	PropMeshes._blob(st, Vector3(0, 2.4, -0.3), Vector3(0.85, 1.0, 1.2), BELLY, 0.0, 9302, 0.03)
	PropMeshes._frustum_between(st, Vector3(0, 3.4, -1.0), Vector3(0, 4.9, -1.6), 0.4, 6, DUCKBILL)
	PropMeshes._blob(st, Vector3(0, 5.2, -2.0), Vector3(0.45, 0.5, 0.8), DUCKBILL, 1.0, 9303, 0.04)
	PropMeshes._blob(st, Vector3(0, 5.0, -2.7), Vector3(0.38, 0.2, 0.35), BELLY, 0.0, 9304, 0.0)
	PropMeshes._frustum_between(st, Vector3(0, 5.5, -1.9), Vector3(0, 6.3, -1.2), 0.18, 5, PLATES)
	for x: float in [-0.25, 0.25]:
		PropMeshes._blob(st, Vector3(x, 5.4, -2.35), Vector3(0.09, 0.09, 0.09), EYE, 0.0, 9305, 0.0)
	PropMeshes._frustum_between(st, Vector3(0, 2.6, 1.2), Vector3(0, 1.4, 4.0), 0.4, 6, DUCKBILL)
	for x: float in [-0.55, 0.55]:
		PropMeshes._frustum_between(st, Vector3(x, 2.2, 0.2), Vector3(x, 0.0, 0.3), 0.3, 6, DUCKBILL)
		PropMeshes._frustum_between(st, Vector3(x * 1.4, 3.0, -0.9), Vector3(x * 1.4, 2.4, -1.5), 0.12, 4, DUCKBILL)
	return st.commit()
