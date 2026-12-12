class_name CityProps
## The street-circuit kit for city tracks (content plan A5), Paris style:
## facade modules that PropScatter lines up along the road in frontage mode,
## plainer blocks for the streets behind them, and street furniture (lamp
## posts, cafe tables, a newspaper kiosk, a metro sign, parked cars, plane
## trees in grates). Built like PropMeshes: flat faces, sRGB vertex colours,
## and UV.x = 1 on the parts prop.gdshader tints per instance (awnings,
## shutters, wall colour of the back blocks, parasols, car paint).
##
## Facades are 12 m wide (the narrow one 6 m) and 10 m deep, centred on the
## origin with the street front facing -Z, so frontage mode turns -Z to the road.

const STONE := Color("efe4cc")
const STONE_SHADE := Color("dccfb2")
const BASE_STONE := Color("cdbf9f")
const WINDOW := Color("3b4a5a")
const WINDOW_FRAME := Color("f7f2e6")
const IRON := Color("2f3640")
const ROOF := Color("7d8b99")
const ROOF_DARK := Color("67737f")
const CHIMNEY := Color("c0785a")
const GLASS := Color("4a6378")
const AWNING := Color("ffffff")
const GREEN := Color("2f6b4f")
const GOLD := Color("e2b04a")
const LAMP := Color("fff1b8")
const TYRE := Color("2b2d42")

const FACADE_DEPTH := 10.0


static func get_mesh(id: String) -> Mesh:
	match id:
		"facade_a": return facade(12.0, 5, 4, 0)
		"facade_b": return facade(12.0, 4, 3, 1)
		"facade_c": return facade(12.0, 6, 4, 2)
		"facade_narrow": return facade(6.0, 5, 2, 3)
		"city_block": return city_block()
		"street_lamp": return street_lamp()
		"cafe": return cafe()
		"kiosk": return kiosk()
		"metro_sign": return metro_sign()
		"parked_car": return parked_car()
		"plane_tree": return plane_tree()
	return null


