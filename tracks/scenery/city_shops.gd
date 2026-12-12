class_name CityShops
## Offices, restaurants and shops for the city frontage (gameplay review G6),
## so a city street is more than a row of homes. One office and one place
## to eat per city, each in that city's style: a Paris bistro with a terrace,
## a London corner pub with a hanging sign, a New York diner, a Tokyo noodle
## bar under cloth curtains, a Rome trattoria under a vine pergola, and so on.
##
## Signs are pictures (a cup, a bowl, a pizza slice, a fish), never words, so
## a child who can't read still gets them. Every shape is invented: no brand,
## logo or real building. Built like CityProps: flat faces, sRGB vertex
## colours, and pure white (Color.WHITE) on the parts prop.gdshader tints per
## instance (awnings, parasols, some walls). Self-lit parts (night windows,
## lit signs) use PropMeshes.glow and never change, so nothing flashes.
## Fronts face -Z, 12 m wide and 10 m deep, centred on the origin.

const HD := 5.0
## Off-white that is never tinted (pure white is the tint marker).
const CREAM := Color("fbf8ef")
const DOOR := Color("3a3330")
const DARK_GLASS := Color("2e3d4c")
const SHOP_GLASS := Color("5d7a8f")
const LIT := Color("ffe9a8")
const IRON := Color("2f3640")
const ROOF_PLANT := Color("9aa3ab")
const TABLE := Color("6b5444")
const LEAF := Color("4f8a3c")
const LEAF_LIGHT := Color("6fae4c")
const POT := Color("b8603e")

## The picture signs _icon() can draw.
const ICONS: Array[StringName] = [&"cup", &"bowl", &"pizza", &"burger", &"fish", &"juice", &"sweets"]

## Glass-front office styles.
enum Office { CURTAIN, BANDED, FINS }
## Office tops.
enum Crown { FLAT, SETBACK, SLANT, LANTERN }
## Restaurant awnings.
enum Awning { STRIPES, CANOPY, CLOTH, ARCHES, PERGOLA }
## Restaurant roofs.
enum Roof { PARAPET, TILES }


static func get_mesh(id: String) -> Mesh:
	match id:
		# Paris: a stone-based glass office with a zinc top floor; a bistro.
		"paris_office": return office(4, Office.CURTAIN, Crown.SETBACK, Color("efe4cc"), Color("6f8aa0"), Color("e9e2d2"), 0)
		"paris_bistro": return restaurant(4, Color("efe4cc"), Awning.STRIPES, Roof.PARAPET, &"cup", Color("2f6b4f"), true, 0)
		# London: a glass office on a brick base; a corner pub.
		"london_office": return office(8, Office.CURTAIN, Crown.SLANT, Color("9c4a34"), Color("7d97ab"), Color("d9dde0"), 0)
		"london_pub": return pub()
		# New York: a chrome diner and a brick pizza place.
		"new_york_diner": return diner()
		"new_york_pizza": return restaurant(4, Color("8a4b38"), Awning.CANOPY, Roof.PARAPET, &"pizza", Color("2f6b4f"), false, 1)
		# Tokyo at night: a dark tower with lit floors; a noodle bar.
		"tokyo_office": return office(9, Office.CURTAIN, Crown.LANTERN, Color("3a3f4a"), Color("27313d"), Color("5a6472"), 2)
		"tokyo_noodles": return restaurant(2, Color("6b4a33"), Awning.CLOTH, Roof.TILES, &"bowl", Color("b8322b"), false, 2)
		# Sydney: an office with sun shades; a fish-and-chip shop.
		"sydney_office": return office(5, Office.FINS, Crown.FLAT, Color("e8e4da"), Color("8fb4c8"), Color("f4f1e8"), 0)
		"sydney_fish": return restaurant(2, Color.WHITE, Awning.STRIPES, Roof.PARAPET, &"fish", Color("2a7fa6"), true, 0)
		# Rome: a travertine office with ribbon windows; a trattoria.
		"rome_office": return office(3, Office.BANDED, Crown.FLAT, Color("e6dcc6"), Color("4b5a63"), Color("d8ccb2"), 0)
		"rome_trattoria": return restaurant(3, Color("d98f52"), Awning.PERGOLA, Roof.TILES, &"pizza", Color("4f7a52"), true, 0)
		# Cairo at golden hour: a sand office with green glass; a tea house.
		"cairo_office": return office(5, Office.BANDED, Crown.FLAT, Color("d9b98a"), Color("3f6b5e"), Color("c9a674"), 1)
		"cairo_tea": return restaurant(2, Color("e3c79a"), Awning.ARCHES, Roof.PARAPET, &"cup", Color("2f6b6b"), true, 1)
		# Dubai at sunset: an office with tall sun fins; a juice cafe.
		"dubai_office": return office(6, Office.FINS, Crown.SLANT, Color("f2ece0"), Color("5f8fa8"), Color("e6dcc8"), 1)
		"dubai_cafe": return restaurant(2, Color("f2ece0"), Awning.ARCHES, Roof.PARAPET, &"juice", Color("2a7f8f"), true, 1)
		# Agra at sunrise: a sandstone office with stone screens; a sweet shop.
		"agra_office": return office(3, Office.FINS, Crown.FLAT, Color("b8664a"), Color("4b5a63"), Color("e8d3b0"), 1)
		"agra_sweets": return restaurant(2, Color("c97a55"), Awning.CANOPY, Roof.PARAPET, &"sweets", Color("a8336a"), false, 1)
		# Mumbai at night: a glass office with lit floors; a chai cafe.
		"mumbai_office": return office(7, Office.CURTAIN, Crown.FLAT, Color("cfc6b8"), Color("2b3a48"), Color("e8e0d0"), 2)
		"mumbai_chai": return restaurant(3, Color.WHITE, Awning.STRIPES, Roof.PARAPET, &"cup", Color("8a3d6b"), false, 2)
		# Rio: a white office on stilts with sun screens; a juice bar.
		"rio_office": return office(5, Office.FINS, Crown.FLAT, Color("f4f1e8"), Color("6f9ab0"), Color("f4f1e8"), 0, true)
		"rio_juice": return restaurant(2, Color.WHITE, Awning.CANOPY, Roof.PARAPET, &"juice", Color("2a9d6f"), true, 0)
		# San Francisco: a glass office with a slanted top; a seafood shack.
		"san_francisco_office": return office(9, Office.CURTAIN, Crown.SLANT, Color("c9c3b6"), Color("7f9aae"), Color("e4e0d6"), 0)
		"san_francisco_seafood": return restaurant(2, Color.WHITE, Awning.CANOPY, Roof.TILES, &"fish", Color("2c5d7c"), false, 0)
	return null


