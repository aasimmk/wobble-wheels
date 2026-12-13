class_name NewYorkLandmarks
## The New York set pieces (content plan Part C), stylised and low-poly: a
## green copper statue holding up a torch on an island across the water, a
## suspension bridge the road crosses, and a plaza lit with big glowing
## picture boards. Shapes a child recognises, not architectural copies, and
## no real brands on the boards. Local space: origin at ground level, -Z is
## the front (toward oncoming cars when snapped to the lap), the road runs
## along Z, +X is left of the road.

const COPPER := Color("7fb8a3")
const COPPER_SHADE := Color("639c88")
const COPPER_DARK := Color("4f8070")
const PLINTH := Color("c9b99a")
const PLINTH_SHADE := Color("ab9c7f")
const FORT := Color("a99b80")
const ISLAND := Color("6f8a5a")
const ROCK := Color("7d7a70")
const FLAME := Color("ffcf5a")
const BRIDGE_STONE := Color("b9a98c")
const CABLE := Color("7d8790")
const BLOCK_A := Color("5c6470")
const BLOCK_B := Color("7a6f68")
const BLOCK_C := Color("4d5866")
const WINDOW_LIT := Color("ffd98a")
const PARK_GRASS := Color("6fa35a")
const PARK_GRASS_LIGHT := Color("7fb468")
const PARK_TREE := Color("4f8f45")

## Height of the raised road over the river (game/tracks/new_york.tscn).
const DECK := 4.0
## Road band a landmark keeps clear of: half the road (5.5) plus verge (4).
const BAND := 9.5