## A stone apartment front: a shop floor with tinted awnings, `floors` storeys
## of tall windows with tinted shutters and iron balconies, and a grey
## mansard roof with dormers and chimney pots. `style` varies the details.
static func facade(width: float, floors: int, bays: int, style: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := width / 2.0
	var hd := FACADE_DEPTH / 2.0
	var shop := 4.2
	var storey := 3.1
	var top := shop + storey * (floors - 1)
	var wall := STONE if style % 2 == 0 else STONE_SHADE
	PropMeshes._box(st, Vector3(0, shop / 2.0, 0), Vector3(hw, shop / 2.0, hd), BASE_STONE)
	PropMeshes._box(st, Vector3(0, (shop + top) / 2.0, 0), Vector3(hw, (top - shop) / 2.0, hd), wall)
	# A cornice line above the shop floor and under the roof.
	PropMeshes._box(st, Vector3(0, shop, -hd - 0.15), Vector3(hw, 0.18, 0.2), STONE_SHADE.darkened(0.05))
	PropMeshes._box(st, Vector3(0, top, -hd - 0.2), Vector3(hw + 0.1, 0.22, 0.25), STONE_SHADE.darkened(0.08))
	var bay := width / bays
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		# Shop window and its tinted awning.
		PropMeshes._box(st, Vector3(x, 1.75, -hd - 0.03), Vector3(bay * 0.36, 1.35, 0.04), GLASS)
		PropMeshes._quad(st, Vector3(x - bay * 0.42, 3.55, -hd), Vector3(x + bay * 0.42, 3.55, -hd),
			Vector3(x + bay * 0.42, 3.0, -hd - 1.1), Vector3(x - bay * 0.42, 3.0, -hd - 1.1), AWNING, Vector3(0, 1, -0.6), 1.0)
		PropMeshes._quad(st, Vector3(x - bay * 0.42, 3.0, -hd - 1.1), Vector3(x + bay * 0.42, 3.0, -hd - 1.1),
			Vector3(x + bay * 0.42, 2.75, -hd - 1.1), Vector3(x - bay * 0.42, 2.75, -hd - 1.1), AWNING.darkened(0.1), Vector3(0, 0, -1), 1.0)
		for f in range(1, floors):
			var y := shop + storey * (f - 1) + storey * 0.48
			var wh := 0.95 if f < floors - 1 or style == 1 else 0.8
			PropMeshes._box(st, Vector3(x, y, -hd - 0.02), Vector3(bay * 0.2 + 0.08, wh + 0.08, 0.03), WINDOW_FRAME)
			PropMeshes._box(st, Vector3(x, y, -hd - 0.05), Vector3(bay * 0.2, wh, 0.03), WINDOW)
			# Tinted shutters either side of the window on some styles.
			if style != 2:
				for side: float in [-1.0, 1.0]:
					PropMeshes._quad(st, Vector3(x + side * (bay * 0.2 + 0.1), y - wh, -hd - 0.06),
						Vector3(x + side * (bay * 0.2 + 0.45), y - wh, -hd - 0.06),
						Vector3(x + side * (bay * 0.2 + 0.45), y + wh, -hd - 0.06),
						Vector3(x + side * (bay * 0.2 + 0.1), y + wh, -hd - 0.06), Color("dfe8e4"), Vector3(0, 0, -1), 1.0)
	# Side windows, so corners read as buildings from any angle.
	for side: float in [-1.0, 1.0]:
		for f in range(1, floors):
			var y := shop + storey * (f - 1) + storey * 0.48
			PropMeshes._box(st, Vector3(side * (hw + 0.02), y, -hd + 2.5), Vector3(0.03, 0.85, 0.5), WINDOW)
	# Iron balconies: a long one on the second floor and on the top floor.
	for f: int in [1, floors - 1]:
		var y := shop + storey * (f - 1) + 0.15
		PropMeshes._box(st, Vector3(0, y, -hd - 0.45), Vector3(hw - 0.2, 0.06, 0.45), STONE_SHADE.darkened(0.1))
		PropMeshes._box(st, Vector3(0, y + 0.55, -hd - 0.88), Vector3(hw - 0.2, 0.5, 0.025), IRON)
	# Mansard roof: steep lower slope, flat top, dormers and chimneys.
	var roof_h := 3.2
	PropMeshes._quad(st, Vector3(-hw, top + 0.2, -hd - 0.1), Vector3(hw, top + 0.2, -hd - 0.1),
		Vector3(hw - 0.2, top + roof_h, -hd + 1.4), Vector3(-hw + 0.2, top + roof_h, -hd + 1.4), ROOF, Vector3(0, 0.4, -1))
	PropMeshes._quad(st, Vector3(-hw, top + 0.2, hd + 0.1), Vector3(hw, top + 0.2, hd + 0.1),
		Vector3(hw - 0.2, top + roof_h, hd - 1.4), Vector3(-hw + 0.2, top + roof_h, hd - 1.4), ROOF, Vector3(0, 0.4, 1))
	for side: float in [-1.0, 1.0]:
		PropMeshes._quad(st, Vector3(side * hw, top + 0.2, -hd - 0.1), Vector3(side * hw, top + 0.2, hd + 0.1),
			Vector3(side * (hw - 0.2), top + roof_h, hd - 1.4), Vector3(side * (hw - 0.2), top + roof_h, -hd + 1.4), ROOF_DARK, Vector3(side, 0.3, 0))
	PropMeshes._quad(st, Vector3(-hw + 0.2, top + roof_h, -hd + 1.4), Vector3(hw - 0.2, top + roof_h, -hd + 1.4),
		Vector3(hw - 0.2, top + roof_h, hd - 1.4), Vector3(-hw + 0.2, top + roof_h, hd - 1.4), ROOF_DARK, Vector3.UP)
	for b in bays:
		var x := -hw + bay * (b + 0.5)
		PropMeshes._box(st, Vector3(x, top + 1.5, -hd + 0.55), Vector3(0.5, 0.75, 0.5), STONE)
		PropMeshes._box(st, Vector3(x, top + 1.45, -hd + 0.03), Vector3(0.3, 0.5, 0.03), WINDOW)
		PropMeshes._frustum(st, Vector3(x, top + 2.25, -hd + 0.55), 0.62, 0.0, 0.5, 4, ROOF_DARK, 0.0)
	for x: float in [-hw * 0.55, hw * 0.45]:
		PropMeshes._box(st, Vector3(x, top + roof_h + 0.7, 1.0), Vector3(0.45, 0.7, 0.3), CHIMNEY)
	return st.commit()


## A plainer block for the streets behind the frontage: walls tinted per
## instance, rows of windows on every side, a flat or pitched grey roof.
static func city_block() -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := 7.0
	var hd := 6.0
	var h := 15.0
	# Walls carry UV.x = 1 so each block takes its own tint.
	for face in 4:
		var n := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][face] as Vector3
		var along := Vector3(-n.z, 0, n.x)
		var half_along := hw if face % 2 == 0 else hd
		var half_out := hd if face % 2 == 0 else hw
		var c := n * half_out
		PropMeshes._quad(st, c - along * half_along, c + along * half_along, c + along * half_along + Vector3.UP * h,
			c - along * half_along + Vector3.UP * h, Color.WHITE, n, 1.0)
		var cols := 4 if face % 2 == 0 else 3
		for row in 4:
			for col in cols:
				var x := lerpf(-half_along, half_along, (col + 0.5) / cols)
				var y := 3.0 + row * 3.1
				var p := c + n * 0.03 + along * x + Vector3.UP * y
				PropMeshes._quad(st, p - along * 0.55 - Vector3.UP * 0.8, p + along * 0.55 - Vector3.UP * 0.8,
					p + along * 0.55 + Vector3.UP * 0.8, p - along * 0.55 + Vector3.UP * 0.8, WINDOW, n)
	PropMeshes._frustum(st, Vector3(0, h, 0), 9.0, 4.5, 2.6, 4, ROOF, 0.0)
	return st.commit()


