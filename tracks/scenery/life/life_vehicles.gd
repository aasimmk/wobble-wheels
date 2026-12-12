class_name LifeVehicles
## Vehicle and sky-object meshes for ambient life (ambient life plan, A4).
## See LifeMeshes for the contract every mesh keeps.
##
## Everything here is an invented, toy-like shape: round noses, stubby wings,
## painted-wooden-toy colours, no names, letters, logos or liveries (plan
## decision 5, F7). Propellers and rotors are still: a thin blade cross and a
## pale ring where the blur would be, so nothing strobes. Lit parts glow with
## a steady light (PropMeshes.glow); nothing blinks. UV.x is 0 everywhere,
## because vehicles do not flap.

## Budget group of every kind built here (LifeMeshes.TINY, SMALL or BIG).
const BUDGETS := {
	"prop_plane": LifeMeshes.BIG,
	"seaplane": LifeMeshes.BIG,
	"ski_plane": LifeMeshes.BIG,
	"biplane": LifeMeshes.BIG,
	"light_plane": LifeMeshes.BIG,
	"banner_plane_star": LifeMeshes.BIG,
	"banner_plane_heart": LifeMeshes.BIG,
	"jet": LifeMeshes.BIG,
	"jet_lit": LifeMeshes.BIG,
	"helicopter": LifeMeshes.BIG,
	"toy_helicopter": LifeMeshes.BIG,
	"blimp": LifeMeshes.BIG,
	"blimp_screen": LifeMeshes.BIG,
	"toy_blimp": LifeMeshes.BIG,
	"paper_plane": LifeMeshes.SMALL,
	"toy_rocket": LifeMeshes.BIG,
	"hang_glider": LifeMeshes.BIG,
	"satellite": LifeMeshes.BIG,
	"flying_saucer": LifeMeshes.BIG,
	"kite": LifeMeshes.SMALL,
	"party_balloons": LifeMeshes.SMALL,
	"shooting_star": LifeMeshes.TINY,
	"ferry": LifeMeshes.BIG,
	"river_boat": LifeMeshes.BIG,
	"lantern_boat": LifeMeshes.BIG,
	"submarine": LifeMeshes.BIG,
	"whale_spout": LifeMeshes.BIG,
	"fishbowl": LifeMeshes.SMALL,
}

const WHITE := Color("fbf8ef")
const CREAM := Color("f6efd9")
const TEAL := Color("2a9d8f")
const SKY := Color("5aa9e6")
const SOFT_BLUE := Color("8fbfe8")
const NAVY := Color("2a3550")
const RED := Color("e0533f")
const CORAL := Color("f28c74")
const YELLOW := Color("f6c945")
const ORANGE := Color("f39237")
const GREEN := Color("7cc47a")
const PINK := Color("f28cb4")
const LILAC := Color("c3a6e6")
const WINDOW := Color("3d5a6c")
const GLASS := Color("a8dcef")
const LIT := Color("ffe3a1")
const TYRE := Color("3a3734")
const METAL := Color("b8c0c8")
const DARK := Color("4a4a52")
const BLUR := Color("e9edf0")
const WOOD := Color("a0663a")
const WOOD_DARK := Color("7a4a2a")
const SKIN := Color("f0c29a")


static func get_mesh(kind: String) -> Mesh:
	match kind:
		"prop_plane": return prop_plane()
		"seaplane": return seaplane()
		"ski_plane": return ski_plane()
		"biplane": return biplane()
		"light_plane": return light_plane()
		"banner_plane_star": return banner_plane(false)
		"banner_plane_heart": return banner_plane(true)
		"jet": return jet(false)
		"jet_lit": return jet(true)
		"helicopter": return helicopter()
		"toy_helicopter": return toy_helicopter()
		"blimp": return blimp(false)
		"blimp_screen": return blimp(true)
		"toy_blimp": return toy_blimp()
		"paper_plane": return paper_plane()
		"toy_rocket": return toy_rocket()
		"hang_glider": return hang_glider()
		"satellite": return satellite()
		"flying_saucer": return flying_saucer()
		"kite": return kite()
		"party_balloons": return party_balloons()
		"shooting_star": return shooting_star()
		"ferry": return ferry()
		"river_boat": return river_boat()
		"lantern_boat": return lantern_boat()
		"submarine": return submarine()
		"whale_spout": return whale_spout()
		"fishbowl": return fishbowl()
	return null


# --- Planes ---------------------------------------------------------------------

## A round-nosed high-wing propeller plane, 10 m span and 7.5 m long, cream
## with a teal stripe.
static func prop_plane() -> ArrayMesh:
	var st := PropMeshes._begin()
	_plane(st, 1.0, CREAM, TEAL, CREAM, false)
	_wheels(st, 1.0, TEAL)
	return st.commit()


## The prop plane on two floats, white with blue, 10 m span.
static func seaplane() -> ArrayMesh:
	var st := PropMeshes._begin()
	_plane(st, 1.0, WHITE, SKY, WHITE, false)
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 1.7, -2.2, -0.5)
		var prof: Array[Vector2] = [Vector2(-3.0, 0.05), Vector2(-2.5, 0.38), Vector2(-1.6, 0.48), Vector2(2.0, 0.42), Vector2(2.8, 0.15)]
		_lathe(st, c, Basis(), prof, 6, _flat(SKY), Vector2(1.0, 0.8))
		for z: float in [-1.6, 0.4]:
			PropMeshes._frustum_between(st, Vector3(sx * 0.6, -0.7, z), c + Vector3(0, 0.3, z + 0.5), 0.06, 4, WHITE.darkened(0.15))
	return st.commit()


## The prop plane on skis, red with a white stripe, 10 m span.
static func ski_plane() -> ArrayMesh:
	var st := PropMeshes._begin()
	_plane(st, 1.0, RED, WHITE, RED.lightened(0.1), false)
	for sx: float in [-1.0, 1.0]:
		PropMeshes._frustum_between(st, Vector3(sx * 0.6, -0.75, -1.5), Vector3(sx * 1.15, -1.7, -1.5), 0.07, 4, DARK)
		PropMeshes._box(st, Vector3(sx * 1.15, -1.78, -1.3), Vector3(0.2, 0.06, 1.1), WHITE)
		_box_at(st, Vector3(sx * 1.15, -1.62, -2.55), Basis(Vector3.RIGHT, 0.6), Vector3(0.2, 0.06, 0.3), WHITE)
	PropMeshes._frustum_between(st, Vector3(0, -0.4, 3.2), Vector3(0, -0.85, 3.6), 0.05, 4, DARK)
	PropMeshes._box(st, Vector3(0, -0.88, 3.6), Vector3(0.1, 0.04, 0.4), WHITE)
	return st.commit()


## A yellow biplane with two stacked blue wings and struts, 8.5 m span.
static func biplane() -> ArrayMesh:
	var st := PropMeshes._begin()
	_fuselage(st, 1.0, YELLOW, SKY)
	_tail(st, 1.0, SKY, YELLOW)
	_nose_prop(st, 1.0)
	for y: float in [1.55, -0.55]:
		for sx: float in [-1.0, 1.0]:
			_panel(st, Vector3(0, y, -1.5), Vector3(sx * 4.25, y, -1.4), 1.6, 1.4, Vector3(0, 0.13, 0), SKY)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-2.0, -1.0]:
			PropMeshes._frustum_between(st, Vector3(sx * 3.2, -0.45, z), Vector3(sx * 3.2, 1.45, z), 0.06, 4, WHITE)
			PropMeshes._frustum_between(st, Vector3(sx * 0.5, 0.75, z), Vector3(sx * 0.7, 1.45, z), 0.06, 4, WHITE)
	_wheels(st, 1.0, SKY)
	return st.commit()


## A small white low-wing plane with a coral stripe, 8 m span.
static func light_plane() -> ArrayMesh:
	var st := PropMeshes._begin()
	_plane(st, 0.8, WHITE, CORAL, WHITE, true)
	_wheels(st, 0.8, CORAL)
	return st.commit()