# --- Offices -------------------------------------------------------------------

## An office building `floors` storeys over a lobby: a stone base with glass
## doors and an entrance canopy, then glass in one of three styles (a full
## glass front with a grid of light frames, ribbon windows between solid
## bands, or tall sun fins), and a crown. `lit` 0 is day, 1 dusk (the lobby
## glows), 2 night (most windows glow). `stilts` lifts the block on columns
## over an open, shaded ground floor.
static func office(floors: int, style: Office, crown: Crown, base: Color, glass: Color, frame: Color, lit: int, stilts := false) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := 6.0
	var lobby := 4.6
	var storey := 3.6
	var top := lobby + storey * floors
	var inset := 0.3
	# Lobby: a stone base with a glass front, or open columns on stilts.
	if stilts:
		PropMeshes._box(st, Vector3(0, lobby / 2.0, 1.0), Vector3(hw - 1.5, lobby / 2.0, HD - 1.0), SHOP_GLASS.darkened(0.2))
		for x: float in [-hw + 0.6, -2.0, 2.0, hw - 0.6]:
			PropMeshes._box(st, Vector3(x, lobby / 2.0, -HD + 0.6), Vector3(0.35, lobby / 2.0, 0.35), base.darkened(0.08))
	else:
		PropMeshes._box(st, Vector3(0, lobby / 2.0, 0), Vector3(hw, lobby / 2.0, HD), base)
		PropMeshes.glow = 1.0 if lit > 0 else 0.0
		PropMeshes._box(st, Vector3(0, 1.9, -HD - 0.03), Vector3(hw - 1.0, 1.6, 0.03), LIT if lit > 0 else SHOP_GLASS)
		PropMeshes.glow = 0.0
		# Revolving-door frame and a thin entrance canopy.
		PropMeshes._box(st, Vector3(0, 1.3, -HD - 0.06), Vector3(1.1, 1.3, 0.04), DOOR)
	PropMeshes._box(st, Vector3(0, 3.6, -HD - 1.0), Vector3(2.6, 0.1, 1.0), frame.darkened(0.15))
	# The office floors.
	var body_bottom := lobby
	PropMeshes._box(st, Vector3(0, (body_bottom + top) / 2.0, 0), Vector3(hw - inset, (top - body_bottom) / 2.0, HD - inset), frame)
	var face := -HD + inset - 0.03
	var bays := 4
	var bay := (hw - inset) * 2.0 / bays
	match style:
		Office.CURTAIN:
			# One sheet of glass, then a light frame grid over it.
			PropMeshes._box(st, Vector3(0, (body_bottom + top) / 2.0, face), Vector3(hw - inset - 0.15, (top - body_bottom) / 2.0 - 0.15, 0.02), glass)
			for f in floors:
				var y := body_bottom + storey * f
				if lit == 2:
					for b in bays:
						if (b * 5 + f * 3) % 4 != 0:
							PropMeshes.glow = 1.0
							PropMeshes._box(st, Vector3(-hw + inset + bay * (b + 0.5), y + storey * 0.5, face - 0.02), Vector3(bay * 0.42, storey * 0.36, 0.01), LIT)
							PropMeshes.glow = 0.0
				PropMeshes._box(st, Vector3(0, y, face - 0.04), Vector3(hw - inset, 0.09, 0.04), frame)
			for b in range(1, bays):
				PropMeshes._box(st, Vector3(-hw + inset + bay * b, (body_bottom + top) / 2.0, face - 0.04), Vector3(0.07, (top - body_bottom) / 2.0, 0.04), frame)
		Office.BANDED:
			# Solid bands with a long ribbon of glass along each floor.
			for f in floors:
				var y := body_bottom + storey * f + storey * 0.55
				PropMeshes.glow = 1.0 if lit == 2 and f % 3 != 1 else 0.0
				PropMeshes._box(st, Vector3(0, y, face), Vector3(hw - inset - 0.5, storey * 0.27, 0.02), LIT if PropMeshes.glow > 0.0 else glass)
				PropMeshes.glow = 0.0
				for side: float in [-1.0, 1.0]:
					PropMeshes._box(st, Vector3(side * (hw - inset + 0.03), y, 0), Vector3(0.02, storey * 0.27, HD - inset - 0.8), glass)
		Office.FINS:
			# Glass behind a row of tall fins that shade it from the sun.
			PropMeshes._box(st, Vector3(0, (body_bottom + top) / 2.0, face), Vector3(hw - inset - 0.15, (top - body_bottom) / 2.0 - 0.15, 0.02), glass)
			var fins := 9
			for k in fins:
				var x := -hw + inset + 0.2 + (hw - inset - 0.2) * 2.0 * k / (fins - 1)
				PropMeshes._box(st, Vector3(x, (body_bottom + top) / 2.0, face - 0.45), Vector3(0.12, (top - body_bottom) / 2.0, 0.45), frame)
			for f in range(0, floors + 1, 2):
				PropMeshes._box(st, Vector3(0, body_bottom + storey * f, face - 0.3), Vector3(hw - inset, 0.1, 0.3), frame.darkened(0.06))
	# Side windows in a plain grid (seen when the road bends).
	if style != Office.BANDED:
		for side: float in [-1.0, 1.0]:
			PropMeshes._box(st, Vector3(side * (hw - inset + 0.03), (body_bottom + top) / 2.0, 0), Vector3(0.02, (top - body_bottom) / 2.0 - 0.3, HD - inset - 0.6), glass.darkened(0.1))
	# Crown.
	match crown:
		Crown.FLAT:
			PropMeshes._box(st, Vector3(0, top + 0.3, 0), Vector3(hw - inset + 0.1, 0.3, HD - inset + 0.1), frame.darkened(0.08))
			PropMeshes._box(st, Vector3(1.5, top + 1.3, 1.5), Vector3(2.0, 0.8, 1.6), ROOF_PLANT)
		Crown.SETBACK:
			PropMeshes._box(st, Vector3(0, top + 1.8, 0.8), Vector3(hw - 1.4, 1.8, HD - 1.6), Color("7d8b99"))
			PropMeshes._box(st, Vector3(0, top + 1.8, -HD + 2.38), Vector3(hw - 1.6, 1.0, 0.02), glass)
		Crown.SLANT:
			var lo := top
			var hi := top + 4.0
			PropMeshes._quad(st, Vector3(-hw + inset, lo, -HD + inset), Vector3(hw - inset, lo, -HD + inset), Vector3(hw - inset, hi, HD - inset), Vector3(-hw + inset, hi, HD - inset), glass.lightened(0.12), Vector3(0, 1, -1))
			for side: float in [-1.0, 1.0]:
				PropMeshes._tri(st, Vector3(side * (hw - inset), lo, -HD + inset), Vector3(side * (hw - inset), lo, HD - inset), Vector3(side * (hw - inset), hi, HD - inset), frame, 0.0, Vector3(side, 0, 0))
			PropMeshes._quad(st, Vector3(-hw + inset, lo, HD - inset), Vector3(hw - inset, lo, HD - inset), Vector3(hw - inset, hi, HD - inset), Vector3(-hw + inset, hi, HD - inset), frame, Vector3.BACK)
		Crown.LANTERN:
			PropMeshes._box(st, Vector3(0, top + 0.3, 0), Vector3(hw - inset + 0.1, 0.3, HD - inset + 0.1), frame)
			PropMeshes._box(st, Vector3(0, top + 2.0, 0.5), Vector3(2.4, 1.4, 2.4), frame.darkened(0.15))
			# A steady red roof light, as on the city's other tall blocks.
			PropMeshes.glow = 1.0
			PropMeshes._box(st, Vector3(hw - 1.0, top + 1.0, -HD + 1.0), Vector3(0.18, 0.18, 0.18), Color("ff5a4f"))
			PropMeshes.glow = 0.0
	return CityProps._tint_white(st.commit())


