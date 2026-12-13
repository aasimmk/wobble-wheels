class_name CandyProps
## Procedural low-poly props for the Candy Land world (content plan Part B):
## swirl lollipop trees, gumdrops, striped candy canes and cupcakes. Built
## like PropMeshes: flat faces, sRGB vertex colours, UV.x = 1 on the parts
## prop.gdshader tints per instance, so each lollipop or gumdrop gets its
## own colour. Colours stay pastel, clear of the player colours.

const STICK := Color("f6efe4")
const CANDY := Color("f7a8c8")
const CANDY_LIGHT := Color("fde3ef")
const CANE_RED := Color("e8574a")
const CANE_WHITE := Color("fbf6f0")
const CAKE := Color("d9a066")
const CAKE_DARK := Color("b98245")
const ICING := Color("fbe6f0")
const CHERRY := Color("d43a4a")


static func get_mesh(id: String) -> Mesh:
	match id:
		"lollipop_tree": return lollipop_tree()
		"gumdrop": return gumdrop()
		"candy_cane": return candy_cane()
		"cupcake": return cupcake()
	return null


## A lollipop "tree" about 6 m tall: a white stick and a flat swirl disc.
static func lollipop_tree() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.16, 0.14, 4.2, 6, STICK, 0.0)
	var centre := Vector3(0, 5.0, 0)
	var rings := 4
	for r in rings:
		var r0 := 1.6 * r / rings
		var r1 := 1.6 * (r + 1) / rings
		var c := CANDY if r % 2 == 0 else CANDY_LIGHT
		for k in 14:
			var a0 := TAU * k / 14.0 + r * 0.4
			var a1 := TAU * (k + 1) / 14.0 + r * 0.4
			var p := [Vector3(cos(a0) * r0, sin(a0) * r0, 0), Vector3(cos(a1) * r0, sin(a1) * r0, 0),
				Vector3(cos(a1) * r1, sin(a1) * r1, 0), Vector3(cos(a0) * r1, sin(a0) * r1, 0)]
			for side: float in [-1.0, 1.0]:
				var z := Vector3(0, 0, side * 0.2)
				PropMeshes._quad(st, centre + p[0] + z, centre + p[1] + z, centre + p[2] + z, centre + p[3] + z, c, Vector3(0, 0, side), 1.0)
	for k in 14:
		var a0 := TAU * k / 14.0
		var a1 := TAU * (k + 1) / 14.0
		var d0 := Vector3(cos(a0), sin(a0), 0) * 1.6
		var d1 := Vector3(cos(a1), sin(a1), 0) * 1.6
		PropMeshes._quad(st, centre + d0 + Vector3(0, 0, -0.2), centre + d1 + Vector3(0, 0, -0.2), centre + d1 + Vector3(0, 0, 0.2), centre + d0 + Vector3(0, 0, 0.2), CANDY_LIGHT, d0 + d1, 1.0)
	return st.commit()


## A glossy gumdrop about 1.6 m tall, sugar-dusted on top.
static func gumdrop() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 1.0, 0.75, 0.9, 10, CANDY, 1.0)
	PropMeshes._blob(st, Vector3(0, 0.9, 0), Vector3(0.75, 0.7, 0.75), CANDY, 1.0, 81, 0.03, true)
	return st.commit()


## A red and white striped candy cane about 4 m tall with a hooked top.
static func candy_cane() -> ArrayMesh:
	var st := PropMeshes._begin()
	var bands := 8
	for k in bands:
		PropMeshes._frustum(st, Vector3(0, 3.0 * k / bands, 0), 0.22, 0.22, 3.0 / bands, 8, CANE_RED if k % 2 == 0 else CANE_WHITE, 0.0)
	var prev := Vector3(0, 3.0, 0)
	for k in 6:
		var a := PI * (k + 1) / 6.0
		var p := Vector3(0.7 - cos(a) * 0.7, 3.0 + sin(a) * 0.7, 0)
		PropMeshes._frustum_between(st, prev, p, 0.22, 8, CANE_RED if k % 2 else CANE_WHITE)
		prev = p
	return st.commit()


## A cupcake about 2 m tall: ridged case, a swirl of icing, a cherry.
static func cupcake() -> ArrayMesh:
	var st := PropMeshes._begin()
	for k in 12:
		var a0 := TAU * k / 12.0
		var a1 := TAU * (k + 1) / 12.0
		var b0 := Vector3(cos(a0), 0, sin(a0))
		var b1 := Vector3(cos(a1), 0, sin(a1))
		PropMeshes._quad(st, b0 * 0.8, b1 * 0.8, b1 * 1.05 + Vector3(0, 0.9, 0), b0 * 1.05 + Vector3(0, 0.9, 0), CAKE if k % 2 else CAKE_DARK, b0 + b1)
	PropMeshes._blob(st, Vector3(0, 1.0, 0), Vector3(1.1, 0.45, 1.1), ICING, 1.0, 91, 0.08)
	PropMeshes._blob(st, Vector3(0, 1.45, 0), Vector3(0.75, 0.35, 0.75), ICING, 1.0, 92, 0.08)
	PropMeshes._blob(st, Vector3(0, 1.85, 0), Vector3(0.22, 0.22, 0.22), CHERRY, 0.0, 93, 0.05)
	return st.commit()