## The prop plane towing a 12 m rope and a double-sided 10 x 3 m white banner
## behind it (+Z) with a big yellow star or red heart. About 31 m long.
static func banner_plane(heart: bool) -> ArrayMesh:
	var st := PropMeshes._begin()
	_plane(st, 1.0, CREAM, TEAL, CREAM, false)
	_wheels(st, 1.0, TEAL)
	var hook := Vector3(0, 0.0, 3.9)
	var end := Vector3(0, -0.6, 15.9)
	PropMeshes._frustum_between(st, hook, end, 0.05, 3, DARK)
	var z0 := 16.5
	var z1 := 26.5
	var y0 := -2.1
	var y1 := 0.9
	PropMeshes._frustum_between(st, Vector3(0, y0 - 0.1, z0), Vector3(0, y1 + 0.1, z0), 0.06, 4, WOOD)
	PropMeshes._frustum_between(st, end, Vector3(0, y1, z0), 0.03, 3, DARK)
	PropMeshes._frustum_between(st, end, Vector3(0, y0, z0), 0.03, 3, DARK)
	var mid := Vector3(0, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
	for sx: float in [-1.0, 1.0]:
		var out := Vector3(sx, 0, 0)
		PropMeshes._quad(st, Vector3(0, y0, z0), Vector3(0, y0, z1), Vector3(0, y1, z1), Vector3(0, y1, z0), WHITE, out)
		var c := mid + out * 0.06
		if heart:
			_heart(st, c, Vector3(0, 0, 1.45), Vector3(0, 1.3, 0), RED, out)
		else:
			_star(st, c, Vector3(0, 0, 1.4), Vector3(0, 1.4, 0), 5, 0.45, YELLOW, out)
	return st.commit()


## A stubby twin-engine jet, 22 m long and 20 m span, white with a soft blue
## stripe low on its sides, round nose. `lit` is the night version: a steady
## glowing window line and steady wingtip and tail lights.
static func jet(lit: bool) -> ArrayMesh:
	var st := PropMeshes._begin()
	var white := Color("f4f6f8")
	var paint := func(s: int, d: Vector2) -> Color:
		if s == 1 and d.y > 0.4:
			return WINDOW
		if d.y < -0.25 and d.y > -0.75:
			return SOFT_BLUE
		if s == 0:
			return SOFT_BLUE
		return white
	var prof: Array[Vector2] = [Vector2(-11.0, 0.4), Vector2(-10.5, 1.25), Vector2(-9.5, 1.85), Vector2(-8.0, 2.1),
		Vector2(5.0, 2.1), Vector2(8.5, 1.45), Vector2(10.6, 0.65), Vector2(11.0, 0.3)]
	_lathe(st, Vector3.ZERO, Basis(), prof, 12, paint)
	# Swept, stubby wings and the tail.
	for sx: float in [-1.0, 1.0]:
		_panel(st, Vector3(sx * 1.5, -1.1, 0.8), Vector3(sx * 10.0, -0.5, 4.6), 6.0, 2.2, Vector3(0, 0.28, 0), white)
		_panel(st, Vector3(sx * 0.8, 0.5, 8.8), Vector3(sx * 4.6, 0.85, 10.3), 2.8, 1.4, Vector3(0, 0.16, 0), white)
		# Engines under the wings.
		var e := Vector3(sx * 4.8, -2.3, -0.6)
		var eng: Array[Vector2] = [Vector2(-2.2, 0.9), Vector2(-1.9, 1.05), Vector2(1.4, 0.95), Vector2(2.2, 0.55)]
		var ep := func(s: int, _d: Vector2) -> Color:
			if s < 0:
				return DARK
			return SOFT_BLUE if s == 0 else white
		_lathe(st, e, Basis(), eng, 8, ep)
		PropMeshes._box(st, e + Vector3(0, 1.1, 0.6), Vector3(0.18, 0.45, 1.1), white)
	_panel(st, Vector3(0, 1.6, 8.0), Vector3(0, 6.1, 10.4), 4.4, 2.2, Vector3(0.18, 0, 0), SOFT_BLUE)
	# Window line on both sides, steady and warm at night.
	PropMeshes.glow = 1.0 if lit else 0.0
	for sx: float in [-1.0, 1.0]:
		for k in 12:
			var z := -6.6 + k * 1.1
			var c := Vector3(sx * 2.06, 0.35, z)
			PropMeshes._quad(st, c + Vector3(0, -0.24, -0.26), c + Vector3(0, -0.24, 0.26), c + Vector3(0, 0.24, 0.26),
				c + Vector3(0, 0.24, -0.26), LIT if lit else WINDOW, Vector3(sx, 0, 0))
	if lit:
		_gem(st, Vector3(-10.1, -0.45, 4.6), 0.45, Color("ff7a6b"))
		_gem(st, Vector3(10.1, -0.45, 4.6), 0.45, Color("8cf0a0"))
		_gem(st, Vector3(0, 6.3, 10.5), 0.4, Color("fffaf0"))
	PropMeshes.glow = 0.0
	return st.commit()


# --- Rotorcraft -------------------------------------------------------------------

## A helicopter about 10 m long with a 9.6 m rotor: rounded orange bubble
## cabin with a white stripe, tail boom, skids and a still rotor.
static func helicopter() -> ArrayMesh:
	var st := PropMeshes._begin()
	var paint := func(s: int, d: Vector2) -> Color:
		if s <= 1 and d.y > -0.3:
			return GLASS
		if s == 2 and d.y > 0.2 and absf(d.x) > 0.3:
			return GLASS
		if absf(d.y) < 0.35 and s >= 2:
			return WHITE
		return ORANGE
	var prof: Array[Vector2] = [Vector2(-2.3, 0.3), Vector2(-2.0, 1.0), Vector2(-1.2, 1.38), Vector2(0.5, 1.32), Vector2(1.5, 0.95), Vector2(2.1, 0.5)]
	_lathe(st, Vector3.ZERO, Basis(), prof, 10, paint, Vector2(0.95, 1.05))
	var boom: Array[Vector2] = [Vector2(1.6, 0.42), Vector2(5.8, 0.24), Vector2(6.6, 0.2)]
	var bp := func(s: int, _d: Vector2) -> Color:
		return ORANGE if s >= 1 else WHITE
	_lathe(st, Vector3(0, 0.45, 0), Basis(), boom, 6, bp)
	_panel(st, Vector3(0, 0.6, 6.1), Vector3(0, 2.0, 6.7), 1.1, 0.7, Vector3(0.08, 0, 0), ORANGE)
	_panel(st, Vector3(0, 0.45, 5.6), Vector3(1.0, 0.45, 5.8), 0.7, 0.5, Vector3(0, 0.06, 0), WHITE)
	_panel(st, Vector3(0, 0.45, 5.6), Vector3(-1.0, 0.45, 5.8), 0.7, 0.5, Vector3(0, 0.06, 0), WHITE)
	_propeller(st, Vector3(0.3, 1.1, 6.4), _side_axis(), 0.75, DARK, 8)
	# Skids.
	for sx: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(sx * 1.0, -1.75, 0.1), Vector3(0.09, 0.09, 1.8), DARK)
		_box_at(st, Vector3(sx * 1.0, -1.6, -1.85), Basis(Vector3.RIGHT, 0.7), Vector3(0.09, 0.09, 0.3), DARK)
		for z: float in [-0.9, 0.9]:
			PropMeshes._frustum_between(st, Vector3(sx * 0.6, -1.1, z), Vector3(sx * 1.0, -1.72, z), 0.07, 4, DARK)
	# Mast and still rotor.
	PropMeshes._frustum(st, Vector3(0, 1.3, 0.0), 0.3, 0.15, 0.7, 6, DARK, 0.0)
	_propeller(st, Vector3(0, 2.05, 0.0), _up_axis(), 4.8, DARK, 12)
	return st.commit()


## A chunky toy helicopter about 1.2 m long: red body, big round blue
## windows, yellow skids and tail, blue still rotor.
static func toy_helicopter() -> ArrayMesh:
	var st := PropMeshes._begin()
	var red := Color("e2553e")
	var blue := Color("3f8fe0")
	var prof: Array[Vector2] = [Vector2(-0.46, 0.1), Vector2(-0.4, 0.24), Vector2(-0.18, 0.32), Vector2(0.15, 0.31), Vector2(0.36, 0.2), Vector2(0.44, 0.08)]
	var paint := func(s: int, d: Vector2) -> Color:
		if s <= 1 and d.y > 0.2:
			return GLASS
		return red
	_lathe(st, Vector3.ZERO, Basis(), prof, 10, paint, Vector2(0.95, 1.05))
	# Big round side windows with a white rim.
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 0.315, 0.04, -0.06)
		var out := Vector3(sx, 0, 0)
		_ring(st, c, Vector3(0, 0, 0.17), Vector3(0, 0.17, 0), 0.75, 10, WHITE, out)
		_fan(st, c + out * 0.005, Vector3(0, 0, 0.13), Vector3(0, 0.13, 0), 10, GLASS.darkened(0.1), out)
	# Tail boom, fin and a small tail rotor.
	PropMeshes._frustum_between(st, Vector3(0, 0.06, 0.35), Vector3(0, 0.16, 0.74), 0.06, 6, YELLOW)
	_panel(st, Vector3(0, 0.18, 0.72), Vector3(0, 0.38, 0.78), 0.18, 0.12, Vector3(0.025, 0, 0), YELLOW)
	_propeller(st, Vector3(0.05, 0.2, 0.76), _side_axis(), 0.14, blue, 8)
	# Skids.
	for sx: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(sx * 0.22, -0.4, 0.0), Vector3(0.035, 0.035, 0.38), YELLOW)
		for z: float in [-0.15, 0.15]:
			PropMeshes._frustum_between(st, Vector3(sx * 0.12, -0.22, z), Vector3(sx * 0.22, -0.39, z), 0.025, 4, YELLOW)
	PropMeshes._frustum(st, Vector3(0, 0.3, 0.0), 0.06, 0.05, 0.12, 6, blue, 0.0)
	_propeller(st, Vector3(0, 0.45, 0.0), _up_axis(), 0.58, blue, 12)
	return st.commit()