# --- Places to eat -------------------------------------------------------------

## A restaurant over a shop floor: big windows and a door, an awning in the
## city's style, a round picture sign (`icon` on a `board` coloured disc)
## over the door, `floors` - 1 storeys of windows above and a roof. A white
## `wall` takes the per-instance tint. `terrace` sets tables (with parasols
## under STRIPES, CANOPY and ARCHES) out front. `lit` as in office().
static func restaurant(floors: int, wall: Color, awning: Awning, roof: Roof, icon: StringName, board: Color, terrace: bool, lit: int) -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := 6.0
	var shop := 4.4
	var storey := 3.2
	var top := shop + storey * (floors - 1)
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, HD), wall)
	# Shop front: two big windows either side of the door.
	PropMeshes.glow = 1.0 if lit > 0 else 0.0
	for side: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(side * 3.2, 1.75, -HD - 0.04), Vector3(2.2, 1.35, 0.03), LIT if lit > 0 else SHOP_GLASS)
	PropMeshes.glow = 0.0
	PropMeshes._box(st, Vector3(0, 1.3, -HD - 0.05), Vector3(0.75, 1.3, 0.04), DOOR)
	PropMeshes._box(st, Vector3(0, 0.15, -HD - 0.3), Vector3(hw, 0.15, 0.3), wall.darkened(0.12))
	# Upper floors.
	for f in range(1, floors):
		for b in 4:
			var x := -hw + 1.5 + 3.0 * b
			var y := shop + storey * (f - 1) + storey * 0.5
			if f == 1 and (b == 1 or b == 2):
				continue  # the sign hangs here
			var on := lit == 2 and (b + f * 3) % 3 != 0
			PropMeshes.glow = 1.0 if on else 0.0
			PropMeshes._box(st, Vector3(x, y, -HD - 0.04), Vector3(0.6, 0.85, 0.03), LIT if on else DARK_GLASS)
			PropMeshes.glow = 0.0
			PropMeshes._box(st, Vector3(x, y - 0.95, -HD - 0.1), Vector3(0.75, 0.08, 0.1), CREAM)
	_awning(st, awning, hw, shop)
	# The picture sign: a round board on the wall above the door.
	var sign_y := shop + 0.95
	PropMeshes.glow = 1.0 if lit > 0 else 0.0
	_sign(st, Vector3(0, sign_y, -HD - 0.1), 1.25, board, icon)
	PropMeshes.glow = 0.0
	_roof(st, roof, hw, top)
	if terrace:
		_terrace(st, awning != Awning.PERGOLA and awning != Awning.CLOTH)
	if awning == Awning.CLOTH:
		# Paper lanterns either side of the door, steadily lit.
		PropMeshes.glow = 1.0 if lit > 0 else 0.0
		for side: float in [-1.0, 1.0]:
			PropMeshes._frustum(st, Vector3(side * 1.4, 2.6, -HD - 0.5), 0.28, 0.34, 0.6, 8, Color("e0483c"), 0.0)
		PropMeshes.glow = 0.0
	return CityProps._tint_white(st.commit())


