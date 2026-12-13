class_name UnderwaterProps
## Underwater scenery (content plan Part B): fan corals, round brain corals,
## tall kelp that sways, branching corals, giant clams, sea rocks with star
## fish, and the fish the shoals are made of (PropMeshes flock mesh). Built
## like the other prop kits: flat faces, sRGB vertex colours, UV.x = 1 on
## parts tinted per instance.

const FAN := Color("f27a6a")
const BRAIN := Color("f6b25c")
const KELP := Color("4f9a5a")
const KELP_DARK := Color("3a7a48")
const BRANCH := Color("c38de0")
const CLAM := Color("8fb0c8")
const CLAM_IN := Color("f2d8e4")
const PEARL := Color("fbf8ef")
const ROCK := Color("6a7a80")
const STAR := Color("f28c3a")
const FISH := Color("f6a03a")


static func get_mesh(id: String) -> Mesh:
	match id:
		"fan_coral": return fan_coral()
		"brain_coral": return brain_coral()
		"kelp": return kelp()
		"branch_coral": return branch_coral()
		"giant_clam": return giant_clam()
		"star_rock": return star_rock()
		"fish": return fish()
	return null


## A flat fan of coral standing up on a short stalk, about 3 m tall.
static func fan_coral() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.25, 0.15, 0.6, 5, FAN.darkened(0.3), 0.0)
	var c := Vector3(0, 0.6, 0)
	for k in 7:
		var a0 := PI * (0.12 + 0.76 * k / 7.0)
		var a1 := PI * (0.12 + 0.76 * (k + 1) / 7.0)
		var p0 := c + Vector3(cos(a0) * 1.6, sin(a0) * 2.4, 0)
		var p1 := c + Vector3(cos(a1) * 1.6, sin(a1) * 2.4, 0)
		PropMeshes._tri(st, c, p0, p1, FAN, 1.0, Vector3.FORWARD)
		PropMeshes._tri(st, c, p1, p0, FAN.darkened(0.15), 1.0, Vector3.BACK)
	return st.commit()


## A round brain coral, about 2 m across.
static func brain_coral() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.3, 0), Vector3(1.1, 0.9, 1.1), BRAIN, 1.0, 9401, 0.18, true)
	return st.commit()


## A tall strand of kelp, about 8 m, with leaves up one side; the prop
## shader's sway makes it wave.
static func kelp() -> ArrayMesh:
	var st := PropMeshes._begin()
	var prev := Vector3.ZERO
	for k in 6:
		var p := Vector3(0.3 * sin(k * 1.3), 1.4 * (k + 1), 0.2 * cos(k * 1.1))
		PropMeshes._frustum_between(st, prev, p, 0.08, 4, KELP_DARK)
		var side := Vector3(cos(k * 2.0), 0, sin(k * 2.0))
		PropMeshes._quad(st, p, p + side * 0.9 + Vector3.UP * 0.4, p + side * 1.4 + Vector3.UP * 1.2, p + Vector3.UP * 0.6, KELP, side, 1.0)
		PropMeshes._quad(st, p, p + Vector3.UP * 0.6, p + side * 1.4 + Vector3.UP * 1.2, p + side * 0.9 + Vector3.UP * 0.4, KELP_DARK, -side, 1.0)
		prev = p
	return st.commit()


## A branching coral: a few forked arms with round tips.
static func branch_coral() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 5:
		var a := TAU * k / 5.0
		var mid := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5)
		PropMeshes._frustum_between(st, Vector3.ZERO, mid, 0.14, 4, BRANCH)
		for f: float in [-0.5, 0.5]:
			var tip := mid + Vector3(cos(a + f) * 0.6, 0.9, sin(a + f) * 0.6)
			PropMeshes._frustum_between(st, mid, tip, 0.1, 4, BRANCH)
			PropMeshes._blob(st, tip, Vector3(0.18, 0.18, 0.18), BRANCH.lightened(0.2), 1.0, 9410 + k, 0.0)
	return st.commit()


## A giant clam lying open with a pearl inside, about 2 m across.
static func giant_clam() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.0, 0), Vector3(1.1, 0.6, 0.8), CLAM, 1.0, 9420, 0.1, true)
	PropMeshes._blob(st, Vector3(0, 0.5, 0), Vector3(0.9, 0.12, 0.6), CLAM_IN, 0.0, 9421, 0.0)
	var lid := Basis(Vector3.RIGHT, -0.9)
	LandmarkMeshes.box(st, Vector3(0, 0.9, 0.55), Vector3(1.0, 0.08, 0.7), CLAM, lid)
	PropMeshes._blob(st, Vector3(0, 0.75, 0), Vector3(0.22, 0.22, 0.22), PEARL, 0.0, 9422, 0.0)
	return st.commit()


## A sea rock with a five-armed star fish on its top.
static func star_rock() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.6, 0), Vector3(1.4, 0.8, 1.2), ROCK, 0.0, 9430, 0.22)
	var top := Vector3(0, 1.35, 0)
	for k in 5:
		var a := TAU * k / 5.0
		var tip := top + Vector3(cos(a) * 0.6, 0.05, sin(a) * 0.6)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.12
		PropMeshes._tri(st, top + side, top - side, tip, STAR, 0.0, Vector3.UP)
	return st.commit()


## A small round fish for the shoals: a body and a tail. UV.x is 0 on the
## body and grows to 1 along the tail, which the flock shader waggles.
static func fish() -> ArrayMesh:
	var st := PropMeshes._begin()
	var nose := Vector3(0, 0, -0.5)
	var back := Vector3(0, 0, 0.3)
	for face: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
		var x := face.x * 0.12
		PropMeshes._tri_uv(st, [nose, Vector3(x, 0.25, -0.05), back], [0.0, 0.0, 0.0], FISH, face)
		PropMeshes._tri_uv(st, [nose, back, Vector3(x, -0.25, -0.05)], [0.0, 0.0, 0.0], FISH, face)
		PropMeshes._tri_uv(st, [back, Vector3(0, 0.25, 0.65), Vector3(0, -0.25, 0.65)], [0.0, 1.0, 1.0], FISH.darkened(0.15), face)
	return st.commit()