# --- Lighter than air ---------------------------------------------------------------

## A soft white-grey blimp, 30 m long, with four teal fins and a small cream
## gondola. `screen` adds a large glowing picture panel on each side (a smiling
## face on the left, a star on the right; glow 0.6) for Tokyo at night.
static func blimp(screen: bool) -> ArrayMesh:
	var st := PropMeshes._begin()
	var skin := Color("e9ecef")
	var belly := Color("d3d8de")
	var paint := func(s: int, d: Vector2) -> Color:
		if s == 0 or s == 7:
			return TEAL.lightened(0.25)
		if d.y < -0.6:
			return belly
		if absf(d.y) < 0.1 and not screen:
			return SOFT_BLUE
		return skin
	var prof: Array[Vector2] = [Vector2(-15.0, 0.6), Vector2(-14.2, 2.6), Vector2(-12.0, 3.9), Vector2(-8.0, 4.5),
		Vector2(0.0, 4.6), Vector2(6.0, 4.3), Vector2(11.0, 3.1), Vector2(14.0, 1.6), Vector2(15.0, 0.4)]
	_lathe(st, Vector3.ZERO, Basis(), prof, 12, paint)
	for k in 4:
		var a := TAU * k / 4.0
		var dir := Vector3(cos(a), sin(a), 0)
		var across := Vector3(-sin(a), cos(a), 0) * 0.18
		_panel(st, dir * 2.0 + Vector3(0, 0, 11.6), dir * 5.6 + Vector3(0, 0, 13.6), 5.0, 2.6, across, TEAL)
	# Gondola with dark windows.
	PropMeshes._box(st, Vector3(0, -4.85, -2.0), Vector3(1.0, 0.65, 2.6), CREAM)
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			var c := Vector3(sx * 1.02, -4.75, -3.6 + k * 1.05)
			PropMeshes._quad(st, c + Vector3(0, -0.28, -0.32), c + Vector3(0, -0.28, 0.32), c + Vector3(0, 0.28, 0.32),
				c + Vector3(0, 0.28, -0.32), WINDOW, Vector3(sx, 0, 0))
	PropMeshes._quad(st, Vector3(-0.7, -5.05, -4.62), Vector3(0.7, -5.05, -4.62), Vector3(0.7, -4.5, -4.62), Vector3(-0.7, -4.5, -4.62), WINDOW, Vector3.FORWARD)
	if screen:
		for sx: float in [-1.0, 1.0]:
			var out := Vector3(sx, 0, 0)
			var c := Vector3(sx * 5.35, 0.0, -1.0)
			PropMeshes._box(st, c - out * 0.12, Vector3(0.1, 2.75, 5.8), Color("6b7280"))
			PropMeshes.glow = 0.6
			PropMeshes._quad(st, c + Vector3(0, -2.5, -5.5), c + Vector3(0, -2.5, 5.5), c + Vector3(0, 2.5, 5.5),
				c + Vector3(0, 2.5, -5.5), NAVY, out)
			if sx < 0.0:
				_smiley(st, c, Vector3(0, 0, 2.3), Vector3(0, 2.3, 0), out, 0.06)
			else:
				_star(st, c + out * 0.06, Vector3(0, 0, 2.2), Vector3(0, 2.2, 0), 5, 0.45, YELLOW, out)
			PropMeshes.glow = 0.0
	return st.commit()


## A toy blimp about 1.5 m long in bright gores, with red fins, a little
## gondola and a still propeller.
static func toy_blimp() -> ArrayMesh:
	var st := PropMeshes._begin()
	var stripes: Array[Color] = [Color("e2553e"), YELLOW, Color("3f8fe0"), WHITE, GREEN]
	var sides := 10
	var paint := func(_s: int, d: Vector2) -> Color:
		var k := posmod(int(roundf(atan2(d.y, d.x) / (TAU / sides))), sides)
		return stripes[k % stripes.size()]
	var prof: Array[Vector2] = [Vector2(-0.75, 0.05), Vector2(-0.68, 0.2), Vector2(-0.48, 0.33), Vector2(-0.1, 0.38),
		Vector2(0.3, 0.34), Vector2(0.6, 0.2), Vector2(0.75, 0.04)]
	_lathe(st, Vector3.ZERO, Basis(), prof, sides, paint)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var dir := Vector3(cos(a), sin(a), 0)
		var across := Vector3(-sin(a), cos(a), 0) * 0.02
		_panel(st, dir * 0.15 + Vector3(0, 0, 0.52), dir * 0.42 + Vector3(0, 0, 0.66), 0.3, 0.16, across, Color("e2553e"))
	PropMeshes._box(st, Vector3(0, -0.42, -0.05), Vector3(0.08, 0.06, 0.17), YELLOW)
	_propeller(st, Vector3(0, -0.42, 0.16), Basis(), 0.11, Color("3f8fe0"), 8)
	return st.commit()


## A folded white paper plane, 1 m span and 1.05 m long.
static func paper_plane() -> ArrayMesh:
	var st := PropMeshes._begin()
	var nose := Vector3(0, 0, -0.55)
	var back := Vector3(0, 0.0, 0.5)
	var keel := Vector3(0, -0.14, 0.5)
	var paper := Color("fdfcf7")
	for sx: float in [-1.0, 1.0]:
		var tip := Vector3(sx * 0.5, 0.09, 0.5)
		var fold := Vector3(sx * 0.12, 0.02, 0.5)
		PropMeshes._tri(st, nose, back, fold, paper, 0.0, Vector3.UP)
		PropMeshes._tri(st, nose, back, fold, paper.darkened(0.15), 0.0, Vector3.DOWN)
		PropMeshes._tri(st, nose, fold, tip, paper.darkened(0.04), 0.0, Vector3.UP)
		PropMeshes._tri(st, nose, fold, tip, paper.darkened(0.2), 0.0, Vector3.DOWN)
		PropMeshes._tri(st, nose, back, keel, paper.darkened(0.08), 0.0, Vector3(sx, 0, 0))
	return st.commit()


## A white and red toy rocket about 4 m long lying along Z, nose -Z, four
## red fins, a round window, and a steady glowing flame cone at the +Z end
## (about 5.6 m with the flame).
static func toy_rocket() -> ArrayMesh:
	var st := PropMeshes._begin()
	var red := Color("e2553e")
	var paint := func(s: int, _d: Vector2) -> Color:
		if s <= 2 or s == 4:
			return red
		return WHITE
	var prof: Array[Vector2] = [Vector2(-2.0, 0.0), Vector2(-1.72, 0.26), Vector2(-1.35, 0.42), Vector2(-0.95, 0.5),
		Vector2(1.0, 0.5), Vector2(1.25, 0.5), Vector2(1.6, 0.4)]
	_lathe(st, Vector3.ZERO, Basis(), prof, 10, paint)
	var nozzle: Array[Vector2] = [Vector2(1.6, 0.28), Vector2(1.95, 0.4)]
	_lathe(st, Vector3.ZERO, Basis(), nozzle, 8, _flat(DARK), Vector2.ONE, false, false)
	for sx: float in [-1.0, 1.0]:
		var out := Vector3(sx, 0, 0)
		var c := Vector3(sx * 0.5, 0.05, -0.35)
		_ring(st, c, Vector3(0, 0, 0.2), Vector3(0, 0.2, 0), 0.72, 8, METAL, out)
		_fan(st, c + out * 0.005, Vector3(0, 0, 0.15), Vector3(0, 0.15, 0), 8, GLASS, out)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var dir := Vector3(cos(a), sin(a), 0)
		var across := Vector3(-sin(a), cos(a), 0) * 0.05
		_panel(st, dir * 0.42 + Vector3(0, 0, 1.05), dir * 1.05 + Vector3(0, 0, 1.55), 1.1, 0.55, across, red)
	PropMeshes.glow = 1.0
	var flame: Array[Vector2] = [Vector2(1.95, 0.36), Vector2(2.6, 0.32), Vector2(3.6, 0.0)]
	var fp := func(s: int, _d: Vector2) -> Color:
		return Color("ffd45c") if s <= 0 else Color("f7923b")
	_lathe(st, Vector3.ZERO, Basis(), flame, 8, fp)
	PropMeshes.glow = 0.0
	return st.commit()