## A London corner pub: a dark green wooden front with gold trim, deep
## windows, a hanging picture sign on an iron bracket, flower boxes, and two
## floors of brick and sash windows over it.
static func pub() -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := 6.0
	var shop := 4.2
	var top := shop + 3.0 * 2
	var brick := Color("9c4a34")
	var green := Color("1f4d3a")
	var gold := Color("e2b04a")
	PropMeshes._box(st, Vector3(0, top / 2.0, 0), Vector3(hw, top / 2.0, HD), brick)
	PropMeshes._box(st, Vector3(0, shop / 2.0, -HD - 0.15), Vector3(hw, shop / 2.0, 0.15), green)
	PropMeshes._box(st, Vector3(0, shop - 0.45, -HD - 0.32), Vector3(hw - 0.2, 0.35, 0.03), green.darkened(0.25))
	PropMeshes._box(st, Vector3(0, shop - 0.05, -HD - 0.33), Vector3(hw, 0.06, 0.04), gold)
	for side: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(side * 3.3, 1.9, -HD - 0.32), Vector3(2.0, 1.2, 0.03), Color("4a3a22"))
		PropMeshes._box(st, Vector3(side * 3.3, 1.9, -HD - 0.34), Vector3(0.05, 1.2, 0.02), gold)
		# A flower box under each window.
		PropMeshes._box(st, Vector3(side * 3.3, 0.55, -HD - 0.55), Vector3(2.0, 0.18, 0.25), green.darkened(0.2))
		for k in 5:
			PropMeshes._blob(st, Vector3(side * 3.3 - 1.6 + 0.8 * k, 0.85, -HD - 0.55), Vector3(0.32, 0.25, 0.3), Color("d1497c") if k % 2 == 0 else Color("f2c14e"), 0.0, k + 3)
	PropMeshes._box(st, Vector3(0, 1.35, -HD - 0.33), Vector3(0.7, 1.35, 0.03), DOOR)
	for f in 2:
		for b in 4:
			var x := -hw + 1.5 + 3.0 * b
			var y := shop + 3.0 * f + 1.5
			PropMeshes._box(st, Vector3(x, y, -HD - 0.03), Vector3(0.62, 0.9, 0.03), CREAM)
			PropMeshes._box(st, Vector3(x, y, -HD - 0.06), Vector3(0.5, 0.78, 0.03), DARK_GLASS)
	PropMeshes._box(st, Vector3(0, top + 0.3, -HD + 0.2), Vector3(hw + 0.05, 0.3, 0.25), brick.darkened(0.1))
	# Hanging sign on a bracket at the left corner, swinging nowhere.
	PropMeshes._box(st, Vector3(-hw + 0.9, shop + 1.0, -HD - 0.9), Vector3(0.06, 0.06, 0.9), IRON)
	PropMeshes._box(st, Vector3(-hw + 0.9, shop + 0.1, -HD - 1.4), Vector3(0.8, 0.85, 0.04), gold)
	PropMeshes._box(st, Vector3(-hw + 0.9, shop + 0.1, -HD - 1.4), Vector3(0.72, 0.77, 0.06), green)
	_icon(st, &"cup", Vector3(-hw + 0.9, shop + 0.1, -HD - 1.47), 1.25)
	return CityProps._tint_white(st.commit())


