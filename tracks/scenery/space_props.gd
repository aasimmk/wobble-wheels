class_name SpaceProps
## Procedural low-poly props for the Space world (content plan Part B): moon
## rocks, small craters, satellite dishes, radio masts, little habitat pods
## and a six-wheeled rover. Built like PropMeshes: flat faces, sRGB vertex
## colours, and UV.x = 1 on the parts prop.gdshader tints per instance
## (pod stripes, rover paint, dish panels).

const ROCK := Color("a7a5a0")
const ROCK_DARK := Color("85837e")
const DUST := Color("bdbab3")
const DUST_DARK := Color("98958e")
const METAL := Color("dfe3e8")
const METAL_DARK := Color("8d96a0")
const PANEL := Color("33507a")
const GLASS := Color("6fb7d6")
const LIGHT := Color("fff1b8")
const TYRE := Color("2b2d42")


static func get_mesh(id: String) -> Mesh:
	match id:
		"moon_rock": return moon_rock()
		"small_crater": return small_crater()
		"satellite_dish": return satellite_dish()
		"radio_mast": return radio_mast()
		"habitat_pod": return habitat_pod()
		"rover": return rover()
	return null


static func moon_rock() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.4, 0), Vector3(1.4, 0.9, 1.2), ROCK, 1.0, 141, 0.32)
	PropMeshes._blob(st, Vector3(1.0, 0.25, 0.6), Vector3(0.6, 0.45, 0.6), ROCK_DARK, 1.0, 142, 0.3)
	PropMeshes._blob(st, Vector3(-0.9, 0.15, -0.5), Vector3(0.4, 0.3, 0.4), ROCK, 1.0, 143, 0.3)
	return st.commit()


## A shallow crater about 7 m across: a low raised rim round a darker,
## slightly sunken-looking floor (drawn just above the ground).
static func small_crater() -> ArrayMesh:
	var st := PropMeshes._begin()
	var sides := 14
	var r_in := 2.6
	var r_top := 3.1
	var r_out := 3.6
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var h0 := 0.45 + 0.12 * sin(a0 * 3.0)
		var h1 := 0.45 + 0.12 * sin(a1 * 3.0)
		var out := (d0 + d1).normalized()
		PropMeshes._quad(st, d0 * r_out, d1 * r_out, d1 * r_top + Vector3.UP * h1, d0 * r_top + Vector3.UP * h0, DUST, out + Vector3.UP, 0.0)
		PropMeshes._quad(st, d0 * r_top + Vector3.UP * h0, d1 * r_top + Vector3.UP * h1, d1 * r_in + Vector3.UP * 0.03, d0 * r_in + Vector3.UP * 0.03, DUST_DARK, -out + Vector3.UP, 0.0)
		PropMeshes._tri(st, Vector3.UP * 0.03, d0 * r_in + Vector3.UP * 0.03, d1 * r_in + Vector3.UP * 0.03, DUST_DARK.darkened(0.12), 0.0, Vector3.UP)
	return st.commit()


## A satellite dish about 4 m tall on a tripod, tilted at the sky.
static func satellite_dish() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 3:
		var a := TAU * k / 3.0
		PropMeshes._frustum_between(st, Vector3(cos(a) * 0.9, 0, sin(a) * 0.9), Vector3(0, 2.2, 0), 0.06, 4, METAL_DARK)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-40.0))
	var centre := Vector3(0, 2.6, 0)
	var sides := 12
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var rim0 := centre + tilt * Vector3(cos(a0) * 1.8, 0.55, sin(a0) * 1.8)
		var rim1 := centre + tilt * Vector3(cos(a1) * 1.8, 0.55, sin(a1) * 1.8)
		PropMeshes._tri(st, centre, rim0, rim1, Color.WHITE, 1.0, tilt * Vector3.UP)
		PropMeshes._tri(st, centre, rim1, rim0, METAL_DARK, 0.0, tilt * Vector3.DOWN)
	PropMeshes._frustum_between(st, centre, centre + tilt * Vector3(0, 1.6, 0), 0.05, 4, METAL_DARK)
	PropMeshes._blob(st, centre + tilt * Vector3(0, 1.7, 0), Vector3(0.15, 0.15, 0.15), LIGHT, 0.0, 3, 0.0)
	return st.commit()