## A hang glider with a bright 10 m triangular wing and a small person in a
## blue suit hanging under it on a control bar. About 4 m long, 2.3 m tall.
static func hang_glider() -> ArrayMesh:
	var st := PropMeshes._begin()
	var off := Vector3(0, 0.55, 0)
	var nose := Vector3(0, 0.5, -2.6) + off
	var tail := Vector3(0, 0.35, 0.9) + off
	var colors: Array[Color] = [YELLOW, Color("e2553e"), TEAL]
	for sx: float in [-1.0, 1.0]:
		var tip := Vector3(sx * 5.0, -0.1, 1.4) + off
		var e1 := nose.lerp(tip, 0.4)
		var e2 := nose.lerp(tip, 0.75)
		var t1 := tail.lerp(tip, 0.4)
		var t2 := tail.lerp(tip, 0.75)
		var pieces: Array = [[nose, e1, t1, tail], [e1, e2, t2, t1]]
		for k in pieces.size():
			var q: Array = pieces[k]
			for face: Vector3 in [Vector3.UP, Vector3.DOWN]:
				var c: Color = colors[k] if face.y > 0.0 else colors[k].darkened(0.15)
				PropMeshes._quad(st, q[0], q[1], q[2], q[3], c, face)
		for face: Vector3 in [Vector3.UP, Vector3.DOWN]:
			var c: Color = colors[2] if face.y > 0.0 else colors[2].darkened(0.15)
			PropMeshes._tri(st, e2, tip, t2, c, 0.0, face)
		PropMeshes._frustum_between(st, nose, tip, 0.05, 3, DARK)
	PropMeshes._frustum_between(st, nose, tail + Vector3(0, 0, 0.3), 0.05, 3, DARK)
	# A-frame control bar and the hang strap.
	var top := Vector3(0, 0.42, -0.6) + off
	var bl := Vector3(-0.9, -1.75, -0.95) + off
	var br := Vector3(0.9, -1.75, -0.95) + off
	PropMeshes._frustum_between(st, top, bl, 0.04, 3, METAL)
	PropMeshes._frustum_between(st, top, br, 0.04, 3, METAL)
	PropMeshes._frustum_between(st, bl, br, 0.04, 3, METAL)
	PropMeshes._frustum_between(st, Vector3(0, 0.42, -0.1) + off, Vector3(0, -1.2, 0.1) + off, 0.03, 3, DARK)
	# The pilot, lying along Z under the wing.
	var suit := Color("3f8fe0")
	PropMeshes._box(st, Vector3(0, -1.35, 0.25) + off, Vector3(0.22, 0.17, 0.5), suit)
	PropMeshes._box(st, Vector3(0, -1.4, 1.05) + off, Vector3(0.17, 0.12, 0.35), suit.darkened(0.2))
	PropMeshes._blob(st, Vector3(0, -1.28, -0.42) + off, Vector3(0.17, 0.17, 0.17), Color("e2553e"), 0.0, 9101, 0.0)
	for sx: float in [-1.0, 1.0]:
		PropMeshes._frustum_between(st, Vector3(sx * 0.2, -1.25, -0.15) + off, Vector3(sx * 0.6, -1.72, -0.95) + off, 0.05, 3, suit)
	return st.commit()


## A satellite about 9 m across: a gold box body, two long blue solar
## panels in three cells each, and a white dish facing -Z.
static func satellite() -> ArrayMesh:
	var st := PropMeshes._begin()
	var gold := Color("e8b84a")
	PropMeshes._box(st, Vector3.ZERO, Vector3(0.7, 0.7, 0.9), gold)
	PropMeshes._box(st, Vector3(0, 0, 0), Vector3(0.74, 0.12, 0.94), METAL)
	var panel := Color("3f6fb5")
	for sx: float in [-1.0, 1.0]:
		PropMeshes._frustum_between(st, Vector3(sx * 0.7, 0, 0), Vector3(sx * 1.4, 0, 0), 0.07, 4, METAL)
		for k in 3:
			PropMeshes._box(st, Vector3(sx * (1.95 + k * 1.05), 0, 0), Vector3(0.5, 0.04, 0.8), panel)
	var dish: Array[Vector2] = [Vector2(0.0, 0.15), Vector2(0.35, 0.7), Vector2(0.55, 1.0)]
	var flip := Basis(Vector3.UP, PI)
	_lathe(st, Vector3(0, 0.1, -0.9), flip, dish, 10, _flat(WHITE.darkened(0.1)), Vector2.ONE, false, false)
	_lathe(st, Vector3(0, 0.1, -0.9), flip, dish, 10, _flat(WHITE), Vector2.ONE, true, false)
	PropMeshes._frustum_between(st, Vector3(0, 0.1, -0.95), Vector3(0, 0.1, -2.0), 0.04, 3, METAL)
	_gem(st, Vector3(0, 0.1, -2.05), 0.1, gold)
	PropMeshes._frustum_between(st, Vector3(0.3, 0.7, 0.4), Vector3(0.3, 1.8, 0.4), 0.03, 3, METAL)
	return st.commit()


## A silver flying saucer 8 m across with a clear dome and a steady glowing
## ring of coloured lights round its rim (glow 0.8). About 3 m tall.
static func flying_saucer() -> ArrayMesh:
	var st := PropMeshes._begin()
	var paint := func(s: int, _d: Vector2) -> Color:
		if s <= 1:
			return Color("a9b4bf")
		if s <= 4:
			return Color("d3d9df") if s == 2 else Color("c3cbd3")
		return GLASS
	var prof: Array[Vector2] = [Vector2(-0.75, 1.4), Vector2(-0.4, 3.2), Vector2(-0.05, 4.0), Vector2(0.2, 3.6),
		Vector2(0.45, 2.0), Vector2(0.45, 1.85), Vector2(1.2, 1.7), Vector2(1.85, 1.05), Vector2(2.1, 0.0)]
	_lathe(st, Vector3.ZERO, _up_axis(), prof, 12, paint)
	PropMeshes.glow = 0.8
	var lights: Array[Color] = [Color("ffc928"), Color("4fe08a"), Color("ff6f9e"), Color("5cc4ff")]
	for k in 12:
		var a := TAU * k / 12.0
		_gem(st, Vector3(cos(a) * 4.0, -0.05, sin(a) * 4.0), 0.4, lights[k % lights.size()])
	PropMeshes.glow = 0.0
	return st.commit()


## A 1.5 m diamond kite in four bright colours with a bowed ribbon tail and
## a thin string hanging straight down 28 m to y = -28. Origin at the kite's
## middle.
static func kite() -> ArrayMesh:
	var st := PropMeshes._begin()
	var tilt := Basis(Vector3.RIGHT, 0.35)
	var top := tilt * Vector3(0, 0.75, 0)
	var right := tilt * Vector3(0.55, 0.12, 0)
	var bottom := tilt * Vector3(0, -0.75, 0)
	var left := tilt * Vector3(-0.55, 0.12, 0)
	var mid := tilt * Vector3(0, 0.12, 0)
	var front := tilt * Vector3.FORWARD
	var colors: Array[Color] = [Color("e2553e"), YELLOW, Color("3f8fe0"), GREEN]
	var rim: Array[Vector3] = [top, right, bottom, left]
	for k in 4:
		var a := rim[k]
		var b := rim[(k + 1) % 4]
		PropMeshes._tri(st, mid, a, b, colors[k], 0.0, front)
		PropMeshes._tri(st, mid, a, b, colors[k].darkened(0.2), 0.0, -front)
	# Ribbon tail with little bows.
	var prev := bottom
	for k in 5:
		var next := bottom + Vector3(0.12 if k % 2 == 0 else -0.12, -0.45 * (k + 1), 0.08 * (k + 1))
		var w := Vector3(0.04, 0, 0)
		for face: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
			PropMeshes._quad(st, prev - w, prev + w, next + w, next - w, PINK, face)
		var bow := Vector3(0.16, 0.0, 0.0)
		for face: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
			PropMeshes._tri(st, next, next - bow + Vector3(0, 0.08, 0), next - bow - Vector3(0, 0.08, 0), colors[k % 4], 0.0, face)
			PropMeshes._tri(st, next, next + bow + Vector3(0, 0.08, 0), next + bow - Vector3(0, 0.08, 0), colors[k % 4], 0.0, face)
		prev = next
	PropMeshes._frustum_between(st, mid + front * 0.02, Vector3(0, -28.0, 0), 0.012, 3, WHITE)
	return st.commit()


