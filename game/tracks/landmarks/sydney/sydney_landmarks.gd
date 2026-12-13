class_name SydneyLandmarks
## The Sydney set pieces (content plan Part C), on a sunny morning: a
## harbour scene with a small hall under three fanned white shells on a
## point, a big steel arch bridge across the harbour and a skyline of towers
## behind it; a second arch bridge carrying the road over an inlet; and a
## beach with umbrellas and a lifeguard hut. Stylised and invented: a few big
## shapes, not an architectural copy. The hall is kept small (about a third
## of any view it is in at most) and the bridge and skyline share the frame
## with it. Local space: the road runs along Z, +X is left of the road.

const SHELL := Color("f4f2ec")
const SHELL_SHADE := Color("dcd8cf")
const PODIUM := Color("c9a982")
const PODIUM_DARK := Color("a98b66")
const GLASS := Color("6f8fa8")
const STEEL := Color("7d8590")
const STEEL_DARK := Color("5f6670")
const GRANITE := Color("b9ad99")
const SAND := Color("efd9a7")
const UMBRELLAS := [Color("f6d55c"), Color("41b3a3"), Color("f28c8c"), Color("fbf8ef")]
const HUT := Color("4fa3e0")

## Height of the bridge deck on game/tracks/sydney.tscn.
const BRIDGE_DECK := 5.0
## Half the city road (5.5) plus the verge (4) plus the wall gap (1).
const BAND := 10.5


## Where the parts of the harbour scene stand, in the hero's own space. On
## game/tracks/sydney.tscn the node stands past the first bend, dead ahead of the
## start straight (looking along +X) with a clear view kept to it: the hall
## sits small on the near shore in the middle, the bridge spans the view
## behind it across the water and the skyline rises beyond.
const HALL_AT := Vector3(-75, 0, 0)
## The hall is drawn this much larger than its plan numbers, and its shells
## turned to open toward the start straight (-X), so they read face-on.
const HALL_SCALE := 1.5
const HALL_FACING := PI / 2.0
const HARBOUR_CENTRE := Vector3(40, 0, 0)
const HARBOUR_HALF := Vector2(102, 110)
const HARBOUR_BRIDGE_X := 70.0
const HARBOUR_BRIDGE_Z := Vector2(-85, 55)
const SKYLINE: Array[Vector4] = [
	Vector4(165, -70, 9, 62), Vector4(178, -48, 11, 96), Vector4(160, -24, 8, 74), Vector4(190, -2, 12, 118),
	Vector4(168, 20, 9, 68), Vector4(185, 42, 10, 88), Vector4(205, -30, 9, 58), Vector4(172, 64, 8, 54),
	Vector4(200, 26, 7, 46)]
const TOWER_COLORS := [Color("f1eee6"), Color("7fb4d0"), Color("d9d4c8"), Color("9cc3d8")]