## A thin lattice radio mast about 10 m tall with a light on top.
static func radio_mast() -> ArrayMesh:
	var st := PropMeshes._begin()
	var corners: Array[Vector3] = [Vector3(-0.4, 0, -0.4), Vector3(0.4, 0, -0.4), Vector3(0.4, 0, 0.4), Vector3(-0.4, 0, 0.4)]
	for c in corners:
		PropMeshes._frustum_between(st, c, c * 0.3 + Vector3(0, 10, 0), 0.04, 3, METAL)
	for k in 5:
		var y0 := k * 2.0
		var y1 := y0 + 2.0
		for q in 4:
			var a := corners[q].lerp(corners[q] * 0.3, y0 / 10.0) + Vector3(0, y0, 0)
			var b := corners[(q + 1) % 4].lerp(corners[(q + 1) % 4] * 0.3, y1 / 10.0) + Vector3(0, y1, 0)
			PropMeshes._frustum_between(st, a, b, 0.025, 3, METAL_DARK)
	PropMeshes._box(st, Vector3(0, 0.15, 0), Vector3(0.7, 0.15, 0.7), METAL_DARK)
	PropMeshes._blob(st, Vector3(0, 10.2, 0), Vector3(0.22, 0.22, 0.22), LIGHT, 0.0, 5, 0.0)
	return st.commit()


## A little round habitat pod 4 m across on legs, with a tinted band and a
## round window. Door toward -Z.
static func habitat_pod() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		PropMeshes._frustum_between(st, Vector3(cos(a) * 1.8, 0, sin(a) * 1.8), Vector3(cos(a) * 1.4, 0.8, sin(a) * 1.4), 0.08, 4, METAL_DARK)
		PropMeshes._frustum(st, Vector3(cos(a) * 1.8, 0, sin(a) * 1.8), 0.3, 0.25, 0.08, 6, METAL_DARK, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.7, 0), 1.9, 2.0, 1.2, 12, METAL, 0.0)
	PropMeshes._frustum(st, Vector3(0, 1.3, 0), 2.03, 2.03, 0.35, 12, Color.WHITE, 1.0)
	PropMeshes._blob(st, Vector3(0, 1.9, 0), Vector3(2.0, 1.4, 2.0), METAL, 0.0, 7, 0.0, true)
	PropMeshes._box(st, Vector3(0, 1.3, -2.0), Vector3(0.5, 0.6, 0.06), METAL_DARK)
	PropMeshes._blob(st, Vector3(1.3, 2.3, -1.2), Vector3(0.35, 0.35, 0.2), GLASS, 0.0, 9, 0.0)
	PropMeshes._frustum_between(st, Vector3(0, 3.2, 0), Vector3(0, 4.2, 0), 0.04, 3, METAL_DARK)
	PropMeshes._blob(st, Vector3(0, 4.25, 0), Vector3(0.12, 0.12, 0.12), LIGHT, 0.0, 11, 0.0)
	return st.commit()


## A six-wheeled moon rover with a tinted body, a mast camera and a solar
## panel. Nose toward -Z.
static func rover() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.9, 0), Vector3(0.9, 0.35, 1.5), Color.WHITE)
	PropMeshes._box(st, Vector3(0, 1.5, 0.5), Vector3(1.1, 0.04, 0.9), PANEL)
	PropMeshes._frustum_between(st, Vector3(0, 1.25, -1.1), Vector3(0, 2.1, -1.1), 0.05, 4, METAL_DARK)
	PropMeshes._box(st, Vector3(0, 2.2, -1.1), Vector3(0.25, 0.15, 0.15), METAL)
	for x: float in [-0.35, 0.35]:
		PropMeshes._blob(st, Vector3(x * 0.4, 2.22, -1.27), Vector3(0.06, 0.06, 0.03), GLASS, 0.0, 13, 0.0)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.1, 0.0, 1.1]:
			PropMeshes._drum(st, Vector3(side * 1.05, 0.42, z), 0.42, 0.3, 8, TYRE)
	return CityProps._tint_white(st.commit())
