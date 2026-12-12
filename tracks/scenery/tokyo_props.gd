class_name TokyoProps
## The Tokyo street kit for a night race (content plan A5, Part C): narrow
## tall fronts hung with neon signs and lit windows, low shop fronts with
## lanterns and awnings, tall blocks behind, cherry trees, vending machines
## and paper-lantern posts. Built like CityProps: flat faces, sRGB vertex
## colours, UV.x = 1 on parts tinted per instance, and self-lit parts drawn
## with PropMeshes.glow (UV.y), which never change, so nothing flashes.
## Fronts face -Z, 12 m wide (narrow 6 m), 10 m deep. Invented shapes.

const WALL := Color("4a4e5e")
const WALL_DARK := Color("363948")
const WINDOW := Color("1f2430")
const WINDOW_LIT := Color("ffe2a0")
const SHUTTER := Color("8a8f9c")
const NEON: Array[Color] = [Color("ff5fa2"), Color("5fe8ff"), Color("ffe45f"), Color("8fff7a"), Color("c38bff")]
const AWNING := Color("e2533a")
const LANTERN := Color("ff9a4a")
const POLE := Color("2b2d42")
const BLOSSOM := Color("f7b7cf")
const BLOSSOM_LIGHT := Color("fcd9e6")
const BARK := Color("5b4236")
const MACHINE := Color("e9eef3")

const FACADE_DEPTH := 10.0


static func get_mesh(id: String) -> Mesh:
	match id:
		"neon_front": return neon_front(12.0, 6, 0)
		"neon_front_alt": return neon_front(12.0, 5, 2)
		"lantern_shop": return lantern_shop(12.0)
		"neon_narrow": return neon_front(6.0, 7, 4)
		"night_block": return night_block()
		"cherry_tree": return cherry_tree()
		"vending_machine": return vending_machine()
		"lantern_post": return lantern_post()
	return null


## A tall front with rows of windows (some lit), a big vertical neon sign at
## one side and a wide neon board over the ground floor.
static func neon_front(width: float, floors: int, seed_: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := FACADE_DEPTH / 2.0
	var storey := 3.2
	var top := storey * floors
	_walls(st, hw, hd, top, WALL)
	var bays := maxi(int(width / 3.0), 2)
	var bay := width / bays
	for f in range(1, floors):
		for b in bays:
			var lit := (b * 3 + f * 5 + seed_) % 4 != 0
			PropMeshes.glow = 1.0 if lit else 0.0
			PropMeshes._box(st, Vector3(-hw + bay * (b + 0.5), storey * f + 1.6, -hd - 0.04), Vector3(bay * 0.32, 0.8, 0.03), WINDOW_LIT if lit else WINDOW)
	PropMeshes.glow = 1.0
	# A vertical sign standing off the front at one side.
	var sx := (hw - 1.0) * (1.0 if seed_ % 2 == 0 else -1.0)
	PropMeshes._box(st, Vector3(sx, top * 0.55, -hd - 0.9), Vector3(0.2, top * 0.3, 0.7), NEON[seed_ % NEON.size()])
	# The board over the shop floor.
	PropMeshes._box(st, Vector3(0, storey - 0.4, -hd - 0.3), Vector3(hw - 0.5, 0.45, 0.06), NEON[(seed_ + 2) % NEON.size()])
	# A lit shop front under it.
	PropMeshes._box(st, Vector3(0, 1.3, -hd - 0.03), Vector3(hw - 0.8, 1.1, 0.03), WINDOW_LIT)
	PropMeshes.glow = 0.0
	return st.commit()


## A low two-storey shop with a tiled awning and a row of red lanterns.
static func lantern_shop(width: float) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := FACADE_DEPTH / 2.0
	_walls(st, hw, hd, 7.0, WALL_DARK)
	PropMeshes._quad(st, Vector3(-hw - 0.2, 3.6, -hd - 1.6), Vector3(hw + 0.2, 3.6, -hd - 1.6), Vector3(hw + 0.2, 4.4, -hd), Vector3(-hw - 0.2, 4.4, -hd), AWNING, Vector3(0, 1, -1), 1.0)
	PropMeshes._box(st, Vector3(0, 1.6, -hd - 0.04), Vector3(hw - 0.6, 1.3, 0.03), SHUTTER)
	PropMeshes.glow = 1.0
	var n := int(width / 2.0)
	for k in n:
		var x := -hw + (k + 0.5) * width / n
		PropMeshes._blob(st, Vector3(x, 3.1, -hd - 1.3), Vector3(0.3, 0.4, 0.3), LANTERN, 0.0, 130 + k, 0.0)
	PropMeshes._box(st, Vector3(0, 5.4, -hd - 0.04), Vector3(hw * 0.6, 0.6, 0.03), WINDOW_LIT)
	PropMeshes.glow = 0.0
	return st.commit()


## A tall dark block behind the street with scattered lit windows and a red
## light on the roof corner.
static func night_block() -> ArrayMesh:
	var st := PropMeshes._begin()
	var h := 34.0
	_walls(st, 7.0, 7.0, h, WALL_DARK)
	PropMeshes.glow = 1.0
	for f in 9:
		for b in 4:
			if (f * 7 + b * 3) % 5 == 1:
				continue
			PropMeshes._box(st, Vector3(-5.25 + b * 3.5, 3.0 + f * 3.4, -7.04), Vector3(1.0, 0.6, 0.03), WINDOW_LIT)
	PropMeshes._blob(st, Vector3(6.5, h + 0.4, -6.5), Vector3(0.3, 0.3, 0.3), Color("ff5f4a"), 0.0, 140, 0.0)
	PropMeshes.glow = 0.0
	return st.commit()


## A small cherry tree in blossom about 5 m tall.
static func cherry_tree() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.25, 0.16, 2.4, 6, BARK, 0.0)
	PropMeshes._blob(st, Vector3(0, 3.4, 0), Vector3(2.2, 1.4, 2.2), BLOSSOM, 1.0, 151, 0.2)
	PropMeshes._blob(st, Vector3(0.6, 4.3, 0.3), Vector3(1.2, 0.8, 1.2), BLOSSOM_LIGHT, 1.0, 152, 0.2)
	return st.commit()


## A drinks vending machine, lit front facing -Z.
static func vending_machine() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.95, 0), Vector3(0.55, 0.95, 0.4), MACHINE)
	PropMeshes.glow = 1.0
	PropMeshes._box(st, Vector3(0, 1.25, -0.41), Vector3(0.45, 0.5, 0.02), Color("bfe8ff"))
	PropMeshes.glow = 0.0
	for k in 4:
		PropMeshes._box(st, Vector3(-0.33 + k * 0.22, 1.25, -0.44), Vector3(0.07, 0.16, 0.02), NEON[k])
	return st.commit()


## A street post hung with a paper lantern, about 4 m tall.
static func lantern_post() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.1, 0.08, 4.0, 6, POLE, 0.0)
	PropMeshes._box(st, Vector3(0.5, 3.9, 0), Vector3(0.55, 0.05, 0.05), POLE)
	PropMeshes.glow = 1.0
	PropMeshes._blob(st, Vector3(0.95, 3.3, 0), Vector3(0.32, 0.45, 0.32), LANTERN, 0.0, 161, 0.0)
	PropMeshes.glow = 0.0
	return st.commit()


## Four walls and a flat roof, front at z = -hd.
static func _walls(st: SurfaceTool, hw: float, hd: float, top: float, color: Color) -> void:
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, hd), color)
