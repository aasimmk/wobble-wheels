class_name ToyRoomLandmarks
## The Toy Room set pieces (content plan Part B): the car is a toy racing
## round a giant bedroom. A bed the road runs underneath, a desk the road
## climbs onto up a ramp of books, a big rug the road crosses, and the room's
## own walls with a window, a door and a shelf of toys. The scale itself is
## the novelty, so there is no handling signature. Invented shapes, built in
## code. Local space: the road runs along Z, +X is left of the road.

const WOOD := Color("c08a58")
const WOOD_DARK := Color("98673d")
const SHEET := Color("f3efe6")
const BLANKET := Color("6fa8dc")
const BLANKET_DARK := Color("4f86bb")
const PILLOW := Color("fbf6ea")
const BEAR := Color("c98b52")
const BEAR_LIGHT := Color("e7b98a")
const BOOKS := [Color("d9534f"), Color("4f86bb"), Color("f0ad4e"), Color("5cb85c"), Color("8e6cc4"), Color("e8e2d0")]
const LAMP := Color("f6d55c")
const RUG := [Color("e27d60"), Color("f3d9a4"), Color("41b3a3"), Color("c38d9e")]
const WALL := Color("f4e3c1")
const WALL_LOW := Color("9ec5d8")
const SKIRTING := Color("fbf8ef")
const SKY := Color("9fd3f5")
const CURTAIN := Color("f28c8c")

## Height of the desk top the road runs across on game/tracks/toy_room.tscn.
const DESK_TOP := 6.0
## Half the road (6.5) plus the verge (6) plus the wall gap (1).
const BAND := 13.5
## Half the room's floor, metres across (X) and deep (Z), round the middle.
const ROOM_HALF := Vector2(245.0, 175.0)


## The hero: a giant bed the road runs straight under, lengthwise. Four tall
## legs stand off the road band; the frame is 8 m up, then a mattress, a
## blanket hanging down the sides, two pillows, a headboard and a teddy bear.
static func bed(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var hx := 22.0
	var hz := 28.0
	var under := 8.0
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		for x: float in [-hx + 2.0, hx - 2.0]:
			for z: float in [-hz + 2.0, hz - 2.0]:
				LandmarkMeshes.box(st, Vector3(x, under / 2.0, z) * s, Vector3(1.3, under / 2.0, 1.3) * s, WOOD_DARK)
		LandmarkMeshes.box(st, Vector3(0, under + 0.8, 0) * s, Vector3(hx, 0.8, hz) * s, WOOD)
		LandmarkMeshes.box(st, Vector3(0, under + 3.2, 0) * s, Vector3(hx - 0.5, 1.6, hz - 0.5) * s, SHEET)
		# Headboard (+Z) and footboard (-Z).
		LandmarkMeshes.box(st, Vector3(0, under + 7.5, hz + 0.6) * s, Vector3(hx + 0.6, 7.5, 0.6) * s, WOOD)
		LandmarkMeshes.box(st, Vector3(0, under + 3.5, -hz - 0.6) * s, Vector3(hx + 0.6, 3.5, 0.6) * s, WOOD)
		# Blanket over the foot end, hanging down both sides.
		LandmarkMeshes.box(st, Vector3(0, under + 5.0, -6.0) * s, Vector3(hx + 0.4, 0.35, hz - 6.0) * s, BLANKET)
		for side: float in [-1.0, 1.0]:
			LandmarkMeshes.box(st, Vector3(side * (hx + 0.5), under + 1.6, -6.0) * s, Vector3(0.3, 3.6, hz - 6.0) * s, BLANKET_DARK)
		if not detail:
			continue
		# Pillows and a teddy bear sitting against them.
		for x: float in [-9.0, 9.0]:
			PropMeshes._blob(st, Vector3(x, under + 5.8, hz - 6.0) * s, Vector3(8.0, 2.2, 4.0) * s, PILLOW, 0.0, 4100 + int(x), 0.08)
		var bear := Vector3(0, under + 5.0, hz - 13.0)
		PropMeshes._blob(st, (bear + Vector3(0, 3.0, 0)) * s, Vector3(3.2, 3.6, 2.8) * s, BEAR, 0.0, 4120, 0.06)
		PropMeshes._blob(st, (bear + Vector3(0, 8.0, 0)) * s, Vector3(2.6, 2.4, 2.4) * s, BEAR, 0.0, 4121, 0.05)
		PropMeshes._blob(st, (bear + Vector3(0, 7.4, -2.2)) * s, Vector3(1.1, 0.9, 0.8) * s, BEAR_LIGHT, 0.0, 4122, 0.05)
		for side: float in [-1.0, 1.0]:
			PropMeshes._blob(st, (bear + Vector3(side * 2.0, 10.2, 0)) * s, Vector3(0.9, 0.9, 0.5) * s, BEAR, 0.0, 4123 + int(side), 0.05)
			PropMeshes._blob(st, (bear + Vector3(side * 3.2, 3.6, -1.0)) * s, Vector3(1.0, 2.2, 1.0) * s, BEAR, 0.0, 4126 + int(side), 0.05)
			PropMeshes._blob(st, (bear + Vector3(side * 1.6, 0.6, -2.6)) * s, Vector3(1.1, 1.0, 1.6) * s, BEAR, 0.0, 4129 + int(side), 0.05)
			PropMeshes._blob(st, (bear + Vector3(side * 0.9, 8.6, -2.2)) * s, Vector3(0.3, 0.3, 0.2) * s, Color("2b2d42"), 0.0, 4132 + int(side), 0.0)
	var feet: Array[Vector3] = []
	for x: float in [-hx + 2.0, hx - 2.0]:
		for z: float in [-hz + 2.0, hz - 2.0]:
			feet.append(Vector3(x * s, z * s, 2.0 * s))
	## Life anchors: the floor either side of the bed, clear of its frame and
	## blanket (|x| <= 22.9), where toy balloons on strings stand.
	var anchors: Array[Dictionary] = [
		{"at": Vector3(31.0, 0.0, -10.0) * s, "radius": 4.0 * s},
		{"at": Vector3(-31.0, 0.0, 10.0) * s, "radius": 4.0 * s}]
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"clearance": under * s, "life_anchors": anchors}