## A cast-iron street lamp about 4.6 m tall with a lantern.
static func street_lamp() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 0.22, 0.12, 0.6, 6, IRON, 0.0)
	PropMeshes._frustum_between(st, Vector3(0, 0.6, 0), Vector3(0, 4.0, 0), 0.07, 6, IRON)
	PropMeshes._frustum(st, Vector3(0, 4.0, 0), 0.18, 0.3, 0.55, 6, LAMP, 0.0)
	PropMeshes._frustum(st, Vector3(0, 4.55, 0), 0.34, 0.0, 0.35, 6, IRON, 0.0)
	return st.commit()


## A cafe table under a tinted parasol, with two chairs.
static func cafe() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum_between(st, Vector3.ZERO, Vector3(0, 0.72, 0), 0.04, 4, IRON)
	PropMeshes._frustum(st, Vector3(0, 0.72, 0), 0.4, 0.4, 0.04, 8, WINDOW_FRAME, 0.0)
	for side: float in [-1.0, 1.0]:
		var c := Vector3(side * 0.75, 0, 0)
		PropMeshes._box(st, c + Vector3(0, 0.45, 0), Vector3(0.22, 0.03, 0.22), Color("b5835a"))
		PropMeshes._box(st, c + Vector3(side * 0.2, 0.75, 0), Vector3(0.03, 0.3, 0.22), Color("b5835a"))
		for leg: Vector2 in [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, 0.18)]:
			PropMeshes._box(st, c + Vector3(leg.x, 0.22, leg.y), Vector3(0.02, 0.22, 0.02), IRON)
	PropMeshes._frustum_between(st, Vector3(0, 0.76, 0), Vector3(0, 2.3, 0), 0.03, 4, WINDOW_FRAME)
	PropMeshes._frustum(st, Vector3(0, 1.95, 0), 1.3, 0.0, 0.45, 8, AWNING, 1.0)
	return st.commit()


## A round green newspaper kiosk with a little dome and a gold finial.
static func kiosk() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 1.2, 1.2, 2.6, 10, GREEN, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.9, 0), 1.22, 1.22, 1.1, 10, Color("f2e8cf"), 0.0)
	PropMeshes._frustum(st, Vector3(0, 2.6, 0), 1.45, 1.45, 0.2, 10, GREEN.darkened(0.15), 0.0)
	PropMeshes._blob(st, Vector3(0, 2.8, 0), Vector3(1.3, 1.0, 1.3), GREEN, 0.0, 3, 0.0, true)
	PropMeshes._frustum(st, Vector3(0, 3.75, 0), 0.12, 0.0, 0.5, 4, GOLD, 0.0)
	return st.commit()


