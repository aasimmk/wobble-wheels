class_name LondonLandmarks
## The London set pieces (content plan Part C), stylised and low-poly: a
## clock tower with its long riverside hall, a twin-towered bridge the road
## crosses, a giant observation wheel and the river itself. Shapes a child
## recognises, not architectural copies. Local space: origin at ground
## level, -Z is the front (toward oncoming cars when snapped to the lap),
## the road runs along Z, +X is left of the road.

const STONE := Color("d9c79a")
const STONE_SHADE := Color("bfae82")
const STONE_DARK := Color("9f9068")
const ROOF := Color("5f6b73")
const ROOF_DARK := Color("4a545b")
const GOLD := Color("e0b84f")
const CLOCK := Color("f4efe0")
const HANDS := Color("2b2b2b")
const BRIDGE_BLUE := Color("6fa8c9")
const BRIDGE_STONE := Color("cdbf9d")
const WHEEL := Color("eef1f4")
const POD := Color("d6e6ef")
const EMBANK := Color("a99f8a")
const LAMP := Color("f6e7a1")

## Height of the raised road over the river at both ends (game/tracks/london.tscn).
const DECK := 4.0
## Road band a landmark keeps clear of: half the road (5.5) plus verge (4).
const BAND := 9.5
const RIVER_HALF := 12.0


## The hero: a tall square clock tower with a clock on every face and a
## pointed roof, and a long hall with rows of pinnacles beside it along +X.
static func clock_tower(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var w := 5.0
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		# Shaft, belfry, roof.
		PropMeshes._box(st, Vector3(0, 21, 0) * s, Vector3(w, 21, w) * s, STONE)
		PropMeshes._box(st, Vector3(0, 48, 0) * s, Vector3(w + 0.6, 6, w + 0.6) * s, STONE_SHADE)
		PropMeshes._box(st, Vector3(0, 55, 0) * s, Vector3(w + 0.2, 1.0, w + 0.2) * s, STONE)
		PropMeshes._frustum(st, Vector3(0, 56, 0) * s, (w + 0.4) * 1.41 * s, 0.0, 18.0 * s, 4, ROOF, 0.0)
		PropMeshes._frustum(st, Vector3(0, 73.5, 0) * s, 0.25 * s, 0.0, 4.0 * s, 4, GOLD, 0.0)
		# Clock faces on all four sides.
		for k in 4:
			var basis := Basis(Vector3.UP, PI / 2.0 * k)
			var out := basis * Vector3(0, 0, -1)
			var c := Vector3(0, 48, 0) + out * (w + 0.65)
			_disc(st, c * s, out, 4.3 * s, 16 if detail else 8, GOLD)
			_disc(st, (c + out * 0.06) * s, out, 3.8 * s, 16 if detail else 8, CLOCK)
			if detail:
				var right := basis * Vector3(1, 0, 0)
				# Hands at ten past ten.
				_hand(st, (c + out * 0.12) * s, (c + out * 0.12 + right * -1.8 + Vector3(0, 1.4, 0)) * s, out, 0.2 * s)
				_hand(st, (c + out * 0.12) * s, (c + out * 0.12 + right * 2.8 + Vector3(0, 1.6, 0)) * s, out, 0.14 * s)
		# Corner pinnacles round the roof.
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				PropMeshes._frustum(st, Vector3(cx * (w + 0.2), 56, cz * (w + 0.2)) * s, 0.6 * s, 0.0, 6.0 * s, 4, ROOF_DARK, 0.0)
		# The hall: a long block along +X with a steep roof.
		var hall := Vector3(42, 0, 0)
		PropMeshes._box(st, (hall + Vector3(0, 9, 0)) * s, Vector3(36, 9, 8) * s, STONE_SHADE)
		PropMeshes._quad(st, (hall + Vector3(-36, 18, -8)) * s, (hall + Vector3(36, 18, -8)) * s,
			(hall + Vector3(36, 23, 0)) * s, (hall + Vector3(-36, 23, 0)) * s, ROOF, Vector3(0, 1, -1))
		PropMeshes._quad(st, (hall + Vector3(-36, 18, 8)) * s, (hall + Vector3(36, 18, 8)) * s,
			(hall + Vector3(36, 23, 0)) * s, (hall + Vector3(-36, 23, 0)) * s, ROOF, Vector3(0, 1, 1))
		for end: float in [-1.0, 1.0]:
			PropMeshes._tri(st, (hall + Vector3(end * 36, 18, -8)) * s, (hall + Vector3(end * 36, 18, 8)) * s,
				(hall + Vector3(end * 36, 23, 0)) * s, STONE_SHADE, 0.0, Vector3(end, 0, 0))
		# A second, shorter tower at the hall's far end.
		PropMeshes._box(st, (hall + Vector3(40, 15, 0)) * s, Vector3(5, 15, 5) * s, STONE)
		PropMeshes._frustum(st, (hall + Vector3(40, 30, 0)) * s, 7.0 * s, 0.0, 6.0 * s, 4, ROOF, 0.0)
		if not detail:
			continue
		# Pinnacles along the hall's front and back, tall windows between.
		for i in 13:
			var x := hall.x - 33.0 + i * 5.5
			for z: float in [-8.2, 8.2]:
				PropMeshes._frustum(near, Vector3(x, 18, z) * s, 0.5 * s, 0.0, 4.0 * s, 4, STONE_DARK, 0.0)
				if i < 12:
					var wx := x + 2.75
					var face := signf(z)
					PropMeshes._quad(near, Vector3(wx - 1.0, 5, z + face * 0.05) * s, Vector3(wx + 1.0, 5, z + face * 0.05) * s,
						Vector3(wx + 1.0, 14, z + face * 0.05) * s, Vector3(wx - 1.0, 14, z + face * 0.05) * s, STONE_DARK, Vector3(0, 0, face))
		# Vertical ribs on the tower shaft.
		for k in 4:
			var basis := Basis(Vector3.UP, PI / 2.0 * k)
			for o: float in [-2.5, 0.0, 2.5]:
				LandmarkMeshes.box(near, basis * Vector3(o, 21, -w - 0.1) * s, Vector3(0.3, 19, 0.15) * s, STONE_SHADE, basis)
	var feet: Array[Vector3] = [Vector3(0, 0, 8.0 * s)]
	for i in 6:
		feet.append(Vector3((14.0 + i * 13.0) * s, 0, 10.0 * s))
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet}