## A desk the road runs across: its top at the deck height either side of
## the raised straight, four legs off the road band, a lamp, a pencil pot and
## an open book on it, and stacks of books stepping up beside the slopes
## either end (laid only where `clear` keeps them off the road band).
static func desk(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var hx := 34.0
	var hz := 26.0
	var feet: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		# The top, cut away where the track's deck runs across it.
		LandmarkMeshes.box(st, Vector3(side * (BAND + (hx - BAND) / 2.0), DESK_TOP - 0.5, 0) * s, Vector3((hx - BAND) / 2.0, 0.5, hz) * s, WOOD)
		for z: float in [-hz + 2.0, hz - 2.0]:
			LandmarkMeshes.box(st, Vector3(side * (hx - 2.0), (DESK_TOP - 1.0) / 2.0, z) * s, Vector3(1.0, (DESK_TOP - 1.0) / 2.0, 1.0) * s, WOOD_DARK)
			feet.append(Vector3(side * (hx - 2.0) * s, z * s, 1.6 * s))
		# A drawer front under the top on each side.
		LandmarkMeshes.box(st, Vector3(side * (BAND + 8.0), DESK_TOP - 2.0, -hz + 0.2) * s, Vector3(6.0, 1.0, 0.2) * s, WOOD_DARK)
	# A desk lamp on the left, a pencil pot and an open book on the right.
	var lamp := Vector3(BAND + 12.0, DESK_TOP, 10.0)
	PropMeshes._frustum(st, lamp * s, 3.0 * s, 2.6 * s, 0.6 * s, 10, LAMP.darkened(0.3), 0.0)
	LandmarkMeshes.strut(st, (lamp + Vector3(0, 0.6, 0)) * s, (lamp + Vector3(-2.0, 9.0, 0)) * s, 0.35 * s, LAMP.darkened(0.3))
	LandmarkMeshes.strut(st, (lamp + Vector3(-2.0, 9.0, 0)) * s, (lamp + Vector3(-7.0, 12.0, 0)) * s, 0.35 * s, LAMP.darkened(0.3))
	PropMeshes._frustum(st, (lamp + Vector3(-8.0, 9.0, 0)) * s, 3.0 * s, 1.0 * s, 3.2 * s, 10, LAMP, 0.0)
	var pot := Vector3(-(BAND + 9.0), DESK_TOP, -12.0)
	PropMeshes._frustum(st, pot * s, 2.0 * s, 2.0 * s, 4.0 * s, 10, BOOKS[1], 0.0)
	for k in 5:
		var a := TAU * k / 5.0
		var foot := pot + Vector3(cos(a) * 0.9, 1.0, sin(a) * 0.9)
		LandmarkMeshes.strut(st, foot * s, (foot + Vector3(cos(a) * 0.8, 7.5, sin(a) * 0.8)) * s, 0.25 * s, BOOKS[(k + 2) % BOOKS.size()])
	var book := Vector3(-(BAND + 12.0), DESK_TOP + 0.3, 12.0)
	for side: float in [-1.0, 1.0]:
		LandmarkMeshes.box(st, (book + Vector3(side * 3.2, 0, 0)) * s, Vector3(3.0, 0.3, 4.2) * s, SHEET, Basis(Vector3.BACK, side * 0.06))
	LandmarkMeshes.box(st, (book + Vector3(0, -0.15, 0)) * s, Vector3(6.4, 0.15, 4.4) * s, BOOKS[0])
	# Book stacks stepping down beside the slopes, both ends, both sides.
	var k := 0
	for dir: float in [-1.0, 1.0]:
		for step in 12:
			var z := dir * (hz + 4.0 + step * 7.0)
			var h := DESK_TOP * (1.0 - float(step) / 12.0)
			for side: float in [-1.0, 1.0]:
				var p := Vector2(side * (BAND + 3.5), z)
				if not clear.call(p * s, 3.6 * s):
					continue
				var books := maxi(int(h / 1.1), 1)
				for b in books:
					var c: Color = BOOKS[(k + b) % BOOKS.size()]
					LandmarkMeshes.box(st, Vector3(p.x, 0.55 + b * 1.1, p.y) * s, Vector3(2.6, 0.52, 3.2) * s, c, Basis(Vector3.UP, (b % 3 - 1) * 0.08))
				feet.append(Vector3(p.x * s, p.y * s, 3.6 * s))
				k += 1
	## Life anchors: the desk top on the lamp's side, clear of the lamp and the
	## road cut, where a fishbowl stands.
	var anchors: Array[Dictionary] = [{"at": Vector3(27.0, DESK_TOP, -14.0) * s, "radius": 2.5 * s}]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "clearance": INF,
		"life_anchors": anchors}


