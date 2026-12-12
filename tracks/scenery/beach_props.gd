class_name BeachProps
## Procedural low-poly props for the Beach world (content plan Part B): palm
## trees, beach huts, umbrellas with towels, sandcastles, rocks and a
## sailing boat. Built like PropMeshes: flat faces, sRGB vertex colours, and
## UV.x = 1 on the parts prop.gdshader tints per instance (palm leaves, hut
## and umbrella stripes, towels). Colours stay clear of the player colours.

const TRUNK := Color("a47a52")
const TRUNK_RING := Color("8a6442")
const FROND := Color("4fa64a")
const FROND_LIGHT := Color("74c05a")
const COCONUT := Color("6b4a2e")
const SAND := Color("e8cf98")
const SAND_DARK := Color("d4b67a")
const WHITE := Color("f7f3ea")
const ROOF := Color("e9e1cf")
const ROCK := Color("9a9187")
const HULL := Color("f2efe6")
const HULL_TRIM := Color("2f5d73")
const SAIL := Color("fbf8ef")


static func get_mesh(id: String) -> Mesh:
	match id:
		"palm": return palm()
		"beach_hut": return beach_hut()
		"umbrella": return umbrella()
		"sandcastle": return sandcastle()
		"rock": return rock()
		"sailboat": return sailboat()
	return null


## A palm about 7 m tall with a gently curved, ringed trunk, a crown of
## drooping fronds and coconuts. Canopy radius about 3 m.
static func palm() -> ArrayMesh:
	var st := PropMeshes._begin()
	var prev := Vector3.ZERO
	var segments := 6
	for k in segments:
		var t := float(k + 1) / segments
		var p := Vector3(t * t * 1.6, t * 6.8, 0.0)
		PropMeshes._frustum_between(st, prev, p, lerpf(0.28, 0.17, t), 6, TRUNK if k % 2 == 0 else TRUNK_RING)
		prev = p
	var top := prev
	for k in 3:
		var a := TAU * k / 3.0
		PropMeshes._blob(st, top + Vector3(cos(a) * 0.3, -0.25, sin(a) * 0.3), Vector3(0.24, 0.24, 0.24), COCONUT, 0.0, 70 + k, 0.1)
	var fronds := 8
	for k in fronds:
		var a := TAU * k / fronds + 0.2
		var dir := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var length := 3.2 if k % 2 == 0 else 2.6
		var mid := top + dir * length * 0.55 + Vector3.UP * 0.45
		var tip := top + dir * length + Vector3.DOWN * 1.1
		var color := FROND if k % 2 == 0 else FROND_LIGHT
		PropMeshes._tri(st, top, mid + side * 0.7, mid - side * 0.7, color, 1.0, Vector3.UP)
		PropMeshes._tri(st, mid + side * 0.7, tip, mid - side * 0.7, color.darkened(0.08), 1.0, Vector3.UP + dir * 0.4)
		PropMeshes._tri(st, top, mid - side * 0.7, mid + side * 0.7, color.darkened(0.25), 1.0, Vector3.DOWN)
		PropMeshes._tri(st, mid - side * 0.7, tip, mid + side * 0.7, color.darkened(0.3), 1.0, Vector3.DOWN)
	return st.commit()


## A little beach hut on short stilts, 2.4 m wide, its striped front tinted per
## hut, with a pitched white roof.
static func beach_hut() -> ArrayMesh:
	var st := PropMeshes._begin()
	var w := 1.2
	var d := 1.1
	for x: float in [-w + 0.15, w - 0.15]:
		for z: float in [-d + 0.15, d - 0.15]:
			PropMeshes._box(st, Vector3(x, 0.2, z), Vector3(0.08, 0.2, 0.08), TRUNK_RING)
	PropMeshes._box(st, Vector3(0, 0.45, 0), Vector3(w + 0.1, 0.05, d + 0.3), TRUNK)
	# Walls in vertical stripes: tinted and white.
	var stripes := 6
	for k in stripes:
		var x0 := lerpf(-w, w, float(k) / stripes)
		var x1 := lerpf(-w, w, float(k + 1) / stripes)
		var color := Color.WHITE if k % 2 == 0 else WHITE
		var tint := 1.0 if k % 2 == 0 else 0.0
		for z: float in [-d, d]:
			var out := Vector3(0, 0, signf(z))
			PropMeshes._quad(st, Vector3(x0, 0.5, z), Vector3(x1, 0.5, z), Vector3(x1, 2.3, z), Vector3(x0, 2.3, z), color, out, tint)
	for x: float in [-w, w]:
		PropMeshes._quad(st, Vector3(x, 0.5, -d), Vector3(x, 0.5, d), Vector3(x, 2.3, d), Vector3(x, 2.3, -d), Color.WHITE, Vector3(signf(x), 0, 0), 1.0)
		# Gable ends.
		PropMeshes._tri(st, Vector3(x, 2.3, -d), Vector3(x, 2.3, d), Vector3(x, 3.0, 0), WHITE, 0.0, Vector3(signf(x), 0, 0))
	PropMeshes._quad(st, Vector3(-w - 0.2, 2.2, -d - 0.25), Vector3(w + 0.2, 2.2, -d - 0.25), Vector3(w + 0.2, 3.05, 0), Vector3(-w - 0.2, 3.05, 0), ROOF, Vector3(0, 1, -1))
	PropMeshes._quad(st, Vector3(-w - 0.2, 2.2, d + 0.25), Vector3(w + 0.2, 2.2, d + 0.25), Vector3(w + 0.2, 3.05, 0), Vector3(-w - 0.2, 3.05, 0), ROOF, Vector3(0, 1, 1))
	# A dark door on the front.
	PropMeshes._box(st, Vector3(0, 1.3, -d - 0.02), Vector3(0.35, 0.75, 0.02), HULL_TRIM)
	return st.commit()


