class_name DubaiLandmarks
## The Dubai set pieces (content plan Part C), at sunset: a very tall
## square tower narrowing in even steps that the start straight points at,
## a palm-shaped island reaching out from the shore beside that straight,
## and a hotel of stacked round "pebble" floors on its own island out at
## sea. Stylised and invented, a few big shapes, not copies of any real
## building. Local space: the road runs along Z, +X is left.

const GLASS := Color("9fb8cc")
const GLASS_LIGHT := Color("c8dae6")
const STEEL := Color("dde4ea")
const SAND := Color("ecd2a0")
const SAND_DARK := Color("dcbc86")
const SAIL := Color("f6f4ee")
const ROCK := Color("b9a27a")

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5


## The hero: a square glass tower about 225 m tall that narrows in six
## even steps, a pale band at every step, a round lantern on top and a short
## mast. Seen from the causeway straight far across the water. Generic on
## purpose: a square plan with equal, symmetric setbacks.
static func needle_tower(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var tiers := 6
	var tier_h := 32.0
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		var y := 0.0
		for k in tiers:
			var half := 20.0 - k * 2.8
			var c := GLASS if k % 2 == 0 else GLASS_LIGHT
			LandmarkMeshes.box(st, Vector3(0, y + tier_h / 2.0, 0) * s, Vector3(half, tier_h / 2.0, half) * s, c)
			LandmarkMeshes.box(st, Vector3(0, y + tier_h, 0) * s, Vector3(half + 0.6, 0.8, half + 0.6) * s, STEEL)
			if detail:
				# Pale floor lines on each face, every 8 m.
				for f in range(1, 4):
					var yy := y + f * 8.0
					LandmarkMeshes.box(st, Vector3(0, yy, 0) * s, Vector3(half + 0.15, 0.3, half + 0.15) * s, GLASS_LIGHT.lightened(0.15))
			y += tier_h
		# A round lantern and a short mast.
		PropMeshes._frustum(st, Vector3(0, y, 0) * s, 3.4 * s, 3.0 * s, 9.0 * s, 10 if detail else 6, GLASS_LIGHT, 0.0)
		PropMeshes._frustum(st, Vector3(0, y + 9.0, 0) * s, 3.6 * s, 0.0, 2.0 * s, 10 if detail else 6, STEEL, 0.0)
		LandmarkMeshes.strut(st, Vector3(0, y + 10.0, 0) * s, Vector3(0, y + 24.0, 0) * s, 0.4 * s, STEEL)
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": [Vector3(0, 0, 32.0 * s)]}


## A palm-shaped island out in the sea: a sandy causeway trunk running out
## from the shore (-Z), a crown of sandy fronds with palms fanning away from
## it, and a thin crescent of sand round the crown. Place it in the sea with
## the trunk pointing at the road.
static func palm_causeway(size: float, _clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var k := 0
	# The trunk: a causeway from the shore (-Z) out to the crown.
	for t in 9:
		var p := Vector2(0.0, lerpf(-80.0, -6.0, t / 8.0)) * s
		PropMeshes._blob(st, Vector3(p.x, 0.0, p.y), Vector3(4.5, 0.5, 6.0) * s, SAND if t % 2 else SAND_DARK, 0.0, 6100 + k, 0.08, true)
		feet.append(Vector3(p.x, p.y, 6.0 * s))
		k += 1
	# The crown: fronds fanning out away from the shore, with palms.
	for f in 7:
		var a := deg_to_rad(lerpf(15.0, 165.0, f / 6.0))
		var dir := Vector2(cos(a), sin(a))
		for t in 6:
			var p := dir * (6.0 + t * 7.0) * s
			PropMeshes._blob(st, Vector3(p.x, 0.0, p.y), Vector3(4.0, 0.5, 4.0) * s, SAND if (t + f) % 2 else SAND_DARK, 0.0, 6100 + k, 0.1, true)
			if t == 3 or (t == 5 and f % 2 == 0):
				CairoLandmarks._palm(st, Vector3(p.x, 0.3 * s, p.y), (7.0 + (k % 3)) * s, k)
			k += 1
	# A thin crescent round the crown.
	for c in 18:
		var a := deg_to_rad(lerpf(-15.0, 195.0, c / 17.0))
		var p := Vector2(cos(a), sin(a)) * 60.0 * s
		PropMeshes._blob(st, Vector3(p.x, 0.0, p.y), Vector3(6.5, 0.5, 6.5) * s, SAND_DARK if c % 2 else SAND, 0.0, 6100 + k, 0.08, true)
		k += 1
	feet.append(Vector3(0.0, 20.0 * s, 66.0 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}


## A hotel of stacked round floors on its own round island, each floor
## block shifted a little from the one below like a pile of pebbles, with
## glass bands and a green roof garden, standing far out across the water.
static func pebble_hotel(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3.ZERO, 40.0 * s, 36.0 * s, 2.0 * s, 16, ROCK, 0.0)
	PropMeshes._blob(st, Vector3(0, 2.0, 0) * s, Vector3(34.0, 1.0, 34.0) * s, SAND, 0.0, 6200, 0.05, true)
	var y := 2.0
	var stack := [[24.0, 16.0, Vector2(0, 0)], [21.0, 15.0, Vector2(4, -3)], [19.0, 15.0, Vector2(-2, -6)],
		[16.0, 14.0, Vector2(-5, -1)], [13.0, 12.0, Vector2(-1, 3)], [9.0, 10.0, Vector2(2, 1)]]
	var top := Vector3.ZERO
	for k in stack.size():
		var r: float = stack[k][0]
		var h: float = stack[k][1]
		var off: Vector2 = stack[k][2]
		var base := Vector3(off.x, y, off.y)
		# A rounded block: a short flare out, a straight glass-banded wall, a
		# short tuck in.
		PropMeshes._frustum(st, base * s, (r - 2.0) * s, r * s, 2.0 * s, 14, SAIL.darkened(0.05), 0.0)
		PropMeshes._frustum(st, (base + Vector3(0, 2.0, 0)) * s, r * s, r * s, (h - 4.0) * 0.45 * s, 14, SAIL, 0.0)
		PropMeshes._frustum(st, (base + Vector3(0, 2.0 + (h - 4.0) * 0.45, 0)) * s, (r + 0.2) * s, (r + 0.2) * s, (h - 4.0) * 0.2 * s, 14, GLASS, 0.0)
		PropMeshes._frustum(st, (base + Vector3(0, 2.0 + (h - 4.0) * 0.65, 0)) * s, r * s, r * s, (h - 4.0) * 0.35 * s, 14, SAIL, 0.0)
		PropMeshes._frustum(st, (base + Vector3(0, h - 2.0, 0)) * s, r * s, (r - 2.0) * s, 2.0 * s, 14, SAIL.darkened(0.05), 0.0)
		y += h
		top = Vector3(off.x, y, off.y)
	PropMeshes._blob(st, top * s, Vector3(6.0, 3.0, 6.0) * s, Color("5f9a4e"), 0.0, 6210, 0.15, true)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [Vector3(0, 0, 42.0 * s)]}
