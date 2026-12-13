class_name SanFranciscoLandmarks
## The San Francisco set pieces (content plan Part C), on a foggy morning:
## an amber-orange suspension bridge the road drives across, its two towers
## (round legs leaning in, a round arch on top) straddling the road and the
## bay water running underneath, and a
## winding flower street zig-zagging down a terraced hill beside the road.
## Stylised and invented, a few big shapes, not copies. Local space: the
## road runs along Z, +X is left of the road.

## An amber orange of our own, well away from the red-orange of any real
## bridge paint.
const BRIDGE := Color("e3863a")
const BRIDGE_DARK := Color("b8652a")
const CONCRETE := Color("b8b4ac")
const PAVING := Color("c46a4a")
const HEDGE := Color("4f8a3e")
const FLOWERS := [Color("f28cb1"), Color("f6d55c"), Color("e8574a"), Color("c38de0"), Color("fbf8ef")]
const HOUSE := [Color("f2d2a0"), Color("bfe0d8"), Color("f2b6c8"), Color("c8d4f2")]
const ROOF := Color("6a5a5a")

## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5
## Height of the road deck where it crosses (game/tracks/san_francisco.tscn).
const BRIDGE_DECK := 5.0


## The hero: a suspension bridge on the raised straight. Two towers stand
## astride the road, each two round legs outside the walls leaning gently
## in, tied by a plain cross beam far overhead and a round arch on top; two
## main cables sag between the tower tops and down to the ends, with hangers
## to the deck girders, and bay water runs underneath.
static func red_bridge(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var leg_x := BAND + 2.5
	var top_x := leg_x - 1.2
	var tower_z := 32.0
	var tower_h := 62.0
	var end_z := 70.0
	var lowest := INF
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		var sides := 8 if detail else 5
		for tz: float in [-tower_z, tower_z]:
			for side: float in [-1.0, 1.0]:
				var mid := Vector3(side * lerpf(leg_x, top_x, 0.5), tower_h * 0.5, tz)
				PropMeshes._frustum_between(st, Vector3(side * leg_x, 0, tz) * s, mid * s, 1.7 * s, sides, BRIDGE)
				PropMeshes._frustum_between(st, mid * s, Vector3(side * top_x, tower_h, tz) * s, 1.3 * s, sides, BRIDGE)
				PropMeshes._frustum(st, Vector3(side * top_x, tower_h, tz) * s, 1.6 * s, 0.6 * s, 2.0 * s, sides, BRIDGE_DARK, 0.0)
			# One plain cross beam high over the road, and a round arch on top.
			LandmarkMeshes.box(st, Vector3(0, 34.0, tz) * s, Vector3(lerpf(leg_x, top_x, 34.0 / tower_h), 1.2, 1.0) * s, BRIDGE_DARK)
			lowest = minf(lowest, 34.0 - 1.2 - BRIDGE_DECK)
			ShapeKit.arch(st, Vector3(0, tower_h - 12.0, tz) * s, top_x * s, 9.0 * s, 1.4 * s, 2.0 * s, BRIDGE_DARK, 10 if detail else 5)
		# Main cables: tower top to tower top sagging to near the deck, and
		# down to anchors at each end.
		for side: float in [-1.0, 1.0]:
			var x := side * top_x
			var segs := 12 if detail else 6
			var prev := Vector3(x, tower_h, -tower_z)
			for k in segs + 1:
				var t := float(k) / segs
				var z := lerpf(-tower_z, tower_z, t)
				var y := BRIDGE_DECK + 7.0 + (tower_h - BRIDGE_DECK - 7.0) * pow(2.0 * t - 1.0, 2.0)
				var p := Vector3(x, y, z)
				if k > 0:
					LandmarkMeshes.strut(st, prev * s, p * s, 0.35 * s, BRIDGE)
					if detail and k < segs:
						LandmarkMeshes.strut(st, p * s, Vector3(x, BRIDGE_DECK, z) * s, 0.08 * s, BRIDGE_DARK)
				prev = p
			for end: float in [-1.0, 1.0]:
				LandmarkMeshes.strut(st, Vector3(x, tower_h, end * tower_z) * s, Vector3(x, BRIDGE_DECK, end * end_z) * s, 0.35 * s, BRIDGE)
				LandmarkMeshes.box(st, Vector3(x, BRIDGE_DECK / 2.0, end * end_z) * s, Vector3(2.0, BRIDGE_DECK / 2.0 + 0.5, 2.5) * s, CONCRETE)
			# Deck girder outside the wall.
			LandmarkMeshes.box(st, Vector3(side * (leg_x - 1.0), BRIDGE_DECK - 0.8, 0) * s, Vector3(0.9, 0.8, end_z) * s, BRIDGE_DARK)
	var feet: Array[Vector3] = []
	for tz: float in [-tower_z, tower_z]:
		for side: float in [-1.0, 1.0]:
			feet.append(Vector3(side * leg_x * s, tz * s, 2.4 * s))
	for end: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			feet.append(Vector3(side * leg_x * s, end * end_z * s, 2.5 * s))
	var bay := 26.0
	feet.append_array(WaterKit.river_footprints(-120.0 * s, 120.0 * s, bay * s, 1.0 * s))
	## Life anchors: open bay either side of the road, nearest first (the
	## frontage hides the rest from the run up to the bridge); each length is
	## how far a bow may go before the bay's end or the road.
	var anchors: Array[Dictionary] = []
	for x: float in [-23.0, 23.0, -34.0, 34.0, -62.0, 62.0, -95.0, 95.0]:
		anchors.append({"at": Vector3(x, WaterKit.LEVEL, 0) * s, "radius": (5.0 if absf(x) < 30.0 else 10.0 if absf(x) < 40.0 else 18.0) * s, "dir": Vector3.RIGHT,
			"length": maxf(minf(absf(x) - 20.0, 118.0 - absf(x)) - 1.0, 5.0) * s})
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"crosses_road": true, "clearance": lowest * s, "life_anchors": anchors,
		"extras": [{"name": "Bay", "mesh": WaterKit.river_water(-125.0 * s, 125.0 * s, bay * s),
			"material": WaterKit.water_material(Color("7fa8b0"), Color("3f6f80"))}]}


