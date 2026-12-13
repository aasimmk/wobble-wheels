class_name AgraProps
## The Agra street kit at sunrise (content plan A5, Part C): red sandstone
## houses with carved overhanging balconies and small domed roof kiosks,
## three-wheeled auto-rickshaws in green and yellow, marigold flower stalls
## and neem trees. Fronts face -Z, 12 m wide (narrow 6 m), 10 m deep.
## Invented shapes.

const SANDSTONE := Color("c97a56")
const SANDSTONE_LIGHT := Color("dc9a72")
const SANDSTONE_DARK := Color("a65a3e")
const WINDOW := Color("4a3a32")
const MARBLE := Color("f2ece0")
const RICKSHAW := Color("3f9a4a")
const RICKSHAW_TOP := Color("f6d55c")
const TYRE := Color("2b2d42")
const MARIGOLD := [Color("f6a03a"), Color("f6d55c"), Color("e8574a")]
const NEEM := Color("5a9a42")
const BARK := Color("7a5a3e")
const CLOTH := Color("f2e4c8")


static func get_mesh(id: String) -> Mesh:
	match id:
		"sandstone_house": return sandstone_house(12.0, 3, 3)
		"sandstone_tall": return sandstone_house(12.0, 4, 4)
		"sandstone_narrow": return sandstone_house(6.0, 3, 1)
		"auto_rickshaw": return auto_rickshaw()
		"marigold_stall": return marigold_stall()
		"neem_tree": return neem_tree()
	return null


## A sandstone house: tinted front, dark windows with pale frames, an
## overhanging carved balcony on the first floor and a small white domed
## kiosk on the roof corner.
static func sandstone_house(width: float, floors: int, bays: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := 5.0
	var storey := 3.3
	var top := storey * floors
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), SANDSTONE)
	PropMeshes._quad(st, Vector3(-hw + 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, 0.1, -hd - 0.02), Vector3(hw - 0.1, top - 0.1, -hd - 0.02),
		Vector3(-hw + 0.1, top - 0.1, -hd - 0.02), SANDSTONE, Vector3.FORWARD, 1.0)
	PropMeshes._box(st, Vector3(0, top + 0.3, -hd + 0.2), Vector3(hw, 0.3, 0.2), SANDSTONE_DARK)
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		for f in floors:
			var y := storey * f + 1.7
			PropMeshes._box(st, Vector3(x, y, -hd - 0.04), Vector3(0.62, 0.9, 0.03), MARBLE)
			PropMeshes._box(st, Vector3(x, y, -hd - 0.06), Vector3(0.48, 0.78, 0.03), WINDOW)
	# A jutting balcony with a little curved roof on the first floor.
	var bx := -hw + bay * 0.5
	PropMeshes._box(st, Vector3(bx, storey + 1.2, -hd - 0.7), Vector3(1.2, 1.0, 0.7), SANDSTONE_LIGHT)
	PropMeshes._blob(st, Vector3(bx, storey + 2.3, -hd - 0.7), Vector3(1.3, 0.5, 0.8), SANDSTONE_DARK, 0.0, 7400, 0.0, true)
	var kx := hw - 1.6
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		PropMeshes._frustum_between(st, Vector3(kx + cos(a) * 0.9, top, sin(a) * 0.9 - 2.0), Vector3(kx + cos(a) * 0.9, top + 1.8, sin(a) * 0.9 - 2.0), 0.1, 4, MARBLE)
	PropMeshes._blob(st, Vector3(kx, top + 1.8, -2.0), Vector3(1.3, 1.2, 1.3), MARBLE, 0.0, 7401, 0.0, true)
	return st.commit()


## An auto-rickshaw: a green three-wheeler with a yellow canvas top, one
## wheel in front (-Z), two behind.
static func auto_rickshaw() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.75, 0.2), Vector3(0.7, 0.45, 1.0), RICKSHAW)
	PropMeshes._box(st, Vector3(0, 0.75, -0.95), Vector3(0.35, 0.4, 0.3), RICKSHAW)
	PropMeshes._blob(st, Vector3(0, 1.5, 0.15), Vector3(0.78, 0.55, 1.15), RICKSHAW_TOP, 1.0, 7410, 0.0, true)
	for p: Vector3 in [Vector3(0, 0.28, -1.05), Vector3(-0.62, 0.28, 0.8), Vector3(0.62, 0.28, 0.8)]:
		PropMeshes._drum(st, p, 0.28, 0.16, 8, TYRE)
	return st.commit()


## A flower stall: a low table heaped with orange and yellow marigolds and
## strings of garlands hanging from a pale cloth roof on four poles.
static func marigold_stall() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.45, 0), Vector3(1.5, 0.45, 0.7), BARK)
	for k in 4:
		PropMeshes._blob(st, Vector3(-1.1 + k * 0.73, 1.05, 0), Vector3(0.4, 0.25, 0.45), MARIGOLD[k % 3], 0.0, 7420 + k, 0.3)
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.8, 0.8]:
			PropMeshes._frustum(st, Vector3(x, 0, z), 0.04, 0.04, 2.4, 4, BARK, 0.0)
	PropMeshes._box(st, Vector3(0, 2.45, 0), Vector3(1.7, 0.05, 1.0), CLOTH)
	for k in 5:
		var x := -1.3 + k * 0.65
		PropMeshes._frustum_between(st, Vector3(x, 2.4, -1.0), Vector3(x, 1.5, -1.0), 0.07, 4, MARIGOLD[k % 3])
	return st.commit()


## A neem tree: a short trunk and a broad rounded crown, about 8 m.
static func neem_tree() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.35, 0.25, 3.2, 6, BARK, 0.0)
	PropMeshes._blob(st, Vector3(0, 4.6, 0), Vector3(3.2, 2.2, 3.0), NEEM, 1.0, 7430, 0.2)
	PropMeshes._blob(st, Vector3(1.2, 5.6, 0.6), Vector3(2.0, 1.6, 2.0), NEEM.lightened(0.1), 1.0, 7431, 0.2)
	return st.commit()