## A bunch of five party balloons about 2 m across, strings meeting at a
## knot 1 m below the bunch's middle.
static func party_balloons() -> ArrayMesh:
	var st := PropMeshes._begin()
	var spots: Array[Vector3] = [Vector3(0, 0.75, 0), Vector3(-0.62, 0.45, 0.12), Vector3(0.62, 0.5, -0.12),
		Vector3(-0.25, 0.3, -0.5), Vector3(0.3, 0.25, 0.48)]
	var colors: Array[Color] = [YELLOW, PINK, Color("7cc6f2"), GREEN, LILAC]
	var knot := Vector3(0, -1.0, 0)
	for k in spots.size():
		var c := spots[k]
		PropMeshes._blob(st, c, Vector3(0.34, 0.42, 0.34), colors[k], 0.0, 8200 + k, 0.0)
		var nub := c + Vector3(0, -0.44, 0)
		PropMeshes._frustum(st, nub - Vector3(0, 0.07, 0), 0.06, 0.0, 0.1, 3, colors[k].darkened(0.15), 0.0)
		PropMeshes._frustum_between(st, nub - Vector3(0, 0.06, 0), knot, 0.008, 3, WHITE)
	return st.commit()


## A shooting star: a bright white-yellow head at the origin (glow 1.0) and a
## thin tapering tail 20 m long along +Z (soft glow 0.5).
static func shooting_star() -> ArrayMesh:
	var st := PropMeshes._begin()
	PropMeshes.glow = 1.0
	_gem(st, Vector3.ZERO, 0.75, Color("fff4c2"))
	PropMeshes.glow = 0.5
	var tail: Array[Color] = [Color("ffe9a0"), Color("f8d27a"), Color("e9b86a")]
	var paint := func(s: int, _d: Vector2) -> Color:
		return tail[clampi(s, 0, 2)]
	var prof: Array[Vector2] = [Vector2(0.0, 0.5), Vector2(5.0, 0.32), Vector2(11.0, 0.15), Vector2(20.0, 0.0)]
	_lathe(st, Vector3.ZERO, Basis(), prof, 4, paint, Vector2.ONE, false, false)
	PropMeshes.glow = 0.0
	return st.commit()


# --- Boats (waterline at y = 0) -------------------------------------------------------

## A ferry about 25 m long: white hull with a blue band, two decks of
## windows, orange lifeboats and a funnel. Floats with its waterline at y = 0.
static func ferry() -> ArrayMesh:
	var st := PropMeshes._begin()
	var outline: Array[Vector2] = [Vector2(0, -12.5), Vector2(2.4, -9.5), Vector2(3.6, -5.5), Vector2(3.8, 0), Vector2(3.7, 8),
		Vector2(3.3, 11.5), Vector2(-3.3, 11.5), Vector2(-3.7, 8), Vector2(-3.8, 0), Vector2(-3.6, -5.5), Vector2(-2.4, -9.5)]
	var rings: Array[Vector3] = [Vector3(-1.2, 0.55, 0.9), Vector3(0.0, 0.95, 0.98), Vector3(0.9, 1.0, 1.0), Vector3(2.4, 1.03, 1.01)]
	var bands: Array[Color] = [Color("b5503c"), Color("3f7fc4"), WHITE]
	_hull(st, outline, rings, bands, Color("d9d3c3"))
	PropMeshes._box(st, Vector3(0, 3.5, 1.5), Vector3(2.9, 1.1, 7.0), WHITE)
	PropMeshes._box(st, Vector3(0, 5.4, 0.5), Vector3(2.3, 0.8, 5.0), WHITE)
	PropMeshes._box(st, Vector3(0, 4.62, 1.5), Vector3(3.0, 0.08, 7.1), Color("3f7fc4"))
	for sx: float in [-1.0, 1.0]:
		var out := Vector3(sx, 0, 0)
		for k in 8:
			_window(st, Vector3(sx * 2.92, 3.5, -4.4 + k * 1.6), Vector3(0, 0, 0.5), Vector3(0, 0.42, 0), WINDOW, out)
		for k in 6:
			_window(st, Vector3(sx * 2.32, 5.45, -3.5 + k * 1.6), Vector3(0, 0, 0.5), Vector3(0, 0.38, 0), WINDOW, out)
		PropMeshes._box(st, Vector3(sx * 2.62, 5.0, 3.2), Vector3(0.3, 0.32, 1.3), ORANGE)
	for k in 3:
		_window(st, Vector3(-1.4 + k * 1.4, 5.5, -4.52), Vector3(0.55, 0, 0), Vector3(0, 0.38, 0), WINDOW, Vector3.FORWARD)
	for k in 4:
		_window(st, Vector3(-2.1 + k * 1.4, 3.55, -5.52), Vector3(0.5, 0, 0), Vector3(0, 0.4, 0), WINDOW, Vector3.FORWARD)
	PropMeshes._frustum(st, Vector3(0, 6.2, 3.0), 0.9, 0.78, 2.0, 8, WHITE, 0.0)
	PropMeshes._frustum(st, Vector3(0, 8.2, 3.0), 0.8, 0.76, 0.7, 8, Color("3f7fc4"), 0.0)
	PropMeshes._frustum_between(st, Vector3(0, 2.4, -9.0), Vector3(0, 5.6, -9.0), 0.06, 4, METAL)
	for face: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
		PropMeshes._tri(st, Vector3(0, 5.6, -9.0), Vector3(0, 4.9, -9.0), Vector3(0, 5.25, -10.0), TEAL, 0.0, face)
	return st.commit()


## A flat tour boat about 14 m long with a red-and-white striped canopy on
## white posts, passengers on benches and a little wheelhouse at the back.
## Floats with its waterline at y = 0.
static func river_boat() -> ArrayMesh:
	var st := PropMeshes._begin()
	var outline: Array[Vector2] = [Vector2(0, -7.2), Vector2(1.8, -5.6), Vector2(2.4, -3.0), Vector2(2.4, 5.5), Vector2(2.0, 7.0),
		Vector2(-2.0, 7.0), Vector2(-2.4, 5.5), Vector2(-2.4, -3.0), Vector2(-1.8, -5.6)]
	var rings: Array[Vector3] = [Vector3(-0.5, 0.85, 0.95), Vector3(0.0, 0.97, 0.99), Vector3(0.5, 1.0, 1.0), Vector3(0.75, 1.0, 1.0)]
	var hull_col := Color("2f8f7f")
	var bands: Array[Color] = [hull_col.darkened(0.3), hull_col, YELLOW]
	_hull(st, outline, rings, bands, Color("c79a63"))
	# Striped canopy across the posts.
	var stripe := Color("f07b5f")
	var z0 := -4.2
	var band := 1.55
	for k in 6:
		var za := z0 + k * band
		var zb := za + band
		var c := stripe if k % 2 == 0 else WHITE
		for sx: float in [-1.0, 1.0]:
			var e0 := Vector3(sx * 2.55, 2.65, za)
			var e1 := Vector3(sx * 2.55, 2.65, zb)
			var r0 := Vector3(0, 3.15, za)
			var r1 := Vector3(0, 3.15, zb)
			PropMeshes._quad(st, e0, e1, r1, r0, c, Vector3(sx * 0.4, 1, 0))
			PropMeshes._quad(st, e0, e1, r1, r0, c.darkened(0.2), Vector3(-sx * 0.4, -1, 0))
	for sx: float in [-1.0, 1.0]:
		for z: float in [-3.9, 0.4, 4.7]:
			PropMeshes._frustum_between(st, Vector3(sx * 2.25, 0.75, z), Vector3(sx * 2.25, 2.7, z), 0.07, 4, WHITE)
		PropMeshes._box(st, Vector3(sx * 1.3, 1.0, 0.2), Vector3(0.35, 0.25, 3.6), WOOD)
	# Passengers.
	var shirts: Array[Color] = [YELLOW, Color("3f8fe0"), PINK, GREEN, ORANGE, LILAC]
	for k in 6:
		var sx := -1.0 if k % 2 == 0 else 1.0
		_person(st, Vector3(sx * 1.3, 1.25, -2.6 + floorf(k / 2.0) * 2.4), shirts[k])
	# Wheelhouse at the back.
	PropMeshes._box(st, Vector3(0, 1.6, 6.0), Vector3(1.1, 0.85, 0.7), WHITE)
	PropMeshes._box(st, Vector3(0, 2.52, 6.0), Vector3(1.3, 0.08, 0.9), hull_col)
	_window(st, Vector3(0, 1.95, 5.28), Vector3(0.75, 0, 0), Vector3(0, 0.3, 0), WINDOW, Vector3.FORWARD)
	return st.commit()