## A long low chrome diner with a rounded roof, a band of windows, a teal
## stripe (kept off the players' red and blue), and a tall burger sign on a
## pole at one end.
static func diner() -> ArrayMesh:
	var st := PropMeshes._begin()
	var hw := 5.6
	var h := 3.6
	var chrome := Color("c9cfd6")
	var stripe := Color("2a9d8f")
	PropMeshes._box(st, Vector3(0, 0.3, 0), Vector3(hw, 0.3, HD - 1.0), Color("6b7480"))
	PropMeshes._box(st, Vector3(0, 0.6 + h / 2.0, 0), Vector3(hw, h / 2.0, HD - 1.0), chrome)
	# A shining band of windows with an awning lip.
	PropMeshes.glow = 1.0
	PropMeshes._box(st, Vector3(0, 2.6, -HD + 0.97), Vector3(hw - 0.6, 0.85, 0.03), LIT)
	PropMeshes.glow = 0.0
	for k in 8:
		PropMeshes._box(st, Vector3(-hw + 0.6 + (hw - 0.6) * 2.0 * k / 7.0, 2.6, -HD + 0.94), Vector3(0.06, 0.85, 0.03), chrome.darkened(0.15))
	PropMeshes._box(st, Vector3(0, 1.3, -HD + 0.95), Vector3(hw, 0.22, 0.04), stripe)
	PropMeshes._box(st, Vector3(0, 3.7, -HD + 0.95), Vector3(hw, 0.12, 0.04), stripe)
	PropMeshes._box(st, Vector3(2.2, 1.5, -HD + 0.94), Vector3(0.6, 1.2, 0.04), DOOR)
	# Rounded roof: a few flat strips bending from front to back.
	var steps := 5
	for k in steps:
		var a0 := PI * k / steps
		var a1 := PI * (k + 1) / steps
		var r := HD - 1.0
		var p0 := Vector3(0, 0.6 + h + sin(a0) * 1.0, -cos(a0) * r)
		var p1 := Vector3(0, 0.6 + h + sin(a1) * 1.0, -cos(a1) * r)
		PropMeshes._quad(st, Vector3(-hw, p0.y, p0.z), Vector3(hw, p0.y, p0.z), Vector3(hw, p1.y, p1.z), Vector3(-hw, p1.y, p1.z), chrome.lightened(0.1), Vector3(0, sin((a0 + a1) / 2.0), -cos((a0 + a1) / 2.0)))
	for side: float in [-1.0, 1.0]:
		PropMeshes._box(st, Vector3(side * hw, 0.6 + h + 0.5, 0), Vector3(0.05, 0.5, HD - 1.0), chrome)
	# Pole sign.
	PropMeshes._box(st, Vector3(hw - 0.5, 4.0, -HD + 0.3), Vector3(0.15, 4.0, 0.15), IRON)
	_sign(st, Vector3(hw - 0.5, 8.6, -HD + 0.1), 1.4, Color("2a6f8f"), &"burger")
	return CityProps._tint_white(st.commit())


# --- Parts ---------------------------------------------------------------------