## A winding flower street on a terraced hill beside the road: stepped
## terraces climbing away from the road, a red-paved lane zig-zagging up
## between hedges and flower beds, and pastel houses along the top.
## Place it with side_offset so it sits off the road band; +X is the uphill
## side away from the road when turned with turn_degrees.
static func flower_street(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var steps := 6
	var half_w := 14.0
	for k in steps:
		var x0 := k * 6.0
		var h := 1.2 + k * 1.6
		LandmarkMeshes.box(st, Vector3(x0 + 3.0, h / 2.0, 0) * s, Vector3(3.0, h / 2.0, half_w) * s, CONCRETE.darkened(0.03 * k))
		# One zig of the lane across this terrace, with beds either side.
		var dir := 1.0 if k % 2 == 0 else -1.0
		LandmarkMeshes.box(st, Vector3(x0 + 3.0, h + 0.05, 0) * s, Vector3(1.2, 0.08, half_w - 2.0) * s, PAVING,
			Basis(Vector3.UP, dir * 0.35))
		for b in 3:
			var z := -half_w + 4.0 + b * 10.0
			LandmarkMeshes.box(st, Vector3(x0 + 1.2, h + 0.35, z) * s, Vector3(0.9, 0.35, 3.0) * s, HEDGE)
			PropMeshes._blob(st, Vector3(x0 + 4.6, h + 0.6, z - dir * 2.0) * s, Vector3(1.2, 0.6, 2.4) * s, FLOWERS[(k + b) % FLOWERS.size()], 0.0, 6900 + k * 3 + b, 0.25)
	# Pastel houses along the top.
	var top := 1.2 + steps * 1.6
	for k in 4:
		var z := -12.0 + k * 8.0
		var c: Color = HOUSE[k % HOUSE.size()]
		LandmarkMeshes.box(st, Vector3(steps * 6.0 + 5.0, top + 4.5, z) * s, Vector3(5.0, 4.5, 3.8) * s, c)
		PropMeshes._tri(st, Vector3(steps * 6.0, top + 9.0, z - 3.8) * s, Vector3(steps * 6.0, top + 9.0, z + 3.8) * s,
			Vector3(steps * 6.0, top + 12.0, z) * s, c.darkened(0.1), 0.0, Vector3.LEFT)
		PropMeshes._quad(st, Vector3(steps * 6.0, top + 9.0, z - 3.8) * s, Vector3(steps * 6.0, top + 12.0, z) * s,
			Vector3(steps * 6.0 + 10.0, top + 12.0, z) * s, Vector3(steps * 6.0 + 10.0, top + 9.0, z - 3.8) * s, ROOF, Vector3(0, 1, -1))
		PropMeshes._quad(st, Vector3(steps * 6.0, top + 9.0, z + 3.8) * s, Vector3(steps * 6.0, top + 12.0, z) * s,
			Vector3(steps * 6.0 + 10.0, top + 12.0, z) * s, Vector3(steps * 6.0 + 10.0, top + 9.0, z + 3.8) * s, ROOF, Vector3(0, 1, 1))
	var feet: Array[Vector3] = []
	for x in range(0, steps * 6 + 11, 10):
		for z: float in [-8.0, 8.0]:
			feet.append(Vector3((x + 3.0) * s, z * s, 8.0 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}
