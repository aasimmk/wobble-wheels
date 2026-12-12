class_name VolcanoProps
## Procedural low-poly props for the Volcano world (content plan Part B):
## black lava boulders with glowing cracks, jagged rock spires, tropical
## fern tufts and broad-leaf shrubs on the green slopes. Palms come from
## BeachProps. Built like PropMeshes; the glowing cracks are self-lit
## (PropMeshes.glow) and never change over time.

const BASALT := Color("2f2b2c")
const BASALT_LIGHT := Color("443e3d")
const CRACK := Color("ff7a2a")
const FERN := Color("3f8f4a")
const FERN_DARK := Color("2f6f3a")
const SHRUB := Color("4c9a52")
const RED_LEAF := Color("c8423a")


static func get_mesh(id: String) -> Mesh:
	match id:
		"lava_boulder": return lava_boulder()
		"rock_spire": return rock_spire()
		"fern_tuft": return fern_tuft()
		"red_shrub": return red_shrub()
	return null


## A dark boulder about 3 m across with orange cracks glowing in its sides.
static func lava_boulder() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.9, 0), Vector3(1.6, 1.1, 1.4), BASALT, 1.0, 51, 0.24)
	PropMeshes.glow = 1.0
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var c := d * 1.45 + Vector3(0, 0.8, 0)
		PropMeshes._quad(st, c - side * 0.5 + Vector3(0, -0.4, 0), c + side * 0.1 + Vector3(0, -0.5, 0), c + side * 0.45 + Vector3(0, 0.45, 0), c - side * 0.05 + Vector3(0, 0.5, 0), CRACK, d)
	PropMeshes.glow = 0.0
	return st.commit()


## A jagged black rock spire about 5 m tall.
static func rock_spire() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 1.3, 0.0, 5.0, 5, BASALT_LIGHT, 1.0)
	PropMeshes._frustum(st, Vector3(1.0, 0, 0.6), 0.7, 0.0, 2.6, 5, BASALT, 1.0)
	PropMeshes._blob(st, Vector3(-0.9, 0.3, -0.5), Vector3(0.7, 0.5, 0.6), BASALT, 1.0, 61, 0.25)
	return st.commit()


## A tuft of fern fronds about 1.6 m across.
static func fern_tuft() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 7:
		var a := TAU * k / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP) * 0.22
		var tip := d * 1.0 + Vector3(0, 0.55, 0)
		var mid := d * 0.5 + Vector3(0, 0.75, 0)
		PropMeshes._quad(st, Vector3(0, 0.1, 0), mid + side, tip, mid - side, FERN if k % 2 else FERN_DARK, Vector3.UP, 1.0)
		PropMeshes._quad(st, Vector3(0, 0.1, 0), mid - side, tip, mid + side, FERN_DARK, Vector3.DOWN, 1.0)
	return st.commit()


## A round shrub with red-tipped leaves, about 2 m across.
static func red_shrub() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.9, 0), Vector3(1.0, 0.9, 1.0), SHRUB, 1.0, 71, 0.18)
	PropMeshes._blob(st, Vector3(0.3, 1.6, 0.2), Vector3(0.5, 0.35, 0.5), RED_LEAF, 0.0, 72, 0.2)
	return st.commit()