## A twin-towered bridge over the raised road's river crossing: two stone
## towers straddle the road, joined high up by blue walkways. The lap turns
## right off both ends of the bridge, so nothing reaches past the towers,
## which stand wide enough to keep clear of the walls where the road bends.
static func bascule_bridge(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var leg_x := 15.0
	var towers: Array[float] = [-13.0, 13.0]
	var arch_y := DECK + 9.0
	var top := DECK + 30.0
	for z in towers:
		for side: float in [-1.0, 1.0]:
			var x := side * leg_x
			# A square stone tower on each side of the road, with turrets.
			PropMeshes._box(st, Vector3(x, top / 2.0, z) * s, Vector3(2.4, top / 2.0, 2.6) * s, BRIDGE_STONE)
			PropMeshes._frustum(st, Vector3(x, top, z) * s, 3.4 * s, 0.0, 6.0 * s, 4, ROOF, 0.0)
			for tx: float in [-1.0, 1.0]:
				for tz: float in [-1.0, 1.0]:
					var t := Vector3(x + tx * 2.3, top - 3.0, z + tz * 2.5)
					PropMeshes._frustum(st, t * s, 0.6 * s, 0.6 * s, 3.0 * s, 6, BRIDGE_STONE, 0.0)
					PropMeshes._frustum(st, (t + Vector3(0, 3.0, 0)) * s, 0.75 * s, 0.0, 2.2 * s, 6, ROOF_DARK, 0.0)
			# Narrow windows on the road-facing side.
			for y: float in [DECK + 6.0, DECK + 14.0, DECK + 21.0]:
				PropMeshes._box(st, Vector3(x - side * 2.42, y, z) * s, Vector3(0.05, 1.6, 0.5) * s, STONE_DARK)
		# The arch over the road between each tower pair.
		PropMeshes._box(st, Vector3(0, arch_y + 1.5, z) * s, Vector3(leg_x - 2.0, 1.5, 2.0) * s, BRIDGE_STONE)
	# High walkways joining the towers, both sides.
	for y: float in [top - 6.0, top - 9.0]:
		for side: float in [-1.0, 1.0]:
			LandmarkMeshes.box(st, Vector3(side * leg_x, y, 0) * s, Vector3(1.6, 0.7 if y > top - 7.0 else 0.4, 10.6) * s, BRIDGE_BLUE)
	for k in 9:
		var z := lerpf(-10.4, 10.4, k / 8.0)
		for side: float in [-1.0, 1.0]:
			LandmarkMeshes.strut(st, Vector3(side * leg_x, top - 9.0, z) * s, Vector3(side * leg_x, top - 6.0, z + 1.3) * s, 0.12 * s, BRIDGE_BLUE)
	var feet: Array[Vector3] = []
	for z in towers:
		for side: float in [-1.0, 1.0]:
			feet.append(Vector3(side * leg_x * s, z * s, 2.6 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet,
		"clearance": arch_y * s}


## A giant observation wheel facing the road (its disc in the local XY
## plane), on an A-frame on the right, with pods round the rim.
static func observation_wheel(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var r := 26.0
	var hub := Vector3(0, r + 3.0, 0)
	var n := 32
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		for depth: float in [-1.2, 1.2]:
			var p0 := hub + Vector3(cos(a0) * r, sin(a0) * r, depth)
			var p1 := hub + Vector3(cos(a1) * r, sin(a1) * r, depth)
			LandmarkMeshes.strut(st, p0 * s, p1 * s, 0.28 * s, WHEEL)
		if k % 2 == 0:
			var rim := hub + Vector3(cos(a0) * r, sin(a0) * r, 0)
			LandmarkMeshes.strut(st, (hub + Vector3(0, 0, -1.2)) * s, (rim + Vector3(0, 0, -1.2)) * s, 0.06 * s, WHEEL)
			LandmarkMeshes.strut(st, (hub + Vector3(0, 0, 1.2)) * s, (rim + Vector3(0, 0, 1.2)) * s, 0.06 * s, WHEEL)
			# A pod hangs on the front of the rim.
			PropMeshes._blob(st, (rim + Vector3(0, 0, -2.4)) * s, Vector3(1.5, 1.1, 1.0) * s, POD, 0.0, 1400 + k, 0.0)
	PropMeshes._frustum_between(st, (hub + Vector3(0, 0, -2.0)) * s, (hub + Vector3(0, 0, 2.0)) * s, 1.4 * s, 8, Color("9aa5ae"))
	# A-frame legs from the hub down to the ground behind the disc.
	for side: float in [-1.0, 1.0]:
		LandmarkMeshes.strut(st, (hub + Vector3(0, 0, 1.8)) * s, Vector3(side * 9.0, 0, 16.0) * s, 0.7 * s, WHEEL)
	LandmarkMeshes.strut(st, Vector3(-9, 0, 16) * s, Vector3(9, 0, 16) * s, 0.5 * s, WHEEL)
	# Boarding platform under the wheel.
	PropMeshes._box(st, Vector3(0, 1.2, -1.0) * s, Vector3(5.0, 1.2, 3.0) * s, Color("8e9aa3"))
	var feet: Array[Vector3] = [Vector3(0, -1.0 * s, 6.0 * s), Vector3(-9.0 * s, 16.0 * s, 2.0 * s), Vector3(9.0 * s, 16.0 * s, 2.0 * s), Vector3(0, 8.0 * s, 4.0 * s)]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}


## The river through the middle of the circuit, along local X, passing
## under both raised ends of the lap: stone embankments with lamps.
static func city_river(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var x0 := -185.0
	var x1 := 205.0
	# Embankment walls in pieces, broken where the lap crosses at both ends
	# (the bridges' own abutments stand there).
	var gaps: Array[Vector2] = [Vector2(-140.0, -110.0), Vector2(130.0, 160.0)]
	var a := x0
	for g in gaps:
		WaterKit.embankments(st, a * s, g.x * s, RIVER_HALF * s, EMBANK, 22.0 * s, LAMP)
		a = g.y
	WaterKit.embankments(st, a * s, x1 * s, RIVER_HALF * s, EMBANK, 22.0 * s, LAMP)
	var mat := WaterKit.water_material(Color("8aa8a0"), Color("4f716d"))
	## Life anchors: river boats and ducks, every 30 m or so along the water;
	## each length is how far a bow may go before 1 m short of a bridge gap or
	## the river's end.
	var anchors: Array[Dictionary] = []
	for p: Vector2 in [Vector2(-165, 19), Vector2(-85, 24), Vector2(-55, 54), Vector2(-25, 84), Vector2(5, 114),
			Vector2(35, 94), Vector2(65, 64), Vector2(95, 34), Vector2(115, 14), Vector2(182, 21)]:
		anchors.append({"at": Vector3(p.x * s, WaterKit.LEVEL, 0), "radius": (RIVER_HALF - 1.5) * s,
			"dir": Vector3.RIGHT, "length": p.y * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "crosses_road": true, "life_anchors": anchors,
		"footprints": WaterKit.river_footprints(x0 * s, x1 * s, RIVER_HALF * s, 2.0 * s),
		"extras": [{"name": "River", "mesh": WaterKit.river_water(x0 * s, x1 * s, RIVER_HALF * s), "material": mat}]}


## A flat disc facing `out`.
static func _disc(st: SurfaceTool, centre: Vector3, out: Vector3, r: float, sides: int, color: Color) -> void:
	var u := out.cross(Vector3.UP).normalized()
	var v := Vector3.UP
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		PropMeshes._tri(st, centre, centre + (u * cos(a0) + v * sin(a0)) * r, centre + (u * cos(a1) + v * sin(a1)) * r, color, 0.0, out)


## A clock hand: a thin flat bar from a to b, facing `out`.
static func _hand(st: SurfaceTool, a: Vector3, b: Vector3, out: Vector3, width: float) -> void:
	var side := (b - a).cross(out).normalized() * width
	PropMeshes._quad(st, a - side, b - side, b + side, a + side, HANDS, out)