## The hero: a robed figure with a spiked crown, torch held high, standing
## on a tall plinth inside a star-shaped wall on a small island. About 95 m
## to the flame at size 1, so it reads from across the water.
static func torch_statue(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var glow := PropMeshes._begin()
	for st: SurfaceTool in [near, far]:
		var detail := st == near
		# Island and the star-shaped wall.
		PropMeshes._blob(st, Vector3(0, -2, 0) * s, Vector3(46, 6, 40) * s, ISLAND, 0.0, 1500, 0.1, true)
		var points := 11 if detail else 6
		for k in points:
			var a0 := TAU * k / points
			var a1 := TAU * (k + 0.5) / points
			var a2 := TAU * (k + 1) / points
			var p0 := Vector3(cos(a0), 0, sin(a0)) * 16.0
			var p1 := Vector3(cos(a1), 0, sin(a1)) * 24.0
			var p2 := Vector3(cos(a2), 0, sin(a2)) * 16.0
			for pair: Array in [[p0, p1], [p1, p2]]:
				var a: Vector3 = pair[0]
				var b: Vector3 = pair[1]
				var out := ((a + b) / 2.0).normalized()
				PropMeshes._quad(st, (a + Vector3(0, 2, 0)) * s, (b + Vector3(0, 2, 0)) * s, (b + Vector3(0, 7, 0)) * s, (a + Vector3(0, 7, 0)) * s, FORT, out)
			PropMeshes._tri(st, Vector3(0, 7, 0) * s, (p0 + Vector3(0, 7, 0)) * s, (p1 + Vector3(0, 7, 0)) * s, PLINTH_SHADE, 0.0, Vector3.UP)
			PropMeshes._tri(st, Vector3(0, 7, 0) * s, (p1 + Vector3(0, 7, 0)) * s, (p2 + Vector3(0, 7, 0)) * s, PLINTH_SHADE, 0.0, Vector3.UP)
		# Plinth: a tapering stepped block.
		PropMeshes._frustum(st, Vector3(0, 7, 0) * s, 10.0 * 1.41 * s, 8.0 * 1.41 * s, 10.0 * s, 4, PLINTH, 0.0)
		PropMeshes._frustum(st, Vector3(0, 17, 0) * s, 8.0 * 1.41 * s, 6.5 * 1.41 * s, 16.0 * s, 4, PLINTH_SHADE, 0.0)
		PropMeshes._frustum(st, Vector3(0, 33, 0) * s, 7.2 * 1.41 * s, 6.8 * 1.41 * s, 2.0 * s, 4, PLINTH, 0.0)
		# The robe: a tall tapering body, then shoulders and head.
		var sides := 10 if detail else 6
		PropMeshes._frustum(st, Vector3(0, 35, 0) * s, 6.0 * s, 4.2 * s, 22.0 * s, sides, COPPER, 0.0)
		PropMeshes._frustum(st, Vector3(0, 57, 0) * s, 4.2 * s, 3.0 * s, 6.0 * s, sides, COPPER_SHADE, 0.0)
		PropMeshes._blob(st, Vector3(0, 66, 0) * s, Vector3(2.6, 3.2, 2.6) * s, COPPER, 0.0, 1510, 0.04)
		# Crown band and seven spikes.
		PropMeshes._frustum(st, Vector3(0, 67.4, 0) * s, 2.9 * s, 3.0 * s, 1.0 * s, sides, COPPER_SHADE, 0.0)
		for k in (7 if detail else 4):
			var a := PI * (0.15 + 0.7 * k / 6.0) + PI
			var d := Vector3(cos(a), 0, sin(a))
			var base := Vector3(0, 68.2, 0) + d * 2.8
			LandmarkMeshes.strut(st, base * s, (base + (d * 0.9 + Vector3.UP * 0.6).normalized() * 4.0) * s, 0.3 * s, COPPER_SHADE)
		# Raised right arm (+X), torch handle and cup.
		var shoulder := Vector3(3.6, 61, 0)
		var hand := Vector3(5.0, 80, -0.5)
		PropMeshes._frustum_between(st, shoulder * s, hand * s, 1.3 * s, 6, COPPER)
		PropMeshes._frustum(st, hand * s, 0.9 * s, 1.0 * s, 4.0 * s, 6, COPPER_DARK, 0.0)
		PropMeshes._frustum(st, (hand + Vector3(0, 4, 0)) * s, 1.0 * s, 2.0 * s, 1.6 * s, 8, Color("c9a54a"), 0.0)
		# Left arm holding a tablet against the body.
		PropMeshes._frustum_between(st, Vector3(-3.6, 60, 0) * s, Vector3(-4.4, 50, -1.5) * s, 1.1 * s, 6, COPPER_SHADE)
		LandmarkMeshes.box(st, Vector3(-4.8, 51, -2.2) * s, Vector3(0.6, 4.0, 2.6) * s, COPPER_DARK, Basis(Vector3.FORWARD, 0.25))
		if detail:
			# Robe folds and a face that looks toward the road (-Z).
			for k in 6:
				var a := PI * (1.15 + 0.7 * k / 5.0)
				var foot := Vector3(cos(a) * 5.9, 35.2, sin(a) * 5.9)
				LandmarkMeshes.strut(near, foot * s, Vector3(cos(a) * 4.3, 55, sin(a) * 4.3) * s, 0.35 * s, COPPER_SHADE)
			PropMeshes._blob(near, Vector3(0, 65.5, -2.4) * s, Vector3(0.6, 0.8, 0.5) * s, COPPER_SHADE, 0.0, 1520, 0.05)
	# The flame, self-lit.
	PropMeshes._blob(glow, Vector3(5.0, 87.5, -0.5) * s, Vector3(1.7, 2.6, 1.7) * s, FLAME, 0.0, 1530, 0.25)
	PropMeshes._frustum(glow, Vector3(5.0, 89.5, -0.5) * s, 1.0 * s, 0.0, 3.2 * s, 6, FLAME.lightened(0.3), 0.0)
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(),
		"footprints": [Vector3(0, 0, 48.0 * s)],
		"extras": [{"name": "Flame", "mesh": glow.commit(), "material": WaterKit.glow_material(1.6)}]}