static func _awning(st: SurfaceTool, awning: Awning, hw: float, shop: float) -> void:
	match awning:
		Awning.STRIPES:
			# A slanted cloth awning in tinted and cream stripes.
			var stripes := 12
			for k in stripes:
				var x0 := -hw + 0.3 + (hw - 0.3) * 2.0 * k / stripes
				var x1 := -hw + 0.3 + (hw - 0.3) * 2.0 * (k + 1) / stripes
				var c := Color.WHITE if k % 2 == 0 else CREAM
				PropMeshes._quad(st, Vector3(x0, shop - 0.5, -HD), Vector3(x1, shop - 0.5, -HD), Vector3(x1, shop - 1.1, -HD - 1.6), Vector3(x0, shop - 1.1, -HD - 1.6), c, Vector3(0, 1, -0.4))
				PropMeshes._quad(st, Vector3(x0, shop - 1.1, -HD - 1.6), Vector3(x1, shop - 1.1, -HD - 1.6), Vector3(x1, shop - 1.45, -HD - 1.6), Vector3(x0, shop - 1.45, -HD - 1.6), c.darkened(0.08), Vector3.FORWARD)
		Awning.CANOPY:
			PropMeshes._box(st, Vector3(0, shop - 0.75, -HD - 1.0), Vector3(hw - 0.2, 0.12, 1.0), Color.WHITE)
			PropMeshes._box(st, Vector3(0, shop - 0.95, -HD - 1.98), Vector3(hw - 0.2, 0.12, 0.04), Color.WHITE)
		Awning.CLOTH:
			# Short split curtains over the door and windows, and a tiled lip.
			for k in 6:
				var x := -hw + 1.2 + (hw - 1.2) * 2.0 * k / 5.0
				PropMeshes._box(st, Vector3(x, shop - 1.3, -HD - 0.2), Vector3(0.75, 0.55, 0.02), Color("23395b"))
			PropMeshes._quad(st, Vector3(-hw, shop - 0.2, -HD), Vector3(hw, shop - 0.2, -HD), Vector3(hw, shop - 0.6, -HD - 1.0), Vector3(-hw, shop - 0.6, -HD - 1.0), Color("3a3f4a"), Vector3(0, 1, -0.5))
		Awning.ARCHES:
			# A shaded arcade: pillars carrying pointed arches.
			var depth := 1.8
			for k in 5:
				var x := -hw + 0.3 + (hw - 0.3) * 2.0 * k / 4.0
				PropMeshes._box(st, Vector3(x, (shop - 0.6) / 2.0, -HD - depth), Vector3(0.28, (shop - 0.6) / 2.0, 0.28), CREAM)
			PropMeshes._box(st, Vector3(0, shop - 0.1, -HD - depth / 2.0), Vector3(hw, 0.5, depth / 2.0 + 0.28), CREAM)
			for k in 4:
				var x0 := -hw + 0.3 + (hw - 0.3) * 2.0 * k / 4.0 + 0.28
				var x1 := -hw + 0.3 + (hw - 0.3) * 2.0 * (k + 1) / 4.0 - 0.28
				var mid := (x0 + x1) / 2.0
				var z := -HD - depth - 0.29
				PropMeshes._tri(st, Vector3(x0, shop - 0.6, z), Vector3(mid, shop - 0.25, z), Vector3(x0, shop - 0.25, z), CREAM, 0.0, Vector3.FORWARD)
				PropMeshes._tri(st, Vector3(x1, shop - 0.6, z), Vector3(x1, shop - 0.25, z), Vector3(mid, shop - 0.25, z), CREAM, 0.0, Vector3.FORWARD)
		Awning.PERGOLA:
			# Posts and beams with a vine growing over them.
			var depth := 3.2
			for x: float in [-hw + 0.4, -2.0, 2.0, hw - 0.4]:
				PropMeshes._box(st, Vector3(x, 1.5, -HD - depth), Vector3(0.12, 1.5, 0.12), TABLE)
			PropMeshes._box(st, Vector3(0, 3.05, -HD - depth), Vector3(hw, 0.1, 0.1), TABLE)
			for k in 7:
				PropMeshes._box(st, Vector3(-hw + 0.4 + (hw - 0.4) * 2.0 * k / 6.0, 3.15, -HD - depth / 2.0), Vector3(0.07, 0.07, depth / 2.0), TABLE)
			for k in 6:
				PropMeshes._blob(st, Vector3(-hw + 1.0 + 2.0 * k, 3.35, -HD - 0.8 - (k % 3) * 0.9), Vector3(1.3, 0.35, 0.9), LEAF if k % 2 == 0 else LEAF_LIGHT, 0.0, 40 + k)


static func _roof(st: SurfaceTool, roof: Roof, hw: float, top: float) -> void:
	match roof:
		Roof.PARAPET:
			PropMeshes._box(st, Vector3(0, top + 0.35, -HD + 0.15), Vector3(hw + 0.05, 0.35, 0.2), CREAM)
		Roof.TILES:
			var tile := Color("b8603e")
			for side: float in [-1.0, 1.0]:
				PropMeshes._quad(st, Vector3(-hw - 0.3, top, side * (HD + 0.5)), Vector3(hw + 0.3, top, side * (HD + 0.5)), Vector3(hw + 0.3, top + 2.0, 0), Vector3(-hw - 0.3, top + 2.0, 0), tile, Vector3(0, 1, side))
			for side: float in [-1.0, 1.0]:
				PropMeshes._tri(st, Vector3(side * hw, top, -HD), Vector3(side * hw, top, HD), Vector3(side * hw, top + 2.0, 0), tile.darkened(0.15), 0.0, Vector3(side, 0, 0))