## A small wooden boat about 7.2 m long with a woven roof and three steady
## glowing red-orange paper lanterns on a line between two poles (glow 1.0).
## Floats with its waterline at y = 0.
static func lantern_boat() -> ArrayMesh:
	var st := PropMeshes._begin()
	var outline: Array[Vector2] = [Vector2(0, -3.6), Vector2(0.9, -2.6), Vector2(1.25, -0.8), Vector2(1.25, 1.6), Vector2(0.9, 3.0),
		Vector2(0, 3.6), Vector2(-0.9, 3.0), Vector2(-1.25, 1.6), Vector2(-1.25, -0.8), Vector2(-0.9, -2.6)]
	var rings: Array[Vector3] = [Vector3(-0.35, 0.6, 0.9), Vector3(0.0, 0.95, 0.98), Vector3(0.5, 1.05, 1.0)]
	var bands: Array[Color] = [WOOD_DARK, WOOD]
	_hull(st, outline, rings, bands, Color("c79a63"))
	# Woven arched roof over the middle.
	var straw := Color("d9b46a")
	for sx: float in [-1.0, 1.0]:
		var e0 := Vector3(sx * 1.15, 1.15, -1.0)
		var e1 := Vector3(sx * 1.15, 1.15, 1.2)
		var r0 := Vector3(0, 1.7, -1.0)
		var r1 := Vector3(0, 1.7, 1.2)
		PropMeshes._quad(st, e0, e1, r1, r0, straw, Vector3(sx * 0.5, 1, 0))
		PropMeshes._quad(st, e0, e1, r1, r0, straw.darkened(0.25), Vector3(-sx * 0.5, -1, 0))
		for z: float in [-0.9, 1.1]:
			PropMeshes._frustum_between(st, Vector3(sx * 1.05, 0.5, z), Vector3(sx * 1.05, 1.18, z), 0.05, 3, WOOD_DARK)
	# Poles and the lantern line.
	var bow_top := Vector3(0, 2.7, -3.2)
	var stern_top := Vector3(0, 2.7, 3.2)
	var sag := Vector3(0, 2.3, 0)
	PropMeshes._frustum_between(st, Vector3(0, 0.5, -2.9), bow_top, 0.06, 4, WOOD_DARK)
	PropMeshes._frustum_between(st, Vector3(0, 0.5, 2.9), stern_top, 0.06, 4, WOOD_DARK)
	PropMeshes._frustum_between(st, bow_top, sag, 0.02, 3, DARK)
	PropMeshes._frustum_between(st, sag, stern_top, 0.02, 3, DARK)
	var paper: Array[Color] = [Color("f26b3a"), Color("f58a3c"), Color("e8553a")]
	var spots: Array[float] = [-1.9, 0.0, 1.9]
	for k in 3:
		var z := spots[k]
		var line_y := lerpf(2.3, 2.7, absf(z) / 3.2)
		var c := Vector3(0, line_y - 0.55, z)
		PropMeshes._frustum_between(st, Vector3(0, line_y, z), c + Vector3(0, 0.3, 0), 0.015, 3, DARK)
		PropMeshes.glow = 1.0
		var prof: Array[Vector2] = [Vector2(-0.32, 0.12), Vector2(-0.18, 0.28), Vector2(0.18, 0.28), Vector2(0.32, 0.12)]
		_lathe(st, c, _up_axis(), prof, 6, _flat(paper[k]))
		PropMeshes.glow = 0.0
		PropMeshes._frustum(st, c + Vector3(0, 0.3, 0), 0.13, 0.08, 0.06, 6, DARK, 0.0)
	return st.commit()


## A little round yellow submarine about 8 m long with portholes, a
## conning tower, a periscope, tail fins and a still propeller. Origin at
## its middle (it is moved like an aircraft).
static func submarine() -> ArrayMesh:
	var st := PropMeshes._begin()
	var prof: Array[Vector2] = [Vector2(-4.0, 0.35), Vector2(-3.65, 0.95), Vector2(-2.9, 1.28), Vector2(-1.4, 1.38),
		Vector2(1.4, 1.32), Vector2(2.9, 0.92), Vector2(3.7, 0.4)]
	_lathe(st, Vector3.ZERO, Basis(), prof, 10, _flat(YELLOW))
	var tower: Array[Vector2] = [Vector2(0.9, 0.95), Vector2(1.9, 0.82), Vector2(2.15, 0.55)]
	_lathe(st, Vector3(0, 0, -0.6), _up_axis(), tower, 8, _flat(YELLOW.darkened(0.08)), Vector2(0.6, 1.0))
	PropMeshes._frustum_between(st, Vector3(0, 2.1, -0.4), Vector3(0, 3.1, -0.4), 0.08, 4, METAL)
	PropMeshes._box(st, Vector3(0, 3.1, -0.6), Vector3(0.1, 0.1, 0.25), METAL)
	for sx: float in [-1.0, 1.0]:
		var out := Vector3(sx, 0, 0)
		for k in 3:
			var c := Vector3(sx * 1.35, 0.15, -2.0 + k * 1.5)
			_ring(st, c, Vector3(0, 0, 0.36), Vector3(0, 0.36, 0), 0.7, 6, ORANGE, out)
			_fan(st, c + out * 0.01, Vector3(0, 0, 0.27), Vector3(0, 0.27, 0), 6, GLASS, out)
	for k in 4:
		var a := TAU * k / 4.0
		var dir := Vector3(cos(a), sin(a), 0)
		var across := Vector3(-sin(a), cos(a), 0) * 0.07
		_panel(st, dir * 0.6 + Vector3(0, 0, 3.0), dir * 1.5 + Vector3(0, 0, 3.45), 1.2, 0.6, across, ORANGE)
	_propeller(st, Vector3(0, 0, 3.85), Basis(), 0.75, DARK, 8)
	return st.commit()


## A dark blue-grey whale's back about 12 m long (tail flukes included)
## breaking the water at y = 0, with a white spout plume about 5 m high
## above its blowhole and a ring of foam. Origin at the waterline.
static func whale_spout() -> ArrayMesh:
	var st := PropMeshes._begin()
	var top := Color("4a5d73")
	var side := Color("5d728a")
	var paint := func(_s: int, d: Vector2) -> Color:
		return top if d.y > 0.7 else side
	var prof: Array[Vector2] = [Vector2(-5.0, 0.5), Vector2(-4.6, 1.1), Vector2(-3.5, 1.42), Vector2(-1.0, 1.5),
		Vector2(1.5, 1.3), Vector2(3.5, 0.8), Vector2(5.0, 0.35)]
	_lathe(st, Vector3.ZERO, Basis(), prof, 8, paint, Vector2(1.1, 0.85), false, true, PI, 0.0)
	_panel(st, Vector3(0, 1.0, 2.2), Vector3(0, 1.55, 2.7), 1.2, 0.5, Vector3(0.1, 0, 0), top)
	PropMeshes._frustum_between(st, Vector3(0, 0.0, 4.6), Vector3(0, 0.7, 6.3), 0.32, 5, side)
	for sx: float in [-1.0, 1.0]:
		_panel(st, Vector3(0, 0.75, 6.4), Vector3(sx * 1.7, 1.0, 7.0), 0.9, 0.55, Vector3(0, 0.08, 0), top)
	# Spout plume over the blowhole.
	var spray := Color("eef7fb")
	PropMeshes._frustum(st, Vector3(0, 1.2, -2.8), 0.2, 0.5, 2.8, 6, spray, 0.0)
	PropMeshes._blob(st, Vector3(0, 4.3, -2.8), Vector3(1.25, 0.8, 1.25), spray, 0.0, 7301, 0.12)
	for spot: Vector3 in [Vector3(1.2, 3.6, -2.8), Vector3(-1.2, 3.6, -2.6), Vector3(0, 3.7, -1.6)]:
		PropMeshes._blob(st, spot, Vector3(0.45, 0.45, 0.45), Color("dcecf3"), 0.0, 7302 + int(spot.x * 10.0), 0.1)
	# Foam round the back.
	_ring(st, Vector3(0, 0.03, 0.3), Vector3(1.9, 0, 0), Vector3(0, 0, 5.9), 0.82, 12, Color("dcecf3"), Vector3.UP)
	return st.commit()