## The hero: the harbour scene. A small hall on a low podium at the water's
## edge, roofed with three single shells fanned out at different angles and
## heights (no back-to-back pairs); harbour water beyond it; a big steel
## arch bridge spanning the harbour; and a cluster of towers on the far
## shore. The bridge and skyline stand well above the hall, so it never
## fills the view on its own.
static func shell_hall(size: float, clear: Callable) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var feet: Array[Vector3] = []
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		# The hall: a low podium and three fanned shells, tallest in the middle.
		var h := s * HALL_SCALE
		var at := HALL_AT * s
		LandmarkMeshes.box(st, at + Vector3(0, 1.6, 0) * h, Vector3(10.0, 1.6, 15.0) * h, PODIUM)
		LandmarkMeshes.box(st, at + Vector3(-12.0, 0.5, 0) * h, Vector3(2.0, 0.5, 9.0) * h, PODIUM_DARK)
		var fan := [[Vector3(1.0, 3.2, 7.5), 0.45, 12.0, 8.0], [Vector3(-1.0, 3.2, 0.0), 0.0, 19.0, 10.0], [Vector3(0.5, 3.2, -7.0), -0.5, 14.0, 7.0]]
		var k := 0
		for shell: Array in fan:
			_shell(st, at + shell[0] * h, 5.0 * h, shell[2] * h, shell[3] * h, -1.0, detail, k, HALL_FACING + shell[1])
			k += 1
		LandmarkMeshes.box(st, at + Vector3(6.0, 5.0, 0) * h, Vector3(0.2, 1.8, 9.0) * h, GLASS)
		_harbour_bridge(st, s, detail)
		# The skyline on the far shore.
		var t := 0
		for tower in SKYLINE:
			var c: Color = TOWER_COLORS[t % TOWER_COLORS.size()]
			var p := Vector3(tower.x, 0, tower.y)
			LandmarkMeshes.box(st, (p + Vector3(0, tower.w / 2.0, 0)) * s, Vector3(tower.z, tower.w / 2.0, tower.z * 0.8) * s, c)
			LandmarkMeshes.box(st, (p + Vector3(0, tower.w + 1.0, 0)) * s, Vector3(tower.z * 0.6, 1.0, tower.z * 0.5) * s, c.darkened(0.15))
			if detail:
				for band in range(1, int(tower.w / 14.0)):
					LandmarkMeshes.box(st, (p + Vector3(0, band * 14.0, 0)) * s, Vector3(tower.z + 0.15, 0.5, tower.z * 0.8 + 0.15) * s, c.darkened(0.12))
			t += 1
	# Footprints: the hall, the bridge's pylons, the towers and the harbour.
	feet.append(Vector3(HALL_AT.x * s, HALL_AT.z * s, 17.0 * s * HALL_SCALE))
	for z: float in [HARBOUR_BRIDGE_Z.x, HARBOUR_BRIDGE_Z.y]:
		feet.append(Vector3(HARBOUR_BRIDGE_X * s, z * s, 10.0 * s))
	for tower in SKYLINE:
		feet.append(Vector3(tower.x * s, tower.y * s, tower.z * 1.4 * s))
	for i in range(-4, 5):
		for j in range(-4, 5):
			var p := Vector2(HARBOUR_CENTRE.x + i * 22.0, HARBOUR_CENTRE.z + j * 22.0) * s
			if clear.call(p, 16.0 * s):
				feet.append(Vector3(p.x, p.y, 16.0 * s))
	var kept: Array[Vector3] = []
	for f in feet:
		if clear.call(Vector2(f.x, f.y), f.z):
			kept.append(f)
	## Life anchors: open harbour water on a 28 m grid, clear of the road,
	## the bridge's pylons and the towers; boats sail along Z.
	var anchors: Array[Dictionary] = []
	for i in range(-3, 4):
		for j in range(-3, 4):
			var p := Vector2(HARBOUR_CENTRE.x + i * 28.0, HARBOUR_CENTRE.z + j * 28.0)
			var open: bool = clear.call(p * s, 16.0 * s)
			for z: float in [HARBOUR_BRIDGE_Z.x, HARBOUR_BRIDGE_Z.y]:
				open = open and p.distance_to(Vector2(HARBOUR_BRIDGE_X, z)) > 24.0
			for tower in SKYLINE:
				open = open and p.distance_to(Vector2(tower.x, tower.y)) > tower.z * 1.4 + 14.0
			if open:
				anchors.append({"at": Vector3(p.x, WaterKit.LEVEL, p.y) * s, "radius": 12.0 * s, "dir": Vector3.BACK, "length": 13.0 * s})
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": kept, "life_anchors": anchors,
		"extras": [{"name": "Harbour", "mesh": WaterKit.water_patch(HARBOUR_CENTRE * s, HARBOUR_HALF * s, 10.0 * s, clear),
			"material": WaterKit.water_material(Color("5fc4d8"), Color("1f7fa8"))}]}


## The big harbour bridge: one steel arch across the harbour along Z at
## HARBOUR_BRIDGE_X, its deck on piers, with hangers, a braced rib and
## granite pylons at both ends.
static func _harbour_bridge(st: SurfaceTool, s: float, detail: bool) -> void:
	var z0 := HARBOUR_BRIDGE_Z.x
	var z1 := HARBOUR_BRIDGE_Z.y
	var deck := 9.0
	var rise := 46.0
	var segs := 16 if detail else 8
	var x := HARBOUR_BRIDGE_X
	LandmarkMeshes.box(st, Vector3(x, deck, (z0 + z1) / 2.0) * s, Vector3(6.0, 0.8, absf(z1 - z0) / 2.0) * s, STEEL_DARK)
	for side: float in [-1.0, 1.0]:
		var prev_top := Vector3.ZERO
		var prev_bot := Vector3.ZERO
		for k in segs + 1:
			var t := float(k) / segs
			var z := lerpf(z0, z1, t)
			var y := deck + rise * (1.0 - pow(2.0 * t - 1.0, 2.0))
			var top := Vector3(x + side * 5.0, y + 3.0, z)
			var bot := Vector3(x + side * 5.0, y, z)
			if k > 0:
				LandmarkMeshes.strut(st, prev_top * s, top * s, 0.6 * s, STEEL)
				LandmarkMeshes.strut(st, prev_bot * s, bot * s, 0.6 * s, STEEL)
				if detail:
					LandmarkMeshes.strut(st, (prev_bot if k % 2 else prev_top) * s, (top if k % 2 else bot) * s, 0.3 * s, STEEL_DARK)
			if detail and k > 0 and k < segs and y > deck + 4.0:
				LandmarkMeshes.strut(st, bot * s, Vector3(x + side * 5.0, deck, z) * s, 0.12 * s, STEEL_DARK)
			prev_top = top
			prev_bot = bot
	for z: float in [z0, z1]:
		LandmarkMeshes.box(st, Vector3(x, 10.0, z) * s, Vector3(7.0, 10.0, 4.0) * s, GRANITE)
		LandmarkMeshes.box(st, Vector3(x, 20.6, z) * s, Vector3(6.4, 0.6, 3.4) * s, GRANITE.darkened(0.1))
	for k in range(1, 4):
		var z := lerpf(z0, z1, k / 4.0)
		LandmarkMeshes.box(st, Vector3(x, deck / 2.0, z) * s, Vector3(3.0, deck / 2.0, 1.6) * s, GRANITE.darkened(0.05))


