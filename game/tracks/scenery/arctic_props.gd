class_name ArcticProps
## Procedural low-poly props for the Arctic world (content plan Part B):
## snow-capped pines, igloos, a huddle of penguins, a polar bear, ice blocks
## and a snowman. Built like PropMeshes: flat faces, sRGB vertex colours, and
## UV.x = 1 on the parts prop.gdshader tints per instance (pine needles,
## the snowman's scarf). Colours stay clear of the player colours.

const SNOW := Color("f4f8fc")
const SNOW_SHADE := Color("dde8f2")
const ICE := Color("bfe3f2")
const ICE_DEEP := Color("8fcbe6")
const PINE := Color("2f6b55")
const PINE_LIGHT := Color("3f8466")
const BARK := Color("6f4a2f")
const PENGUIN := Color("2b2f3a")
const BEAK := Color("f4a261")
const BEAR := Color("f2efe6")
const BEAR_SHADE := Color("d9d3c4")
const COAL := Color("2b2d42")


static func get_mesh(id: String) -> Mesh:
	match id:
		"snow_pine": return snow_pine()
		"igloo": return igloo()
		"penguins": return penguins()
		"polar_bear": return polar_bear()
		"ice_block": return ice_block()
		"snowman": return snowman()
	return null


## A pine about 7.5 m tall with snow lying on each tier. Radius about 2.2 m.
static func snow_pine() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.3, 0.22, 1.4, 6, BARK, 0.0)
	var tiers := [[1.0, 2.2, 3.0], [2.7, 1.7, 2.7], [4.3, 1.2, 2.6]]
	for k in tiers.size():
		var t: Array = tiers[k]
		var y: float = t[0]
		var r: float = t[1]
		var h: float = t[2]
		PropMeshes._frustum(st, Vector3(0, y, 0), r, 0.12 if k < 2 else 0.0, h, 7, PINE if k % 2 == 0 else PINE_LIGHT, 1.0)
		# A snow cap over the upper part of each tier.
		PropMeshes._frustum(st, Vector3(0, y + h * 0.45, 0), r * 0.58, 0.0, h * 0.58, 7, SNOW, 0.0)
	return st.commit()


## A snow-block igloo 4.4 m across with an entrance tunnel toward -Z.
static func igloo() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0, 0), Vector3(2.2, 2.0, 2.2), SNOW, 0.0, 3, 0.0, true)
	# Block joints as faint rings.
	for y: float in [0.5, 1.0, 1.45]:
		var r := 2.2 * sqrt(maxf(1.0 - pow(y / 2.0, 2.0), 0.0))
		PropMeshes._frustum(st, Vector3(0, y, 0), r + 0.02, r + 0.02, 0.05, 12, SNOW_SHADE, 0.0)
	PropMeshes._box(st, Vector3(0, 0.6, -2.2), Vector3(0.7, 0.6, 0.6), SNOW)
	PropMeshes._box(st, Vector3(0, 0.5, -2.81), Vector3(0.42, 0.45, 0.02), ICE_DEEP.darkened(0.45))
	return st.commit()


## Three penguins standing together, the tallest about 1.1 m.
static func penguins() -> ArrayMesh:
	var st := PropMeshes._begin()
	var spots := [Vector3(0, 0, 0), Vector3(0.8, 0, 0.3), Vector3(-0.6, 0, 0.5)]
	var sizes := [1.0, 0.85, 0.7]
	for k in spots.size():
		var p: Vector3 = spots[k]
		var s: float = sizes[k]
		PropMeshes._blob(st, p + Vector3(0, 0.45, 0) * s, Vector3(0.3, 0.48, 0.28) * s, PENGUIN, 0.0, 20 + k, 0.05)
		PropMeshes._blob(st, p + Vector3(0, 0.42, -0.12) * s, Vector3(0.22, 0.36, 0.18) * s, SNOW, 0.0, 30 + k, 0.05)
		PropMeshes._blob(st, p + Vector3(0, 0.98, 0) * s, Vector3(0.19, 0.18, 0.19) * s, PENGUIN, 0.0, 40 + k, 0.05)
		PropMeshes._frustum_between(st, p + Vector3(0, 0.98, -0.16) * s, p + Vector3(0, 0.95, -0.32) * s, 0.05 * s, 3, BEAK)
		for side: float in [-1.0, 1.0]:
			PropMeshes._blob(st, p + Vector3(side * 0.09, 1.02, -0.15) * s, Vector3(0.035, 0.035, 0.02) * s, SNOW, 0.0, 50, 0.0)
			PropMeshes._box(st, p + Vector3(side * 0.12, 0.03, -0.08) * s, Vector3(0.08, 0.03, 0.12) * s, BEAK)
			LandmarkMeshes.box(st, p + Vector3(side * 0.3, 0.5, 0) * s, Vector3(0.04, 0.26, 0.12) * s, PENGUIN, Basis(Vector3.BACK, side * 0.35))
	return st.commit()