## A round fishbowl 0.9 m tall and 0.94 m across: pale blue water with a
## glassy highlight, a low clear rim above the water and a band of coloured
## pebbles showing through the glass at the bottom. Origin at its base
## (y = 0); it stands still on a desk.
static func fishbowl() -> ArrayMesh:
	var st := PropMeshes._begin()
	var water := Color("8fd0ea")
	var glass := Color("e8f7fc")
	var pebbles: Array[Color] = [Color("d9a05b"), Color("9aa3ad"), PINK, Color("f2d16b"), Color("7fb3a0")]
	var sides := 10
	var paint := func(s: int, d: Vector2) -> Color:
		if s == 0:
			var k := posmod(int(roundf(atan2(d.y, d.x) / (TAU / sides))), sides)
			return pebbles[k % pebbles.size()]
		if s >= 5:
			return glass
		if (s == 2 or s == 3) and d.x > 0.5 and d.y > 0.3:
			return Color("dff4fb")
		return water
	var prof: Array[Vector2] = [Vector2(0.0, 0.24), Vector2(0.1, 0.37), Vector2(0.27, 0.455), Vector2(0.46, 0.47),
		Vector2(0.64, 0.42), Vector2(0.78, 0.34), Vector2(0.9, 0.31)]
	var basis := _up_axis()
	_lathe(st, Vector3.ZERO, basis, prof, sides, paint, Vector2.ONE, false, false)
	_fan(st, Vector3.ZERO, Vector3(0.24, 0, 0), Vector3(0, 0, 0.24), sides, water.darkened(0.3), Vector3.DOWN)
	var rim: Array[Vector2] = [Vector2(0.78, 0.335), Vector2(0.9, 0.305)]
	_lathe(st, Vector3.ZERO, basis, rim, sides, _flat(glass.darkened(0.06)), Vector2.ONE, true, false)
	_fan(st, Vector3(0, 0.78, 0), Vector3(0.335, 0, 0), Vector3(0, 0, 0.335), sides, water.lightened(0.1), Vector3.UP)
	return st.commit()


# --- Shared parts -------------------------------------------------------------------

## Fuselage, high (or low) wing with struts, tail and propeller of the
## light planes, scaled by `s` (1.0: 7.5 m long, 10 m span).
static func _plane(st: SurfaceTool, s: float, body: Color, stripe: Color, wing: Color, low_wing: bool) -> void:
	_fuselage(st, s, body, stripe)
	_tail(st, s, stripe, body)
	_nose_prop(st, s)
	var y := -0.55 * s if low_wing else 1.0 * s
	for sx: float in [-1.0, 1.0]:
		_panel(st, Vector3(0, y, -1.5 * s), Vector3(sx * 4.2 * s, y + 0.1 * s, -1.4 * s), 1.8 * s, 1.4 * s, Vector3(0, 0.14 * s, 0), wing)
		_panel(st, Vector3(sx * 4.2 * s, y + 0.1 * s, -1.4 * s), Vector3(sx * 5.0 * s, y + 0.12 * s, -1.35 * s), 1.4 * s, 1.1 * s, Vector3(0, 0.13 * s, 0), stripe)
		if not low_wing:
			PropMeshes._frustum_between(st, Vector3(sx * 0.7 * s, -0.4 * s, -1.4 * s), Vector3(sx * 2.8 * s, y - 0.1 * s, -1.4 * s), 0.06 * s, 4, stripe)


## The round-nosed fuselage of the light planes: windows round the cabin,
## a side stripe behind it. 7.5 m long and 1.9 m wide at s = 1.
static func _fuselage(st: SurfaceTool, s: float, body: Color, stripe: Color) -> void:
	var paint := func(seg: int, d: Vector2) -> Color:
		if seg == 1 and d.y > 0.3:
			return WINDOW
		if seg == 2 and d.y > 0.3 and absf(d.x) > 0.3:
			return WINDOW
		if seg >= 2 and absf(d.y) < 0.3:
			return stripe
		return body
	var prof: Array[Vector2] = []
	for p: Vector2 in [Vector2(-3.75, 0.43), Vector2(-3.45, 0.8), Vector2(-2.85, 0.95), Vector2(-0.4, 0.95),
			Vector2(1.5, 0.72), Vector2(3.15, 0.36), Vector2(3.75, 0.2)]:
		prof.append(p * s)
	_lathe(st, Vector3.ZERO, Basis(), prof, 8, paint, Vector2(1.0, 1.1))


## Tailplane and fin of the light planes.
static func _tail(st: SurfaceTool, s: float, fin: Color, plane: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		_panel(st, Vector3(0, 0.15 * s, 3.1 * s), Vector3(sx * 1.9 * s, 0.2 * s, 3.4 * s), 1.1 * s, 0.7 * s, Vector3(0, 0.08 * s, 0), plane)
	_panel(st, Vector3(0, 0.4 * s, 3.0 * s), Vector3(0, 1.9 * s, 3.6 * s), 1.4 * s, 0.8 * s, Vector3(0.08 * s, 0, 0), fin)


## Spinner and still propeller on the nose of the light planes.
static func _nose_prop(st: SurfaceTool, s: float) -> void:
	var spinner: Array[Vector2] = [Vector2(-4.35 * s, 0.0), Vector2(-4.05 * s, 0.3 * s), Vector2(-3.75 * s, 0.42 * s)]
	_lathe(st, Vector3.ZERO, Basis(), spinner, 8, _flat(METAL), Vector2.ONE, false, false)
	_propeller(st, Vector3(0, 0, -4.0 * s), Basis(), 1.25 * s, DARK, 10)


## Two main wheels on struts and a tail wheel.
static func _wheels(st: SurfaceTool, s: float, strut: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		var w := Vector3(sx * 1.05 * s, -1.45 * s, -1.6 * s)
		PropMeshes._frustum_between(st, Vector3(sx * 0.55 * s, -0.7 * s, -1.6 * s), w, 0.07 * s, 4, strut)
		PropMeshes._drum(st, w, 0.32 * s, 0.22 * s, 8, TYRE)
	PropMeshes._frustum_between(st, Vector3(0, -0.3 * s, 3.2 * s), Vector3(0, -0.6 * s, 3.5 * s), 0.05 * s, 4, strut)
	PropMeshes._drum(st, Vector3(0, -0.65 * s, 3.5 * s), 0.13 * s, 0.1 * s, 6, TYRE)


## A little person sitting: a coloured body and a round head, 0.85 m tall.
static func _person(st: SurfaceTool, base: Vector3, shirt: Color) -> void:
	PropMeshes._box(st, base + Vector3(0, 0.3, 0), Vector3(0.22, 0.3, 0.17), shirt)
	_gem(st, base + Vector3(0, 0.78, 0), 0.19, SKIN)


## A still propeller or rotor in the plane across `basis.z`: two crossed thin
## blades, a hub and a pale ring where the blur would be (nothing strobes).
static func _propeller(st: SurfaceTool, centre: Vector3, basis: Basis, radius: float, blade: Color, segments: int) -> void:
	var local := basis.inverse() * centre
	var w := radius * 0.09
	var t := maxf(radius * 0.02, 0.01)
	PropMeshes._box_rotated(st, basis, local, Vector3(radius, w, t), blade)
	PropMeshes._box_rotated(st, basis, local, Vector3(w, radius, t), blade)
	_gem(st, centre, w * 1.6, METAL)
	var u := basis.x * radius
	var v := basis.y * radius
	_ring(st, centre, u, v, 0.84, segments, BLUR, basis.z)
	_ring(st, centre, u, v, 0.84, segments, BLUR, -basis.z)


## A body of revolution round local Z. `profile` holds (z, radius) pairs with
## z rising; `squash` scales the local x and y radii; `basis` turns it and
## `origin` places it. `paint` (segment: int, dir: Vector2) -> Color colours
## each face (dir is the face's middle direction round the axis, x right and
## y up; segment is -1 for the front cap and profile.size() - 1 for the back
## cap). `inside` turns every face inward; `caps` closes ends wider than 0;
## `arc` and `arc_from` build part of the way round (y = sin, so 0..PI is the
## upper half). With the full arc a face is centred on each axis direction.
static func _lathe(st: SurfaceTool, origin: Vector3, basis: Basis, profile: Array[Vector2], sides: int, paint: Callable,
		squash := Vector2.ONE, inside := false, caps := true, arc := TAU, arc_from := 0.0) -> void:
	var full := arc >= TAU - 0.001
	var start := -PI / sides if full else arc_from
	var last := profile.size() - 1
	var flip := -1.0 if inside else 1.0
	for k in sides:
		var a0 := start + arc * k / sides
		var a1 := start + arc * (k + 1) / sides
		var am := (a0 + a1) * 0.5
		var dm := Vector2(cos(am), sin(am))
		var nrm := Vector2(dm.x / squash.x, dm.y / squash.y).normalized()
		for s in last:
			var p := profile[s]
			var q := profile[s + 1]
			var v00 := _lathe_point(origin, basis, p, a0, squash)
			var v01 := _lathe_point(origin, basis, p, a1, squash)
			var v10 := _lathe_point(origin, basis, q, a0, squash)
			var v11 := _lathe_point(origin, basis, q, a1, squash)
			var out := basis * (Vector3(nrm.x, nrm.y, 0.0) * (q.x - p.x) - Vector3(0, 0, q.y - p.y)) * flip
			var color: Color = paint.call(s, dm)
			if p.y <= 0.0:
				PropMeshes._tri(st, v00, v10, v11, color, 0.0, out)
			elif q.y <= 0.0:
				PropMeshes._tri(st, v00, v01, v10, color, 0.0, out)
			else:
				PropMeshes._quad(st, v00, v01, v11, v10, color, out)
		if caps and profile[0].y > 0.0:
			var f := profile[0]
			var c: Color = paint.call(-1, dm)
			PropMeshes._tri(st, origin + basis * Vector3(0, 0, f.x), _lathe_point(origin, basis, f, a0, squash),
				_lathe_point(origin, basis, f, a1, squash), c, 0.0, basis.z * -flip)
		if caps and profile[last].y > 0.0:
			var b := profile[last]
			var c: Color = paint.call(last, dm)
			PropMeshes._tri(st, origin + basis * Vector3(0, 0, b.x), _lathe_point(origin, basis, b, a0, squash),
				_lathe_point(origin, basis, b, a1, squash), c, 0.0, basis.z * flip)


static func _lathe_point(origin: Vector3, basis: Basis, p: Vector2, a: float, squash: Vector2) -> Vector3:
	return origin + basis * Vector3(cos(a) * p.y * squash.x, sin(a) * p.y * squash.y, p.x)


## A paint for _lathe that is one colour everywhere.
static func _flat(color: Color) -> Callable:
	return func(_s: int, _d: Vector2) -> Color: return color


## Basis whose local Z points up (a lathe standing on end); local y is -Z.
static func _up_axis() -> Basis:
	return Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))