## A big striped rug on the floor the road runs across, laid only off the
## road band so it seems to run under the road, with a fringe at both ends.
static func rug(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var half := Vector2(46.0, 34.0) * s
	ShapeKit.ground_patch(st, Vector3.ZERO, half, 4.0 * s, 0.04, RUG, clear,
		func(i: int, j: int) -> int:
			var edge := i == 0 or j == 0 or i == 22 or j == 16
			return 0 if edge else (1 + ((i / 2 + j / 3) % 3)))
	for k in 24:
		var z := lerpf(-half.y, half.y, (k + 0.5) / 24.0)
		for side: float in [-1.0, 1.0]:
			var p := Vector2(side * (half.x + 1.0), z)
			if clear.call(p, 1.2 * s):
				LandmarkMeshes.box(st, Vector3(p.x, 0.05, p.y), Vector3(1.0, 0.05, 0.25) * s, RUG[1])
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [], "crosses_road": true}


## The room: four tall walls round the floor with a pale blue dado, a white
## skirting board, a window with sky and curtains, a door and a shelf of
## toys. Placed at the middle of the floor with a scene transform.
static func room_walls(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var h := 120.0
	var hx := ROOM_HALF.x
	var hz := ROOM_HALF.y
	var t := 3.0
	var walls: Array[Array] = [
		[Vector3(0, 0, -hz - t), Vector3(hx + t, 0, t), Vector3(0, 0, 1)],
		[Vector3(0, 0, hz + t), Vector3(hx + t, 0, t), Vector3(0, 0, -1)],
		[Vector3(-hx - t, 0, 0), Vector3(t, 0, hz + t), Vector3(1, 0, 0)],
		[Vector3(hx + t, 0, 0), Vector3(t, 0, hz + t), Vector3(-1, 0, 0)]]
	for w: Array in walls:
		var c: Vector3 = w[0]
		var half: Vector3 = w[1]
		var inward: Vector3 = w[2]
		LandmarkMeshes.box(st, (c + Vector3(0, h / 2.0 + 30.0, 0)) * s, Vector3(half.x, h / 2.0 - 30.0, half.z) * s, WALL)
		LandmarkMeshes.box(st, (c + Vector3(0, 15.0, 0)) * s, Vector3(half.x, 15.0, half.z) * s, WALL_LOW)
		LandmarkMeshes.box(st, (c + inward * 1.0 + Vector3(0, 30.3, 0)) * s, Vector3(half.x, 0.6, half.z) * s, SKIRTING)
		LandmarkMeshes.box(st, (c + inward * 1.2 + Vector3(0, 3.0, 0)) * s, Vector3(half.x, 3.0, half.z) * s, SKIRTING)
	# A window in the far (-Z) wall: sky, frame, cross bar and curtains.
	var wz := -hz + 0.2
	LandmarkMeshes.box(st, Vector3(40, 75, wz) * s, Vector3(46, 30, 0.3) * s, SKY)
	LandmarkMeshes.box(st, Vector3(40, 75, wz + 0.5) * s, Vector3(1.5, 30, 0.4) * s, SKIRTING)
	LandmarkMeshes.box(st, Vector3(40, 75, wz + 0.5) * s, Vector3(46, 1.5, 0.4) * s, SKIRTING)
	for x: float in [-8.0, 88.0]:
		LandmarkMeshes.box(st, Vector3(x, 70, wz + 1.5) * s, Vector3(8.0, 40.0, 1.0) * s, CURTAIN)
	LandmarkMeshes.box(st, Vector3(40, 111, wz + 2.0) * s, Vector3(60, 1.0, 1.0) * s, WOOD_DARK)
	# A door in the right (+X) wall.
	LandmarkMeshes.box(st, Vector3(hx - 0.3, 34, 60) * s, Vector3(0.4, 34, 20) * s, WOOD)
	PropMeshes._blob(st, Vector3(hx - 1.5, 32, 46) * s, Vector3(1.2, 1.2, 1.2) * s, LAMP, 0.0, 4300, 0.0)
	# A shelf on the near (+Z) wall with a row of giant books and a ball.
	LandmarkMeshes.box(st, Vector3(-60, 60, hz - 5.0) * s, Vector3(40, 1.0, 5.0) * s, WOOD)
	for k in 12:
		var x := -95.0 + k * 5.5
		LandmarkMeshes.box(st, Vector3(x, 67, hz - 5.0) * s, Vector3(2.4, 6.0 + (k % 3), 4.0) * s, BOOKS[k % BOOKS.size()])
	PropMeshes._blob(st, Vector3(-30, 67, hz - 5.0) * s, Vector3(6, 6, 6) * s, BOOKS[2], 0.0, 4310, 0.0)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": []}


## The train set phase 3 left out (content plan Part B): a round wooden
## track on the floor with a little station, a tunnel through a felt hill and
## a few toy trees, and a toy train that runs round and round it for ever
## (a turning extra). It stands off the road band; the cars never touch it.
static func train_set(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var r := 20.0
	var rail := Color("9a9aa4")
	var segs := 40
	# A wooden bed with sleepers and two rails.
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		for edge: Array in [[r - 1.6, r + 1.6, WOOD, 0.12], [r - 0.75, r - 0.55, rail, 0.42], [r + 0.55, r + 0.75, rail, 0.42]]:
			var r0: float = edge[0]
			var r1: float = edge[1]
			var y: float = edge[3]
			var p := [Vector3(cos(a0) * r0, y, sin(a0) * r0), Vector3(cos(a1) * r0, y, sin(a1) * r0),
				Vector3(cos(a1) * r1, y, sin(a1) * r1), Vector3(cos(a0) * r1, y, sin(a0) * r1)]
			PropMeshes._quad(st, p[0] * s, p[1] * s, p[2] * s, p[3] * s, edge[2], Vector3.UP)
		var mid := (a0 + a1) / 2.0
		LandmarkMeshes.box(st, Vector3(cos(mid) * r, 0.25, sin(mid) * r) * s, Vector3(1.4, 0.12, 0.35) * s, WOOD_DARK,
			Basis(Vector3.UP, -mid))
	# A felt hill the track tunnels through, with an arched mouth each end.
	var hill_a := 0.9
	PropMeshes._blob(st, Vector3(cos(hill_a) * r, 0, sin(hill_a) * r) * s, Vector3(7.0, 6.0, 7.0) * s, Color("5cb85c"), 0.0, 4400, 0.1, true)
	for da: float in [-0.32, 0.32]:
		var a := hill_a + da
		var c := Vector3(cos(a) * r, 0, sin(a) * r) * s
		ShapeKit.arch(st, c, 2.3 * s, 1.0 * s, 0.6 * s, 1.0 * s, BOOKS[0], 8, 2.6 * s, Basis(Vector3.UP, -a))
	# A station: a platform, a roof on posts and a clock.
	var sa := PI + 0.5
	var sb := Basis(Vector3.UP, -sa)
	var sc := Vector3(cos(sa) * (r + 4.6), 0, sin(sa) * (r + 4.6)) * s
	LandmarkMeshes.box(st, sc + sb * (Vector3(0, 0.6, 0) * s), Vector3(2.2, 0.6, 7.0) * s, BOOKS[5], sb)
	LandmarkMeshes.box(st, sc + sb * (Vector3(0.6, 5.2, 0) * s), Vector3(2.8, 0.3, 7.6) * s, BOOKS[0], sb)
	for z: float in [-6.0, 0.0, 6.0]:
		LandmarkMeshes.strut(st, sc + sb * (Vector3(1.2, 1.2, z) * s), sc + sb * (Vector3(1.2, 5.0, z) * s), 0.2 * s, WOOD_DARK)
	PropMeshes._blob(st, sc + sb * (Vector3(1.5, 6.4, 0) * s), Vector3(0.9, 0.9, 0.3) * s, PILLOW, 0.0, 4410, 0.0)
	# Toy trees inside the loop.
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var p := Vector3(cos(a), 0, sin(a)) * (r * 0.45) * s
		PropMeshes._frustum(st, p, 0.4 * s, 0.4 * s, 2.0 * s, 6, WOOD_DARK, 0.0)
		PropMeshes._frustum(st, p + Vector3(0, 2.0, 0) * s, 2.2 * s, 0.0, 4.5 * s, 8, Color("3f9a5c"), 0.0)
	# The train: an engine and three wagons standing on the track at angle 0
	# onward; the extra turns it round the loop's centre.
	var train := PropMeshes._begin()
	var colors: Array[Color] = [Color("e8574a"), Color("5b8def"), Color("f6d55c"), Color("5cb85c")]
	for k in 4:
		var a := -0.2 * k
		var b := Basis(Vector3.UP, -a)
		var c := Vector3(cos(a) * r, 0, sin(a) * r) * s
		var tall := 1.6 if k == 0 else 1.2
		LandmarkMeshes.box(train, c + b * (Vector3(0, 1.0 + tall, 0) * s), Vector3(1.1, tall, 1.6) * s, colors[k], b)
		if k == 0:
			LandmarkMeshes.box(train, c + b * (Vector3(0, 4.6, 0.9) * s), Vector3(1.0, 0.6, 0.8) * s, BOOKS[1], b)
			PropMeshes._frustum(train, c + b * (Vector3(0, 4.2, -0.9) * s), 0.4 * s, 0.55 * s, 1.4 * s, 8, WOOD_DARK, 0.0)
		for z: float in [-1.0, 1.0]:
			for x: float in [-1.15, 1.15]:
				LandmarkMeshes.box(train, c + b * (Vector3(x, 0.9, z) * s), Vector3(0.12, 0.5, 0.5) * s, WOOD_DARK, b)
	var feet: Array[Vector3] = [Vector3(0, 0, (r + 8.0) * s)]
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet,
		"extras": [{"name": "Train", "mesh": train.commit(), "material": LandmarkMeshes.material(), "spin": -0.25}]}