## An invented metro sign: two green posts holding a round sign over steps.
static func metro_sign() -> ArrayMesh:
	var st := PropMeshes._begin()
	for x: float in [-1.0, 1.0]:
		PropMeshes._frustum_between(st, Vector3(x, 0, 0), Vector3(x, 2.8, 0), 0.07, 6, GREEN)
	PropMeshes._frustum_between(st, Vector3(-1.0, 2.8, 0), Vector3(1.0, 2.8, 0), 0.06, 6, GREEN)
	PropMeshes._frustum(st, Vector3(0, 3.0, 0), 0.5, 0.5, 0.1, 12, GOLD, 0.0)
	PropMeshes._box(st, Vector3(0, 3.05, 0), Vector3(0.3, 0.3, 0.08), Color("f7f2e6"))
	PropMeshes._quad(st, Vector3(-0.9, 0.01, -0.2), Vector3(0.9, 0.01, -0.2), Vector3(0.9, 0.01, 1.5), Vector3(-0.9, 0.01, 1.5), IRON, Vector3.UP)
	for x: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(x, 0.5, 0.7), Vector3(0.04, 0.5, 0.8), GREEN)
	return st.commit()


## A rounded little parked car, paint tinted per instance. Nose toward -Z.
static func parked_car() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.6, 0), Vector3(0.85, 0.35, 1.9), Color.WHITE)
	PropMeshes._quad(st, Vector3(-0.8, 0.95, -0.9), Vector3(0.8, 0.95, -0.9), Vector3(0.7, 1.45, -0.3), Vector3(-0.7, 1.45, -0.3), GLASS, Vector3(0, 1, -1))
	PropMeshes._quad(st, Vector3(-0.7, 1.45, -0.3), Vector3(0.7, 1.45, -0.3), Vector3(0.7, 1.45, 0.9), Vector3(-0.7, 1.45, 0.9), Color.WHITE, Vector3.UP)
	PropMeshes._quad(st, Vector3(-0.8, 0.95, 1.5), Vector3(0.8, 0.95, 1.5), Vector3(0.7, 1.45, 0.9), Vector3(-0.7, 1.45, 0.9), GLASS, Vector3(0, 1, 1))
	for side: float in [-1.0, 1.0]:
		PropMeshes._quad(st, Vector3(side * 0.8, 0.95, -0.9), Vector3(side * 0.8, 0.95, 1.5), Vector3(side * 0.7, 1.45, 0.9), Vector3(side * 0.7, 1.45, -0.3), GLASS, Vector3(side, 0.4, 0))
		for z: float in [-1.25, 1.25]:
			PropMeshes._drum(st, Vector3(side * 0.78, 0.32, z), 0.32, 0.25, 8, TYRE)
	PropMeshes._box(st, Vector3(0, 0.62, -1.92), Vector3(0.6, 0.12, 0.04), WINDOW_FRAME)
	# The white body and roof take each car's own paint.
	return _tint_white(st.commit())


## A plane tree in an iron grate, a little taller and paler than the
## countryside trees.
static func plane_tree() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes._box(st, Vector3(0, 0.02, 0), Vector3(0.9, 0.02, 0.9), IRON)
	PropMeshes._frustum(st, Vector3.ZERO, 0.26, 0.18, 3.4, 6, Color("a69a86"), 0.0)
	PropMeshes._blob(st, Vector3(0, 4.6, 0), Vector3(2.3, 1.9, 2.3), Color("6aa84f"), 1.0, 21)
	PropMeshes._blob(st, Vector3(0.8, 5.5, 0.3), Vector3(1.5, 1.2, 1.5), Color("8cc152"), 1.0, 22)
	return st.commit()


## Sets UV.x = 1 on every pure-white vertex, so prop.gdshader tints it.
static func _tint_white(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in colors.size():
		if colors[i].r > 0.99 and colors[i].g > 0.99 and colors[i].b > 0.99:
			uvs[i] = Vector2(1.0, uvs[i].y)
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