## Two or three small tables with chairs out front; `parasols` adds a
## tinted parasol over each.
static func _terrace(st: SurfaceTool, parasols: bool) -> void:
	var spots: Array[Vector3] = [Vector3(-3.6, 0, -HD - 2.2), Vector3(3.6, 0, -HD - 2.2)]
	if parasols:
		spots.append(Vector3(0, 0, -HD - 3.0))
	for at in spots:
		PropMeshes._frustum(st, at, 0.08, 0.08, 0.75, 5, IRON, 0.0)
		PropMeshes._frustum(st, at + Vector3.UP * 0.75, 0.5, 0.5, 0.05, 8, CREAM, 0.0)
		for side: float in [-1.0, 1.0]:
			PropMeshes._box(st, at + Vector3(side * 0.75, 0.25, 0), Vector3(0.22, 0.25, 0.22), TABLE)
		if parasols:
			PropMeshes._frustum(st, at + Vector3.UP * 0.8, 0.04, 0.04, 1.5, 4, CREAM, 0.0)
			PropMeshes._frustum(st, at + Vector3.UP * 2.1, 1.2, 0.0, 0.5, 8, Color.WHITE, 0.0)


## A round picture sign facing -Z: a dark rim, the board, and `icon` filling
## most of it.
static func _sign(st: SurfaceTool, at: Vector3, radius: float, board: Color, icon: StringName) -> void:
	_disc(st, at, radius * 1.1, board.darkened(0.35), 16)
	_disc(st, at - Vector3(0, 0, 0.02), radius, board, 16)
	_icon(st, icon, at - Vector3(0, 0, 0.05), radius * 1.5)


## A flat disc in the XY plane facing -Z.
static func _disc(st: SurfaceTool, centre: Vector3, radius: float, color: Color, sides: int, from := 0.0, to := TAU) -> void:
	for k in sides:
		var a0 := lerpf(from, to, float(k) / sides)
		var a1 := lerpf(from, to, float(k + 1) / sides)
		PropMeshes._tri(st, centre, centre + Vector3(cos(a0), sin(a0), 0) * radius, centre + Vector3(cos(a1), sin(a1), 0) * radius, color, 0.0, Vector3.FORWARD)


## A flat quad in the XY plane facing -Z, from corner a to b, c, d.
static func _flat(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, z: float, color: Color) -> void:
	PropMeshes._quad(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), Vector3(d.x, d.y, z), color, Vector3.FORWARD)