## A suspension bridge on the raised south straight: two stone towers with
## twin pointed arches straddle the road, cables swoop between and down to
## the deck edges, and the river runs underneath from the sea (-X) to a pond
## inside the loop (+X).
static func suspension_bridge(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var leg_x := 12.0
	var towers: Array[float] = [-14.0, 14.0]
	var top := DECK + 26.0
	var arch_y := DECK + 12.0
	for z in towers:
		for side: float in [-1.0, 1.0]:
			PropMeshes._box(st, Vector3(side * leg_x, top / 2.0, z) * s, Vector3(2.0, top / 2.0, 2.6) * s, BRIDGE_STONE)
			PropMeshes._box(st, Vector3(side * leg_x, top + 0.4, z) * s, Vector3(2.3, 0.4, 2.9) * s, PLINTH_SHADE)
		# Two crossbeams over the road: one pointed arch at the top, one plain.
		PropMeshes._box(st, Vector3(0, arch_y + 1.0, z) * s, Vector3(leg_x - 1.5, 1.0, 2.2) * s, BRIDGE_STONE)
		PropMeshes._box(st, Vector3(0, top - 2.0, z) * s, Vector3(leg_x - 1.5, 2.0, 2.2) * s, BRIDGE_STONE)
		for side: float in [-1.0, 1.0]:
			PropMeshes._tri(st, Vector3(side * (leg_x - 2.0), arch_y + 2.0, z - 2.25) * s, Vector3(side * (leg_x - 2.0), top - 4.0, z - 2.25) * s,
				Vector3(side * 3.0, top - 4.0, z - 2.25) * s, BRIDGE_STONE, 0.0, Vector3(0, 0, -1))
			PropMeshes._tri(st, Vector3(side * (leg_x - 2.0), arch_y + 2.0, z + 2.25) * s, Vector3(side * (leg_x - 2.0), top - 4.0, z + 2.25) * s,
				Vector3(side * 3.0, top - 4.0, z + 2.25) * s, BRIDGE_STONE, 0.0, Vector3(0, 0, 1))
	# Main cables: between the towers, and from each tower out along the
	# straight to the deck edge. Hangers drop to the deck.
	for side: float in [-1.0, 1.0]:
		var x := side * (leg_x - 0.8)
		var spans: Array[Array] = [[Vector3(x, top - 0.5, -14.0), Vector3(x, top - 0.5, 14.0), 12.0],
			[Vector3(x, top - 0.5, 14.0), Vector3(x, DECK + 1.0, 24.0), 1.2],
			[Vector3(x, top - 0.5, -14.0), Vector3(x, DECK + 1.0, -24.0), 1.2]]
		for span in spans:
			var a: Vector3 = span[0]
			var b: Vector3 = span[1]
			var sag: float = span[2]
			var prev := a
			for k in range(1, 11):
				var t := k / 10.0
				var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
				LandmarkMeshes.strut(st, prev * s, p * s, 0.3 * s, CABLE)
				if k < 10 and p.y > DECK + 2.0:
					LandmarkMeshes.strut(st, p * s, Vector3(p.x, DECK + 1.2, p.z) * s, 0.05 * s, CABLE)
				prev = p
	# River banks: rough stone along both banks, outside the road band.
	var half_w := 10.0
	for i in 14:
		var x := lerpf(-60.0, 52.0, i / 13.0)
		if absf(x) < BAND + 4.0:
			continue
		for side: float in [-1.0, 1.0]:
			PropMeshes._blob(st, Vector3(x, 0.4, side * (half_w + 0.6)) * s, Vector3(2.2, 0.9, 1.2) * s, ROCK, 0.0, 1600 + i * 2 + int(side), 0.2)
	var pond := Vector3(66, 0, 0)
	var feet := WaterKit.river_footprints(-60.0 * s, 52.0 * s, half_w * s, 1.5 * s)
	feet.append(Vector3(pond.x * s, 0.0, 18.0 * s))
	for z in towers:
		for side: float in [-1.0, 1.0]:
			feet.append(Vector3(side * leg_x * s, z * s, 2.6 * s))
	var water := WaterKit.water_material(Color("6f9fae"), Color("3c6b80"))
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"clearance": arch_y * s,
		"extras": [
			{"name": "River", "mesh": WaterKit.river_water(-90.0 * s, 56.0 * s, half_w * s), "material": water},
			{"name": "Pond", "mesh": WaterKit.pool_water(pond * s, 16.0 * s, 20), "material": water}]}


