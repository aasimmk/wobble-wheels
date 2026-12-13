class_name DesertProps
## Procedural low-poly props for the Desert Canyon world (content plan
## Part B): tall branching cacti, round barrel cacti, red rock piles and
## dry tumbleweed bushes. Built like PropMeshes: flat faces, sRGB vertex
## colours, UV.x = 1 on the parts prop.gdshader tints per instance.

const CACTUS := Color("4f8a4a")
const CACTUS_DARK := Color("3d6f3b")
const FLOWER := Color("f28cb1")
const ROCK := Color("c0643c")
const ROCK_LIGHT := Color("d88358")
const ROCK_DARK := Color("9a4b2e")
const BRUSH := Color("b39a6a")
const BRUSH_DARK := Color("8f7a50")


static func get_mesh(id: String) -> Mesh:
	match id:
		"saguaro": return saguaro()
		"barrel_cactus": return barrel_cactus()
		"red_rocks": return red_rocks()
		"tumbleweed": return tumbleweed()
	return null


## A tall cactus about 6 m high with two arms bending up. Radius about 1.6 m.
static func saguaro() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.5, 0.42, 5.6, 8, CACTUS, 1.0)
	PropMeshes._blob(st, Vector3(0, 5.6, 0), Vector3(0.42, 0.35, 0.42), CACTUS, 1.0, 11, 0.02)
	for arm: Vector3 in [Vector3(1, 2.2, 0), Vector3(-1, 3.0, 0.2)]:
		var side := signf(arm.x)
		var root := Vector3(0, arm.y, arm.z)
		var elbow := Vector3(side * 1.3, arm.y + 0.2, arm.z)
		PropMeshes._frustum_between(st, root, elbow, 0.3, 6, CACTUS_DARK)
		PropMeshes._frustum(st, elbow - Vector3(0, 0.3, 0), 0.3, 0.27, 1.8 + absf(arm.x) * 0.2, 6, CACTUS, 1.0)
		PropMeshes._blob(st, elbow + Vector3(0, 1.6, 0), Vector3(0.27, 0.22, 0.27), FLOWER, 0.0, 12 + int(side), 0.05)
	return st.commit()


## A squat round cactus about 1 m tall with a pink flower on top.
static func barrel_cactus() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.55, 0), Vector3(0.6, 0.65, 0.6), CACTUS, 1.0, 21, 0.06)
	PropMeshes._blob(st, Vector3(0.9, 0.35, 0.3), Vector3(0.38, 0.4, 0.38), CACTUS_DARK, 1.0, 22, 0.06)
	PropMeshes._blob(st, Vector3(0, 1.2, 0), Vector3(0.22, 0.14, 0.22), FLOWER, 0.0, 23, 0.1)
	return st.commit()


## A pile of three red sandstone boulders, about 3.5 m across.
static func red_rocks() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 1.0, 0), Vector3(1.8, 1.4, 1.5), ROCK, 1.0, 31, 0.22)
	PropMeshes._blob(st, Vector3(1.6, 0.6, 0.8), Vector3(1.0, 0.8, 0.9), ROCK_LIGHT, 1.0, 32, 0.25)
	PropMeshes._blob(st, Vector3(-1.4, 0.4, -0.6), Vector3(0.8, 0.5, 0.7), ROCK_DARK, 1.0, 33, 0.25)
	return st.commit()


## A low dry bush, a tangle of pale twigs about 1.4 m across.
static func tumbleweed() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.6, 0), Vector3(0.75, 0.6, 0.75), BRUSH, 1.0, 41, 0.3)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		PropMeshes._frustum_between(st, Vector3(0, 0.3, 0), d * 0.95 + Vector3(0, 0.9, 0), 0.04, 3, BRUSH_DARK)
	return st.commit()
