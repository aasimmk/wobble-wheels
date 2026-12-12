class_name ToyRoomProps
## Procedural low-poly props for the Toy Room world (content plan Part B):
## things lying on a bedroom floor seen from a toy car, so everything is
## giant: stacked letter blocks, a bouncy ball, crayons, a ring stacker and
## a bath duck. Built like PropMeshes; UV.x = 1 parts take a per-instance
## colour, so blocks, balls and crayons come in many colours.

const WOOD := Color("e7c48f")
const WOOD_DARK := Color("c99d62")
const BLOCK := Color("e8574a")
const BALL := Color("41b3a3")
const BALL_STRIPE := Color("fbf3e4")
const CRAYON := Color("5b8def")
const PAPER := Color("fbf3e4")
const DUCK := Color("f6d55c")
const BEAK := Color("f08a3c")
const EYE := Color("2b2d42")


static func get_mesh(id: String) -> Mesh:
	match id:
		"letter_blocks": return letter_blocks()
		"bouncy_ball": return bouncy_ball()
		"crayon": return crayon()
		"ring_stacker": return ring_stacker()
		"bath_duck": return bath_duck()
	return null


## Three wooden blocks, 2.4 m cubes, two side by side and one on top, each
## face painted with a tinted panel.
static func letter_blocks() -> ArrayMesh:
	var st := PropMeshes._begin()
	for b: Vector3 in [Vector3(-1.3, 1.2, 0), Vector3(1.3, 1.2, 0.3), Vector3(0, 3.6, 0.1)]:
		PropMeshes._box(st, b, Vector3(1.2, 1.2, 1.2), WOOD)
		for n: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			var u := n.cross(Vector3.UP) * 0.85
			var v := Vector3.UP * 0.85
			var f := b + n * 1.21
			PropMeshes._quad(st, f - u - v, f + u - v, f + u + v, f - u + v, BLOCK, n, 1.0)
	return st.commit()


## A ball 3 m across with a pale stripe round it.
static func bouncy_ball() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 1.5, 0), Vector3(1.5, 1.5, 1.5), BALL, 1.0, 101, 0.0)
	PropMeshes._frustum(st, Vector3(0, 1.35, 0), 1.52, 1.52, 0.3, 14, BALL_STRIPE, 0.0)
	return st.commit()


## A crayon lying on the floor, 7 m long, with a paper wrapper.
static func crayon() -> ArrayMesh:
	var st := PropMeshes._begin()
	var r := 0.45
	PropMeshes._frustum_between(st, Vector3(-3.0, r, 0), Vector3(2.2, r, 0), r, 8, CRAYON)
	PropMeshes._frustum_between(st, Vector3(-2.2, r, 0), Vector3(1.4, r, 0), r + 0.03, 8, PAPER)
	# The cone tip, tinted like the body.
	var tip := Vector3(3.4, r, 0)
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var p0 := Vector3(2.2, r + cos(a0) * r, sin(a0) * r)
		var p1 := Vector3(2.2, r + cos(a1) * r, sin(a1) * r)
		PropMeshes._tri(st, p0, p1, tip, CRAYON, 1.0, (p0 + p1) / 2.0 - Vector3(2.2, r, 0) + Vector3.RIGHT * 0.5)
	# Ends: tint the body too.
	PropMeshes._frustum_between(st, Vector3(-3.0, r, 0), Vector3(-2.2, r, 0), r + 0.01, 8, CRAYON)
	return st.commit()


## A baby's ring stacker about 4 m tall: a cone of chunky rings on a base.
static func ring_stacker() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 1.6, 1.6, 0.4, 12, WOOD_DARK, 0.0)
	var colors: Array[Color] = [Color("e8574a"), Color("f6a23c"), Color("f6d55c"), Color("6cc56c"), Color("5b8def")]
	for k in 5:
		var r := 1.4 - k * 0.22
		PropMeshes._blob(st, Vector3(0, 0.75 + k * 0.62, 0), Vector3(r, 0.34, r), colors[k], 0.0, 111 + k, 0.0)
	PropMeshes._blob(st, Vector3(0, 4.0, 0), Vector3(0.38, 0.38, 0.38), Color("c38bff"), 0.0, 117, 0.0)
	return st.commit()


## A bath duck about 3 m tall, facing -Z.
static func bath_duck() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 1.1, 0.2), Vector3(1.4, 1.0, 1.7), DUCK, 0.0, 121, 0.04)
	PropMeshes._blob(st, Vector3(0, 2.4, -0.8), Vector3(0.85, 0.85, 0.85), DUCK, 0.0, 122, 0.03)
	PropMeshes._blob(st, Vector3(0, 2.3, -1.75), Vector3(0.45, 0.2, 0.35), BEAK, 0.0, 123, 0.05)
	for side: float in [-1.0, 1.0]:
		PropMeshes._blob(st, Vector3(side * 0.45, 2.65, -1.5), Vector3(0.12, 0.14, 0.08), EYE, 0.0, 124, 0.0)
	PropMeshes._blob(st, Vector3(0, 1.8, 1.7), Vector3(0.5, 0.4, 0.5), DUCK, 0.0, 125, 0.1)
	return st.commit()