## The lit plaza: tall blocks both sides of a straight, their road-facing
## walls hung with big glowing boards (shapes and colours, no words or
## brands) and rows of lit windows. Nothing animates, so nothing flashes.
static func lit_plaza(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var glow := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var boards: Array[Color] = [Color("ff5a7a"), Color("4fd1ff"), Color("ffd23f"), Color("7cf08a"), Color("c07bff"), Color("ff9a3c")]
	var colors: Array[Color] = [BLOCK_A, BLOCK_B, BLOCK_C]
	var k := 0
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var z := -36.0 + i * 18.0
			var depth := 9.0
			var x := side * (BAND + 4.5 + depth)
			var h := 26.0 + ((i * 7 + int(side * 3)) % 4) * 9.0
			PropMeshes._box(st, Vector3(x, h / 2.0, z) * s, Vector3(depth, h / 2.0, 8.0) * s, colors[(i + k) % 3])
			PropMeshes._box(st, Vector3(x, h + 0.6, z) * s, Vector3(depth - 1.0, 0.6, 7.0) * s, colors[(i + k + 1) % 3].darkened(0.2))
			var face_x := x - side * (depth + 0.08)
			var out := Vector3(-side, 0, 0)
			# Lit windows in rows above the boards.
			for row in int((h - 16.0) / 3.5):
				var y := 16.0 + row * 3.5
				for col in 4:
					var wz := z - 6.0 + col * 4.0
					PropMeshes._quad(glow, Vector3(face_x, y, wz - 1.0) * s, Vector3(face_x, y, wz + 1.0) * s,
						Vector3(face_x, y + 1.6, wz + 1.0) * s, Vector3(face_x, y + 1.6, wz - 1.0) * s, WINDOW_LIT, out)
			# One big board per block, with a simple bright shape on it.
			var bc := boards[(i * 2 + k) % boards.size()]
			var bx := face_x - side * 0.15
			var by := 6.0
			PropMeshes._quad(glow, Vector3(bx, by, z - 6.5) * s, Vector3(bx, by, z + 6.5) * s,
				Vector3(bx, by + 8.5, z + 6.5) * s, Vector3(bx, by + 8.5, z - 6.5) * s, bc.darkened(0.55), out)
			_board_shape(glow, Vector3(bx - side * 0.05, by + 4.25, z) * s, out, 3.2 * s, (i + k) % 4, bc)
			# A bright edge round the board.
			for e: float in [-1.0, 1.0]:
				PropMeshes._quad(glow, Vector3(bx - side * 0.04, by + 4.25 + e * 4.25 - 0.25, z - 6.5) * s, Vector3(bx - side * 0.04, by + 4.25 + e * 4.25 - 0.25, z + 6.5) * s,
					Vector3(bx - side * 0.04, by + 4.25 + e * 4.25 + 0.25, z + 6.5) * s, Vector3(bx - side * 0.04, by + 4.25 + e * 4.25 + 0.25, z - 6.5) * s, bc, out)
			feet.append(Vector3(x * s, z * s, 9.5 * s))
		k += 1
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet,
		"extras": [{"name": "Lights", "mesh": glow.commit(), "material": WaterKit.glow_material(1.4)}]}


