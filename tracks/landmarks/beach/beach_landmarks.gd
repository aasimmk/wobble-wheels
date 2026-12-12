class_name BeachLandmarks
## The Beach world's set pieces (content plan Part B): a striped lighthouse on
## a rocky point and a wooden pier running out to sea. Built in code with
## PropMeshes helpers; see LandmarkMeshes for what each returns.

const ROCK := Color("9a9187")
const ROCK_DARK := Color("7d756c")
const STRIPE_RED := Color("e05a47")
const STRIPE_WHITE := Color("f7f3ea")
const LANTERN := Color("fff1b8")
const CAP := Color("2f5d73")
const WOOD := Color("b08158")
const WOOD_DARK := Color("85603f")
const PLANK := Color("d2a77a")
const HUT_BLUE := Color("5fa8d3")


## The hero landmark: a red-and-white lighthouse about 26 m tall on a pile of
## rocks, with a keeper's cottage. Its far LOD drops the rocks and rails.
static func lighthouse(size: float) -> Dictionary:
	var st := PropMeshes._begin()
	var s := size
	for k in 7:
		var a := TAU * k / 7.0
		var r := 4.6 if k % 2 else 3.4
		PropMeshes._blob(st, Vector3(cos(a) * r, 0.6, sin(a) * r) * s, Vector3(2.6, 1.8, 2.4) * s,
			ROCK if k % 3 else ROCK_DARK, 0.0, 900 + k, 0.25)
	PropMeshes._frustum(st, Vector3(0, 0, 0) * s, 3.6 * s, 3.4 * s, 2.4 * s, 12, ROCK_DARK, 0.0)
	_tower(st, s, 14, true)
	# Keeper's cottage beside the tower.
	PropMeshes._box(st, Vector3(5.2, 1.6, 2.0) * s, Vector3(2.4, 1.6, 2.0) * s, STRIPE_WHITE)
	PropMeshes._quad(st, Vector3(2.6, 3.2, -0.2) * s, Vector3(7.8, 3.2, -0.2) * s, Vector3(7.8, 4.8, 2.0) * s, Vector3(2.6, 4.8, 2.0) * s, CAP, Vector3(0, 1, -1))
	PropMeshes._quad(st, Vector3(2.6, 3.2, 4.2) * s, Vector3(7.8, 3.2, 4.2) * s, Vector3(7.8, 4.8, 2.0) * s, Vector3(2.6, 4.8, 2.0) * s, CAP, Vector3(0, 1, 1))
	PropMeshes._box(st, Vector3(5.2, 1.0, -0.05) * s, Vector3(0.5, 1.0, 0.05) * s, HUT_BLUE)
	var far := PropMeshes._begin()
	PropMeshes._frustum(far, Vector3.ZERO, 4.0 * s, 3.2 * s, 2.4 * s, 6, ROCK_DARK, 0.0)
	_tower(far, s, 6, false)
	var pads: Array[Vector3] = [Vector3(0, 0, 7.5 * s), Vector3(5.2 * s, 2.0 * s, 3.4 * s)]
	return {"rank": Landmark.Rank.HERO, "near": st.commit(), "far": far.commit(), "footprints": pads}


## Striped tower, gallery and lantern room. `sides` sets the roundness.
static func _tower(st: SurfaceTool, s: float, sides: int, detail: bool) -> void:
	var base := 2.4
	var bands := 6
	var height := 18.0
	for k in bands:
		var y0 := base + height * k / bands
		var r0 := lerpf(2.9, 1.9, float(k) / bands)
		var r1 := lerpf(2.9, 1.9, float(k + 1) / bands)
		PropMeshes._frustum(st, Vector3(0, y0, 0) * s, r0 * s, r1 * s, height / bands * s, sides,
			STRIPE_RED if k % 2 == 0 else STRIPE_WHITE, 0.0)
	var top := base + height
	# Gallery deck, railing posts and the glowing lantern room.
	PropMeshes._frustum(st, Vector3(0, top, 0) * s, 2.8 * s, 2.8 * s, 0.4 * s, sides, CAP, 0.0)
	if detail:
		for k in 12:
			var a := TAU * k / 12.0
			LandmarkMeshes.strut(st, Vector3(cos(a) * 2.6, top + 0.4, sin(a) * 2.6) * s,
				Vector3(cos(a) * 2.6, top + 1.4, sin(a) * 2.6) * s, 0.05 * s, CAP)
	PropMeshes._frustum(st, Vector3(0, top + 0.4, 0) * s, 1.5 * s, 1.5 * s, 2.2 * s, sides, LANTERN, 0.0)
	PropMeshes._frustum(st, Vector3(0, top + 2.6, 0) * s, 1.9 * s, 0.25 * s, 1.8 * s, sides, CAP, 0.0)
	PropMeshes._frustum(st, Vector3(0, top + 4.4, 0) * s, 0.2 * s, 0.0, 0.9 * s, 4, CAP, 0.0)


## A wooden pier 72 m long and 5 m wide on posts, with lamp posts and a
## little ice-cream hut at the far end. Runs from its origin out along +Z.
static func pier(size: float) -> Dictionary:
	var st := PropMeshes._begin()
	var s := size
	var length := 72.0
	var deck := 1.6
	PropMeshes._box(st, Vector3(0, deck, length / 2.0) * s, Vector3(2.5, 0.2, length / 2.0) * s, PLANK)
	# Plank seams as thin darker strips across the deck.
	for k in 18:
		var z := 2.0 + k * 4.0
		PropMeshes._box(st, Vector3(0, deck + 0.21, z) * s, Vector3(2.5, 0.01, 0.06) * s, WOOD)
	for k in 13:
		var z := k * 6.0
		for x: float in [-2.2, 2.2]:
			PropMeshes._box(st, Vector3(x, (deck - 2.0) / 2.0, z) * s, Vector3(0.18, (deck + 2.0) / 2.0, 0.18) * s, WOOD_DARK)
	for x: float in [-2.45, 2.45]:
		PropMeshes._box(st, Vector3(x, deck + 1.05, length / 2.0) * s, Vector3(0.06, 0.06, length / 2.0) * s, STRIPE_WHITE)
		for k in 10:
			var z := k * 8.0
			PropMeshes._box(st, Vector3(x, deck + 0.6, z) * s, Vector3(0.06, 0.45, 0.06) * s, STRIPE_WHITE)
	# The hut at the end, striped like a sweet wrapper.
	var hut := Vector3(0, deck + 0.2, length - 3.5)
	for k in 4:
		PropMeshes._box(st, (hut + Vector3(-1.5 + k * 1.0 - 0.0, 1.3, 0)) * s, Vector3(0.5, 1.3, 1.8) * s,
			HUT_BLUE if k % 2 == 0 else STRIPE_WHITE)
	PropMeshes._frustum(st, (hut + Vector3(0, 2.6, 0)) * s, 2.9 * s, 0.2 * s, 1.4 * s, 4, STRIPE_RED, 0.0)
	var pads: Array[Vector3] = []
	for k in 13:
		pads.append(Vector3(0, k * 6.0 * s, 3.5 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": pads}