## A beach umbrella with a tinted striped canopy over a tinted towel.
static func umbrella() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum_between(st, Vector3.ZERO, Vector3(0, 2.3, 0), 0.04, 4, WHITE)
	var sides := 8
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := Vector3(cos(a0) * 1.4, 1.95, sin(a0) * 1.4)
		var p1 := Vector3(cos(a1) * 1.4, 1.95, sin(a1) * 1.4)
		var color := Color.WHITE if k % 2 == 0 else WHITE
		var tint := 1.0 if k % 2 == 0 else 0.0
		PropMeshes._tri(st, Vector3(0, 2.4, 0), p0, p1, color, tint, Vector3.UP)
		PropMeshes._tri(st, Vector3(0, 2.4, 0), p1, p0, color.darkened(0.3), tint, Vector3.DOWN)
	PropMeshes._quad(st, Vector3(0.3, 0.03, -0.5), Vector3(1.3, 0.03, -0.5), Vector3(1.3, 0.03, 1.4), Vector3(0.3, 0.03, 1.4), Color.WHITE, Vector3.UP, 1.0)
	return st.commit()


## A sandcastle about 1.2 m tall: a keep, four little towers with flags.
static func sandcastle() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 1.3, 1.1, 0.5, 8, SAND_DARK, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.5, 0), 0.75, 0.65, 0.5, 8, SAND, 0.0)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var at := Vector3(cos(a) * 0.95, 0.5, sin(a) * 0.95)
		PropMeshes._frustum(st, at, 0.28, 0.24, 0.5, 6, SAND, 0.0)
		PropMeshes._frustum(st, at + Vector3(0, 0.5, 0), 0.27, 0.0, 0.25, 6, SAND_DARK, 0.0)
	PropMeshes._frustum_between(st, Vector3(0, 1.0, 0), Vector3(0, 1.6, 0), 0.02, 3, WHITE)
	PropMeshes._tri(st, Vector3(0, 1.6, 0), Vector3(0, 1.4, 0), Vector3(0.35, 1.5, 0), Color.WHITE, 1.0, Vector3(0, 0, 1))
	PropMeshes._tri(st, Vector3(0, 1.6, 0), Vector3(0.35, 1.5, 0), Vector3(0, 1.4, 0), Color.WHITE, 1.0, Vector3(0, 0, -1))
	return st.commit()


static func rock() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.35, 0), Vector3(1.3, 0.9, 1.1), ROCK, 1.0, 41, 0.3)
	PropMeshes._blob(st, Vector3(0.9, 0.2, 0.5), Vector3(0.7, 0.5, 0.6), ROCK.darkened(0.1), 1.0, 42, 0.3)
	return st.commit()


## A small sailing boat about 6 m long, bow toward +X, for the sea.
static func sailboat() -> ArrayMesh:
	var st := PropMeshes._begin()
	var hull: Array[Vector3] = [Vector3(-2.6, 0.2, -0.9), Vector3(2.2, 0.2, -0.8), Vector3(3.2, 0.5, 0.0), Vector3(2.2, 0.2, 0.8), Vector3(-2.6, 0.2, 0.9)]
	var keel := Vector3(0.0, -0.6, 0.0)
	for k in hull.size():
		var a := hull[k]
		var b := hull[(k + 1) % hull.size()]
		PropMeshes._tri(st, a, b, keel, HULL_TRIM, 0.0, (a + b) * 0.5 - keel)
		PropMeshes._tri(st, a + Vector3.UP * 0.5, b + Vector3.UP * 0.5, a, HULL, 0.0, Vector3(a.x + b.x, 0, a.z + b.z))
		PropMeshes._tri(st, b + Vector3.UP * 0.5, b, a, HULL, 0.0, Vector3(a.x + b.x, 0, a.z + b.z))
	PropMeshes._quad(st, Vector3(-2.6, 0.7, -0.9), Vector3(2.2, 0.7, -0.8), Vector3(2.2, 0.7, 0.8), Vector3(-2.6, 0.7, 0.9), TRUNK, Vector3.UP)
	PropMeshes._frustum_between(st, Vector3(0.3, 0.7, 0), Vector3(0.3, 7.5, 0), 0.07, 4, WHITE)
	PropMeshes._tri(st, Vector3(0.1, 1.4, 0), Vector3(0.1, 7.2, 0), Vector3(-2.4, 1.4, 0), SAIL, 0.0, Vector3(0, 0, 1))
	PropMeshes._tri(st, Vector3(0.1, 1.4, 0), Vector3(-2.4, 1.4, 0), Vector3(0.1, 7.2, 0), SAIL.darkened(0.1), 0.0, Vector3(0, 0, -1))
	PropMeshes._tri(st, Vector3(0.5, 1.2, 0), Vector3(0.5, 6.6, 0), Vector3(3.0, 0.9, 0), Color("f2a65a"), 0.0, Vector3(0, 0, 1))
	PropMeshes._tri(st, Vector3(0.5, 1.2, 0), Vector3(3.0, 0.9, 0), Vector3(0.5, 6.6, 0), Color("f2a65a").darkened(0.1), 0.0, Vector3(0, 0, -1))
	return st.commit()