## A waterfront park on the outside of a corner, so the view across the
## water to the statue stays open: lawns, round trees and benches on a grid,
## each cell kept only where `clear` says it is off the road band. Its
## footprints keep the street frontage and the scatter out.
static func harbour_park(size: float, clear: Callable) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var feet: Array[Vector3] = []
	var cell := 10.0
	var n := 0
	for i in range(-5, 6):
		for j in range(-5, 6):
			var p := Vector3(i * cell, 0, j * cell)
			if not clear.call(Vector2(p.x, p.z) * s, cell * 0.75 * s):
				continue
			var h := cell / 2.0
			PropMeshes._quad(st, (p + Vector3(-h, 0.03, -h)) * s, (p + Vector3(h, 0.03, -h)) * s,
				(p + Vector3(h, 0.03, h)) * s, (p + Vector3(-h, 0.03, h)) * s, PARK_GRASS if (i + j) % 2 else PARK_GRASS_LIGHT, Vector3.UP)
			var r := (i * 7 + j * 13) % 6
			if r == 0 or (r == 1 and i % 2 == 0):
				# A low round tree, small enough not to hide the view.
				var t := p + Vector3((j % 3) * 1.5, 0, (i % 3) * 1.5)
				PropMeshes._frustum(st, t * s, 0.3 * s, 0.22 * s, 2.2 * s, 5, PropMeshes.BARK, 0.0)
				PropMeshes._blob(st, (t + Vector3(0, 3.4, 0)) * s, Vector3(2.0, 1.7, 2.0) * s, PARK_TREE if n % 2 else PARK_TREE.lightened(0.12), 0.0, 1700 + n, 0.18)
			elif r == 2:
				PropMeshes._box(st, (p + Vector3(0, 0.45, 0)) * s, Vector3(1.0, 0.08, 0.3) * s, Color("7a5235"))
				PropMeshes._box(st, (p + Vector3(0, 0.8, 0.28)) * s, Vector3(1.0, 0.3, 0.05) * s, Color("7a5235"))
			feet.append(Vector3(p.x * s, p.z * s, cell * 0.75 * s))
			n += 1
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet}


## A simple picture on a board: 0 star, 1 heart-ish circle pair, 2 car, 3 smile.
static func _board_shape(st: SurfaceTool, c: Vector3, out: Vector3, r: float, shape: int, color: Color) -> void:
	var u := out.cross(Vector3.UP).normalized()
	var v := Vector3.UP
	var light := color.lightened(0.35)
	match shape:
		0:
			for k in 5:
				var a0 := TAU * k / 5.0 + PI / 2.0
				var a1 := a0 + TAU / 10.0
				var a2 := a0 - TAU / 10.0
				var tip := c + (u * cos(a0) + v * sin(a0)) * r
				var l := c + (u * cos(a1) + v * sin(a1)) * r * 0.42
				var rr := c + (u * cos(a2) + v * sin(a2)) * r * 0.42
				PropMeshes._tri(st, tip, l, rr, light, 0.0, out)
				PropMeshes._tri(st, c, l, rr, light, 0.0, out)
		1:
			for o: float in [-0.45, 0.45]:
				_board_disc(st, c + u * o * r + v * 0.2 * r, out, r * 0.5, light)
			PropMeshes._tri(st, c - u * 0.95 * r + v * 0.1 * r, c + u * 0.95 * r + v * 0.1 * r, c - v * 0.9 * r, light, 0.0, out)
		2:
			PropMeshes._quad(st, c - u * r + v * -0.3 * r, c + u * r + v * -0.3 * r, c + u * r + v * 0.15 * r, c - u * r + v * 0.15 * r, light, out)
			PropMeshes._quad(st, c - u * 0.5 * r + v * 0.15 * r, c + u * 0.4 * r + v * 0.15 * r, c + u * 0.25 * r + v * 0.55 * r, c - u * 0.3 * r + v * 0.55 * r, light, out)
			for o: float in [-0.6, 0.6]:
				_board_disc(st, c + u * o * r - v * 0.35 * r, out, r * 0.22, Color("1d1d24"))
		_:
			_board_disc(st, c, out, r, light)
			for o: float in [-0.35, 0.35]:
				_board_disc(st, c + u * o * r + v * 0.3 * r + out * 0.02, out, r * 0.12, Color("1d1d24"))
			PropMeshes._quad(st, c - u * 0.45 * r - v * 0.35 * r + out * 0.02, c + u * 0.45 * r - v * 0.35 * r + out * 0.02,
				c + u * 0.45 * r - v * 0.22 * r + out * 0.02, c - u * 0.45 * r - v * 0.22 * r + out * 0.02, Color("1d1d24"), out)


static func _board_disc(st: SurfaceTool, c: Vector3, out: Vector3, r: float, color: Color) -> void:
	var u := out.cross(Vector3.UP).normalized()
	for k in 12:
		var a0 := TAU * k / 12.0
		var a1 := TAU * (k + 1) / 12.0
		PropMeshes._tri(st, c, c + (u * cos(a0) + Vector3.UP * sin(a0)) * r, c + (u * cos(a1) + Vector3.UP * sin(a1)) * r, color, 0.0, out)