## A friendly polar bear on all fours, about 2.4 m long, facing -Z.
static func polar_bear() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 1.0, 0.2), Vector3(0.75, 0.6, 1.1), BEAR, 0.0, 61, 0.08)
	PropMeshes._blob(st, Vector3(0, 1.15, -0.95), Vector3(0.42, 0.4, 0.45), BEAR, 0.0, 62, 0.06)
	PropMeshes._blob(st, Vector3(0, 1.05, -1.35), Vector3(0.2, 0.18, 0.22), BEAR_SHADE, 0.0, 63, 0.05)
	PropMeshes._blob(st, Vector3(0, 1.1, -1.56), Vector3(0.07, 0.06, 0.05), COAL, 0.0, 64, 0.0)
	for side: float in [-1.0, 1.0]:
		PropMeshes._blob(st, Vector3(side * 0.2, 1.38, -1.15), Vector3(0.05, 0.05, 0.03), COAL, 0.0, 65, 0.0)
		PropMeshes._blob(st, Vector3(side * 0.26, 1.5, -0.88), Vector3(0.1, 0.1, 0.06), BEAR_SHADE, 0.0, 66, 0.0)
		for z: float in [-0.55, 0.85]:
			PropMeshes._frustum(st, Vector3(side * 0.42, 0, z), 0.24, 0.22, 0.85, 6, BEAR, 0.0)
	return st.commit()


## A stack of pale blue ice blocks, about 1.6 m tall.
static func ice_block() -> ArrayMesh:
	var st := PropMeshes._begin()
	LandmarkMeshes.box(st, Vector3(0, 0.5, 0), Vector3(0.9, 0.5, 0.7), ICE, Basis(Vector3.UP, 0.3))
	LandmarkMeshes.box(st, Vector3(0.3, 1.25, 0.1), Vector3(0.55, 0.35, 0.5), ICE_DEEP, Basis(Vector3.UP, -0.2))
	LandmarkMeshes.box(st, Vector3(-1.1, 0.3, 0.6), Vector3(0.4, 0.3, 0.4), ICE, Basis(Vector3.UP, 0.8))
	return st.commit()


## A snowman about 2 m tall with a tinted scarf, coal buttons and a carrot nose.
static func snowman() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._blob(st, Vector3(0, 0.55, 0), Vector3(0.7, 0.6, 0.7), SNOW, 0.0, 71, 0.04)
	PropMeshes._blob(st, Vector3(0, 1.35, 0), Vector3(0.5, 0.45, 0.5), SNOW, 0.0, 72, 0.04)
	PropMeshes._blob(st, Vector3(0, 1.95, 0), Vector3(0.35, 0.34, 0.35), SNOW, 0.0, 73, 0.04)
	PropMeshes._frustum(st, Vector3(0, 1.68, 0), 0.4, 0.38, 0.14, 10, Color.WHITE, 1.0)
	PropMeshes._box(st, Vector3(0.22, 1.45, -0.35), Vector3(0.1, 0.25, 0.04), Color.WHITE)
	PropMeshes._frustum_between(st, Vector3(0, 1.97, -0.32), Vector3(0, 1.95, -0.62), 0.06, 4, BEAK)
	for side: float in [-1.0, 1.0]:
		PropMeshes._blob(st, Vector3(side * 0.12, 2.06, -0.3), Vector3(0.04, 0.04, 0.03), COAL, 0.0, 74, 0.0)
		PropMeshes._frustum_between(st, Vector3(side * 0.45, 1.4, 0), Vector3(side * 1.0, 1.75, 0), 0.03, 3, BARK)
	for y: float in [0.75, 1.05, 1.35]:
		PropMeshes._blob(st, Vector3(0, y, -0.52 + absf(y - 1.05) * 0.15), Vector3(0.05, 0.05, 0.03), COAL, 0.0, 75, 0.0)
	var mesh := st.commit()
	return CityProps._tint_white(mesh)