## A picture of `icon`, `size` metres across, centred on `at`, facing -Z.
## Layers step toward the viewer by a few millimetres so none fight.
static func _icon(st: SurfaceTool, icon: StringName, at: Vector3, size: float) -> void:
	var s := size / 2.0
	var x := at.x
	var y := at.y
	var z := at.z
	var z2 := z - 0.01
	var z3 := z - 0.02
	match icon:
		&"cup":
			# A cup on a saucer with two curls of steam.
			_flat(st, Vector2(x - s * 0.6, y + s * 0.3), Vector2(x + s * 0.45, y + s * 0.3), Vector2(x + s * 0.3, y - s * 0.45), Vector2(x - s * 0.45, y - s * 0.45), z, CREAM)
			_flat(st, Vector2(x + s * 0.4, y + s * 0.15), Vector2(x + s * 0.75, y + s * 0.15), Vector2(x + s * 0.75, y - s * 0.25), Vector2(x + s * 0.35, y - s * 0.25), z2, CREAM)
			_flat(st, Vector2(x + s * 0.45, y + s * 0.02), Vector2(x + s * 0.6, y + s * 0.02), Vector2(x + s * 0.6, y - s * 0.12), Vector2(x + s * 0.4, y - s * 0.12), z3, Color("6b4a33"))
			_flat(st, Vector2(x - s * 0.85, y - s * 0.45), Vector2(x + s * 0.7, y - s * 0.45), Vector2(x + s * 0.55, y - s * 0.6), Vector2(x - s * 0.7, y - s * 0.6), z, CREAM)
			for k in 2:
				var sx := x - s * 0.25 + s * 0.35 * k
				_flat(st, Vector2(sx, y + s * 0.85), Vector2(sx + s * 0.1, y + s * 0.85), Vector2(sx, y + s * 0.42), Vector2(sx - s * 0.1, y + s * 0.42), z, CREAM)
		&"bowl":
			# A noodle bowl with chopsticks and steam.
			_disc(st, Vector3(x, y, z2), s * 0.85, CREAM, 10, PI, TAU)
			_flat(st, Vector2(x - s * 0.85, y + s * 0.08), Vector2(x + s * 0.85, y + s * 0.08), Vector2(x + s * 0.85, y), Vector2(x - s * 0.85, y), z2, Color("e8c07a"))
			_disc(st, Vector3(x, y - s * 0.4, z3), s * 0.35, Color("c84a3c"), 8, PI * 1.1, PI * 1.9)
			_flat(st, Vector2(x + s * 0.1, y + s * 0.85), Vector2(x + s * 0.2, y + s * 0.9), Vector2(x + s * 0.75, y + s * 0.05), Vector2(x + s * 0.65, y), z3, Color("8b5e3c"))
			_flat(st, Vector2(x + s * 0.3, y + s * 0.9), Vector2(x + s * 0.4, y + s * 0.9), Vector2(x + s * 0.85, y + s * 0.08), Vector2(x + s * 0.75, y + s * 0.05), z3, Color("8b5e3c"))
			_flat(st, Vector2(x - s * 0.4, y + s * 0.75), Vector2(x - s * 0.3, y + s * 0.75), Vector2(x - s * 0.4, y + s * 0.2), Vector2(x - s * 0.5, y + s * 0.2), z, CREAM)
		&"pizza":
			# A slice, point down: crust along the top, two toppings.
			PropMeshes._tri(st, Vector3(x - s * 0.75, y + s * 0.55, z), Vector3(x + s * 0.75, y + s * 0.55, z), Vector3(x, y - s * 0.85, z), Color("f2c14e"), 0.0, Vector3.FORWARD)
			_flat(st, Vector2(x - s * 0.85, y + s * 0.8), Vector2(x + s * 0.85, y + s * 0.8), Vector2(x + s * 0.75, y + s * 0.5), Vector2(x - s * 0.75, y + s * 0.5), z2, Color("c98b4a"))
			_disc(st, Vector3(x - s * 0.2, y + s * 0.15, z2), s * 0.17, Color("b8402e"), 6)
			_disc(st, Vector3(x + s * 0.2, y - s * 0.15, z2), s * 0.15, Color("b8402e"), 6)
		&"burger":
			_disc(st, Vector3(x, y + s * 0.15, z), s * 0.8, Color("d9933e"), 10, 0.0, PI)
			_flat(st, Vector2(x - s * 0.85, y + s * 0.12), Vector2(x + s * 0.85, y + s * 0.12), Vector2(x + s * 0.8, y - s * 0.02), Vector2(x - s * 0.8, y - s * 0.02), z2, Color("6fae4c"))
			_flat(st, Vector2(x - s * 0.8, y - s * 0.02), Vector2(x + s * 0.8, y - s * 0.02), Vector2(x + s * 0.8, y - s * 0.3), Vector2(x - s * 0.8, y - s * 0.3), z2, Color("6b3f2a"))
			_flat(st, Vector2(x - s * 0.8, y - s * 0.3), Vector2(x + s * 0.8, y - s * 0.3), Vector2(x + s * 0.7, y - s * 0.55), Vector2(x - s * 0.7, y - s * 0.55), z, Color("d9933e"))
		&"fish":
			# A side-on fish facing left, with a tail and an eye.
			for k in 10:
				var a0 := TAU * k / 10.0
				var a1 := TAU * (k + 1) / 10.0
				PropMeshes._tri(st, Vector3(x - s * 0.1, y, z), Vector3(x - s * 0.1 + cos(a0) * s * 0.6, y + sin(a0) * s * 0.35, z), Vector3(x - s * 0.1 + cos(a1) * s * 0.6, y + sin(a1) * s * 0.35, z), Color("f2a65a"), 0.0, Vector3.FORWARD)
			PropMeshes._tri(st, Vector3(x + s * 0.4, y, z), Vector3(x + s * 0.9, y + s * 0.45, z), Vector3(x + s * 0.9, y - s * 0.45, z), Color("e07b39"), 0.0, Vector3.FORWARD)
			_disc(st, Vector3(x - s * 0.45, y + s * 0.08, z2), s * 0.08, IRON, 6)
		&"juice":
			# A tall glass with a straw and a slice of orange on the rim.
			_flat(st, Vector2(x - s * 0.4, y + s * 0.55), Vector2(x + s * 0.4, y + s * 0.55), Vector2(x + s * 0.3, y - s * 0.8), Vector2(x - s * 0.3, y - s * 0.8), z, Color("f28c3a"))
			_flat(st, Vector2(x + s * 0.05, y + s * 0.95), Vector2(x + s * 0.15, y + s * 0.95), Vector2(x + s * 0.05, y + s * 0.2), Vector2(x - s * 0.05, y + s * 0.2), z2, CREAM)
			_disc(st, Vector3(x - s * 0.45, y + s * 0.55, z2), s * 0.3, Color("f6c344"), 8)
		&"sweets":
			# Round sweets heaped in a little pyramid.
			for p: Vector2 in [Vector2(-0.45, -0.4), Vector2(0.45, -0.4), Vector2(0.0, 0.35)]:
				_disc(st, Vector3(x + p.x * s, y + p.y * s, z), s * 0.42, Color("f29a2e"), 10)
				_disc(st, Vector3(x + p.x * s - s * 0.12, y + p.y * s + s * 0.12, z2), s * 0.1, Color("ffd27a"), 6)