## One shell: a curved sail from a base `half_width` wide at `base` up to a
## tip `height` above it, leaning `reach` metres along Z (`lean` -1 or +1).
## Drawn on both sides, in rows from the base to the tip, and turned `yaw`
## radians about the vertical through its base.
static func _shell(st: SurfaceTool, base: Vector3, half_width: float, height: float, reach: float, lean: float, detail: bool, seed_: int,
		yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var rows := 5 if detail else 2
	var cols := 6 if detail else 2
	var grid: Array = []
	for r in rows + 1:
		var t := float(r) / rows
		var row: Array[Vector3] = []
		for c in cols + 1:
			var u := float(c) / cols * 2.0 - 1.0
			var w := half_width * (1.0 - t)
			# The shell bulges outward (toward the lean) and curves up to the tip.
			var bulge := (1.0 - u * u) * (1.0 - t) * half_width * 0.45
			row.append(base + turn * Vector3(u * w, height * sin(t * PI / 2.0), lean * (reach * t * t + bulge)))
		grid.append(row)
	for r in rows:
		for c in cols:
			var a: Vector3 = grid[r][c]
			var b: Vector3 = grid[r][c + 1]
			var cc: Vector3 = grid[r + 1][c + 1]
			var d: Vector3 = grid[r + 1][c]
			var out := turn * Vector3(0, 0.4, lean)
			var col := SHELL if (r + c + seed_) % 3 else SHELL_SHADE
			PropMeshes._quad(st, a, b, cc, d, col, out)
			PropMeshes._quad(st, a, b, cc, d, SHELL_SHADE, -out)


## A steel arch bridge over the raised straight: two arch ribs just outside
## the walls rising high over the deck, tied by cross beams well above the
## road, hangers down to deck girders, granite pylons at both ends, and a
## harbour inlet running under the road.
static func arch_bridge(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var rib_x := 14.0
	var half_len := 46.0
	var rise := 30.0
	var segs := 14
	var lowest_beam := INF
	for side: float in [-1.0, 1.0]:
		var prev_top := Vector3.ZERO
		var prev_bot := Vector3.ZERO
		for k in segs + 1:
			var t := float(k) / segs
			var z := lerpf(-half_len, half_len, t)
			var y := BRIDGE_DECK + rise * (1.0 - pow(2.0 * t - 1.0, 2.0))
			var top := Vector3(side * rib_x, y + 2.2, z)
			var bot := Vector3(side * rib_x, y, z)
			if k > 0:
				LandmarkMeshes.strut(st, prev_top * s, top * s, 0.45 * s, STEEL)
				LandmarkMeshes.strut(st, prev_bot * s, bot * s, 0.45 * s, STEEL)
				LandmarkMeshes.strut(st, (prev_bot if k % 2 else prev_top) * s, (top if k % 2 else bot) * s, 0.22 * s, STEEL_DARK)
			# Hangers down to the deck girder.
			if k > 0 and k < segs:
				LandmarkMeshes.strut(st, bot * s, Vector3(side * rib_x, BRIDGE_DECK, z) * s, 0.1 * s, STEEL_DARK)
			prev_top = top
			prev_bot = bot
		# Deck girder along the outside of the wall.
		LandmarkMeshes.box(st, Vector3(side * (rib_x - 1.6), BRIDGE_DECK - 0.6, 0) * s, Vector3(1.8, 0.6, half_len) * s, STEEL_DARK)
		# Granite pylons at both ends.
		for z: float in [-half_len - 2.0, half_len + 2.0]:
			LandmarkMeshes.box(st, Vector3(side * rib_x, 9.0, z) * s, Vector3(2.4, 9.0, 2.6) * s, GRANITE)
			LandmarkMeshes.box(st, Vector3(side * rib_x, 18.6, z) * s, Vector3(2.0, 0.6, 2.2) * s, GRANITE.darkened(0.1))
	# Cross beams between the ribs, only where they ride high over the road.
	for k in range(1, segs):
		var t := float(k) / segs
		var y := BRIDGE_DECK + rise * (1.0 - pow(2.0 * t - 1.0, 2.0))
		if y - BRIDGE_DECK < 14.0:
			continue
		var z := lerpf(-half_len, half_len, t)
		LandmarkMeshes.strut(st, Vector3(-rib_x, y + 1.1, z) * s, Vector3(rib_x, y + 1.1, z) * s, 0.3 * s, STEEL_DARK)
		lowest_beam = minf(lowest_beam, y + 0.8 - BRIDGE_DECK)
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for z: float in [-half_len - 2.0, half_len + 2.0]:
			feet.append(Vector3(side * rib_x * s, z * s, 2.6 * s))
	var inlet := 12.0
	feet.append_array(WaterKit.river_footprints(-90.0 * s, 90.0 * s, inlet * s, 1.0 * s))
	## Life anchors: open water either side of the road, where the racers
	## crossing the bridge or coming up to it look down the inlet; each
	## length is how far a bow may go before the inlet's end or the road.
	var anchors: Array[Dictionary] = []
	for x: float in [-58.0, 58.0]:
		anchors.append({"at": Vector3(x, WaterKit.LEVEL, 0) * s, "radius": 9.0 * s, "dir": Vector3.RIGHT, "length": 28.0 * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"clearance": lowest_beam * s, "life_anchors": anchors,
		"extras": [{"name": "Inlet", "mesh": WaterKit.river_water(-95.0 * s, 95.0 * s, inlet * s),
			"material": WaterKit.water_material(Color("5fc4d8"), Color("1f7fa8"))}]}


## A beach beside the road: a long strip of sand off the road band with
## striped umbrellas, towels, a blue lifeguard hut on stilts and a flag.
static func beach(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	ShapeKit.ground_patch(st, Vector3(26.0, 0, 0) * s, Vector2(14.0, 50.0) * s, 4.0 * s, 0.04, [SAND, SAND.darkened(0.05)], clear,
		func(i: int, j: int) -> int: return (i + j) % 2)
	var feet: Array[Vector3] = []
	var k := 0
	for z in range(-42, 43, 12):
		var p := Vector2(22.0 + (k % 2) * 7.0, float(z)) * s
		if not clear.call(p, 2.5 * s):
			continue
		LandmarkMeshes.strut(st, Vector3(p.x, 0, p.y), Vector3(p.x, 3.0 * s, p.y), 0.08 * s, Color("fbf8ef"))
		PropMeshes._frustum(st, Vector3(p.x, 2.4 * s, p.y), 2.2 * s, 0.0, 1.0 * s, 8, UMBRELLAS[k % UMBRELLAS.size()], 0.0)
		LandmarkMeshes.box(st, Vector3(p.x + 1.5 * s, 0.06, p.y), Vector3(0.7, 0.03, 1.4) * s, UMBRELLAS[(k + 1) % UMBRELLAS.size()])
		feet.append(Vector3(p.x, p.y, 2.4 * s))
		k += 1
	# The lifeguard hut on stilts with a flag.
	var hut := Vector3(32.0, 0, 6.0)
	if clear.call(Vector2(hut.x, hut.z) * s, 4.0 * s):
		for dx: float in [-1.6, 1.6]:
			for dz: float in [-1.6, 1.6]:
				LandmarkMeshes.strut(st, (hut + Vector3(dx, 0, dz)) * s, (hut + Vector3(dx, 3.0, dz)) * s, 0.15 * s, Color("fbf8ef"))
		LandmarkMeshes.box(st, (hut + Vector3(0, 4.4, 0)) * s, Vector3(2.0, 1.4, 2.0) * s, HUT)
		PropMeshes._frustum(st, (hut + Vector3(0, 5.8, 0)) * s, 2.8 * s, 0.0, 1.2 * s, 4, Color("fbf8ef"), 0.0)
		LandmarkMeshes.strut(st, (hut + Vector3(2.0, 5.8, 0)) * s, (hut + Vector3(2.0, 9.0, 0)) * s, 0.06 * s, Color("fbf8ef"))
		LandmarkMeshes.box(st, (hut + Vector3(2.0, 8.4, 0.7)) * s, Vector3(0.05, 0.5, 0.7) * s, Color("f6d55c"))
		feet.append(Vector3(hut.x * s, hut.z * s, 3.0 * s))
	# Keep the street's houses off the sand.
	for z in range(-45, 46, 15):
		var p := Vector2(28.0, float(z)) * s
		if clear.call(p, 12.0 * s):
			feet.append(Vector3(p.x, p.y, 12.0 * s))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}