## Basis whose local Z points to -X (a tail rotor on the right side).
static func _side_axis() -> Basis:
	return Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))


## A flat tapered slab (wing, fin, strut plate): `root` and `tip` are the
## middles of its inner and outer edges, chords run along Z, and `thick` is
## half its thickness as a vector across it (thinner at the tip).
static func _panel(st: SurfaceTool, root: Vector3, tip: Vector3, root_chord: float, tip_chord: float, thick: Vector3, color: Color) -> void:
	var rz := Vector3(0, 0, root_chord / 2.0)
	var tz := Vector3(0, 0, tip_chord / 2.0)
	var tt := thick * 0.6
	var p: Array[Vector3] = [root - rz - thick, tip - tz - tt, tip + tz - tt, root + rz - thick,
		root - rz + thick, tip - tz + tt, tip + tz + tt, root + rz + thick]
	var centre := Vector3.ZERO
	for v in p:
		centre += v
	centre /= 8.0
	var faces: Array = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
	for f: Array in faces:
		var a := p[int(f[0])]
		var b := p[int(f[1])]
		var c := p[int(f[2])]
		var d := p[int(f[3])]
		PropMeshes._quad(st, a, b, c, d, color, (a + b + c + d) / 4.0 - centre)


## A box at a world `centre`, turned by `basis` about that centre.
static func _box_at(st: SurfaceTool, centre: Vector3, basis: Basis, half: Vector3, color: Color) -> void:
	PropMeshes._box_rotated(st, basis, basis.inverse() * centre, half, color)


## A boat hull from a convex deck outline in XZ. `rings` are (y, x scale,
## z scale) from the keel up; `colors` has one colour per band between rings.
## The bottom and the deck (top ring) are capped.
static func _hull(st: SurfaceTool, outline: Array[Vector2], rings: Array[Vector3], colors: Array[Color], deck: Color) -> void:
	var n := outline.size()
	var centre := Vector2.ZERO
	for p in outline:
		centre += p
	centre /= n
	var levels: Array[PackedVector3Array] = []
	for r in rings:
		var pts := PackedVector3Array()
		for p in outline:
			pts.append(Vector3(centre.x + (p.x - centre.x) * r.y, r.x, centre.y + (p.y - centre.y) * r.z))
		levels.append(pts)
	for b in rings.size() - 1:
		var lo := levels[b]
		var hi := levels[b + 1]
		for k in n:
			var j := (k + 1) % n
			var e := outline[j] - outline[k]
			var side := Vector2(e.y, -e.x)
			if side.dot((outline[j] + outline[k]) * 0.5 - centre) < 0.0:
				side = -side
			PropMeshes._quad(st, lo[k], lo[j], hi[j], hi[k], colors[b], Vector3(side.x, 0, side.y))
	var bottom := levels[0]
	var top := levels[levels.size() - 1]
	var cb := Vector3(centre.x, rings[0].x, centre.y)
	var ct := Vector3(centre.x, rings[rings.size() - 1].x, centre.y)
	for k in n:
		var j := (k + 1) % n
		PropMeshes._tri(st, cb, bottom[k], bottom[j], colors[0].darkened(0.2), 0.0, Vector3.DOWN)
		PropMeshes._tri(st, ct, top[k], top[j], deck, 0.0, Vector3.UP)


## A flat window: half extents `u` and `v` round `centre`, facing `out`.
static func _window(st: SurfaceTool, centre: Vector3, u: Vector3, v: Vector3, color: Color, out: Vector3) -> void:
	var c := centre + out.normalized() * 0.03
	PropMeshes._quad(st, c - u - v, c + u - v, c + u + v, c - u + v, color, out)


## A flat disc (polygon) of radius vectors `u`, `v` round `centre`, facing `out`.
static func _fan(st: SurfaceTool, centre: Vector3, u: Vector3, v: Vector3, sides: int, color: Color, out: Vector3) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		PropMeshes._tri(st, centre, centre + u * cos(a0) + v * sin(a0), centre + u * cos(a1) + v * sin(a1), color, 0.0, out)


## A flat ring between `inner` (a fraction) and the full radius vectors.
static func _ring(st: SurfaceTool, centre: Vector3, u: Vector3, v: Vector3, inner: float, sides: int, color: Color, out: Vector3) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var o0 := u * cos(a0) + v * sin(a0)
		var o1 := u * cos(a1) + v * sin(a1)
		PropMeshes._quad(st, centre + o0 * inner, centre + o0, centre + o1, centre + o1 * inner, color, out)


## A flat star with `points` points, the first pointing along `v`.
static func _star(st: SurfaceTool, centre: Vector3, u: Vector3, v: Vector3, points: int, inner: float, color: Color, out: Vector3) -> void:
	var n := points * 2
	for k in n:
		var a0 := PI / 2.0 + TAU * k / n
		var a1 := PI / 2.0 + TAU * (k + 1) / n
		var r0 := 1.0 if k % 2 == 0 else inner
		var r1 := 1.0 if (k + 1) % 2 == 0 else inner
		PropMeshes._tri(st, centre, centre + (u * cos(a0) + v * sin(a0)) * r0, centre + (u * cos(a1) + v * sin(a1)) * r1, color, 0.0, out)


## A flat heart about 2u wide and 2v tall, point down.
static func _heart(st: SurfaceTool, centre: Vector3, u: Vector3, v: Vector3, color: Color, out: Vector3) -> void:
	var n := 20
	var pts: Array[Vector3] = []
	for k in n:
		var t := TAU * k / n
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(centre + u * (x / 16.0) + v * ((y + 2.5) / 14.5))
	var mid := centre + v * (0.5 / 14.5)
	for k in n:
		PropMeshes._tri(st, mid, pts[k], pts[(k + 1) % n], color, 0.0, out)


## A smiling face of radius |u| facing `out`, lifted `lift` off its backing.
static func _smiley(st: SurfaceTool, centre: Vector3, u: Vector3, v: Vector3, out: Vector3, lift: float) -> void:
	var o := out.normalized()
	_fan(st, centre + o * lift, u, v, 14, YELLOW, out)
	var dark := Color("3a2f2a")
	var f := centre + o * lift * 2.0
	for sx: float in [-1.0, 1.0]:
		_fan(st, f + u * 0.33 * sx + v * 0.25, u * 0.11, v * 0.15, 6, dark, out)
	var segs := 6
	for k in segs:
		var a0 := deg_to_rad(205.0 + 130.0 * k / segs)
		var a1 := deg_to_rad(205.0 + 130.0 * (k + 1) / segs)
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		PropMeshes._quad(st, f + d0 * 0.48, f + d0 * 0.62, f + d1 * 0.62, f + d1 * 0.48, dark, out)


## An octahedron of radius `r`: lamps, lights, heads and pebbles (8 triangles).
static func _gem(st: SurfaceTool, centre: Vector3, r: float, color: Color) -> void:
	var tips: Array[Vector3] = [Vector3.UP * r, Vector3.DOWN * r]
	var ring: Array[Vector3] = [Vector3.RIGHT * r, Vector3.BACK * r, Vector3.LEFT * r, Vector3.FORWARD * r]
	for t in tips:
		for k in 4:
			var a := ring[k]
			var b := ring[(k + 1) % 4]
			var shade := color if t.y > 0.0 else color.darkened(0.12)
			PropMeshes._tri(st, centre + t, centre + a, centre + b, shade, 0.0, t + a + b)
