class_name SpaceLandmarks
## The Space set pieces (content plan Part B): a glass dome the road runs
## through, a rocket on its launch pad, and a big crater the road jumps.
## Invented shapes, built in code; see LandmarkMeshes for what each returns.
## Local space: origin at ground level on the road's centre line, the road
## runs along Z, +X is left of the road.

const WHITE := Color("eef1f4")
const PANEL := Color("c9d1da")
const STEEL := Color("8d99a6")
const STEEL_DARK := Color("5d6875")
const RED := Color("d8463c")
const ORANGE := Color("f29a3f")
const GLOW_BLUE := Color("8fd8ff")
const MOON := Color("a7a6a1")
const MOON_DARK := Color("7c7b77")
const CRATER := Color("6e6d69")
const PLANT := Color("5fae5a")

## Road band a landmark keeps clear of: half the road (6.5) plus verge (6).
const BAND := 12.5
const DOME_R := 27.0
const TUBE_R := 15.0
const TUBE_END := 42.0


## The hero: a glass dome over the road, entered and left through glass
## tubes. Ribs, sills and the little garden inside are in the near mesh;
## the glass is one see-through extra.
static func glass_dome(size: float) -> Dictionary:
	var s := size
	var near := PropMeshes._begin()
	var far := PropMeshes._begin()
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Dome: a latitude/longitude grid, minus what lies inside the tubes so
	# no glass hangs across the road.
	var rings := 7
	var sides := 24
	for i in rings:
		var e0 := PI / 2.0 * i / rings
		var e1 := PI / 2.0 * (i + 1) / rings
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var p00 := _sphere(a0, e0)
			var p10 := _sphere(a1, e0)
			var p01 := _sphere(a0, e1)
			var p11 := _sphere(a1, e1)
			var mid := (p00 + p10 + p01 + p11) / 4.0
			var corners_in := int(_in_tube(p00)) + int(_in_tube(p10)) + int(_in_tube(p01)) + int(_in_tube(p11))
			if corners_in > 0 and corners_in < 4 or (corners_in == 0 and _in_tube(mid)):
				# Where the tube cuts the dome, glaze it in finer pieces so the
				# hole hugs the tube instead of leaving a stepped gap of bare sky.
				_glass_cut(glass, a0, a1, e0, e1, s)
			elif not _in_tube(mid):
				var out := mid.normalized()
				_glass_tri(glass, p00 * s, p10 * s, p11 * s, out)
				_glass_tri(glass, p00 * s, p11 * s, p01 * s, out)
			if _in_tube(mid):
				continue
			# Ribs along the meridians and round every other ring.
			if k % 2 == 0 and not _in_tube(p00.lerp(p01, 0.5)):
				LandmarkMeshes.strut(near, p00 * s, p01 * s, 0.22 * s, WHITE)
				if k % 4 == 0:
					LandmarkMeshes.strut(far, p00 * s, p01 * s, 0.3 * s, WHITE)
			if i % 2 == 1 and not _in_tube(p00.lerp(p10, 0.5)):
				LandmarkMeshes.strut(near, p00 * s, p10 * s, 0.18 * s, PANEL)
	# A cap ring at the top.
	PropMeshes._frustum(near, Vector3(0, DOME_R - 0.6, 0) * s, 3.0 * s, 1.5 * s, 1.4 * s, 10, WHITE, 0.0)
	PropMeshes._frustum(far, Vector3(0, DOME_R - 0.6, 0) * s, 3.0 * s, 1.5 * s, 1.4 * s, 6, WHITE, 0.0)
	# Tubes: half-cylinders along Z from inside the dome to its doors.
	var tube_sides := 14
	for end: float in [-1.0, 1.0]:
		var z0 := end * 14.0
		var z1 := end * TUBE_END
		for k in tube_sides:
			var a0 := PI * k / tube_sides
			var a1 := PI * (k + 1) / tube_sides
			var p0 := Vector3(cos(a0) * TUBE_R, sin(a0) * TUBE_R, 0)
			var p1 := Vector3(cos(a1) * TUBE_R, sin(a1) * TUBE_R, 0)
			var out := (p0 + p1).normalized()
			# Only the part outside the dome needs glass of its own.
			var zin := end * sqrt(maxf(DOME_R * DOME_R - p0.length_squared(), 0.0)) - end * 1.0
			_glass_tri(glass, (p0 + Vector3(0, 0, zin)) * s, (p1 + Vector3(0, 0, zin)) * s, (p1 + Vector3(0, 0, z1)) * s, out)
			_glass_tri(glass, (p0 + Vector3(0, 0, zin)) * s, (p1 + Vector3(0, 0, z1)) * s, (p0 + Vector3(0, 0, z1)) * s, out)
			# Hoops every 7 m and a heavier door frame at the end.
			var z := z0
			while absf(z) <= TUBE_END + 0.01:
				var r := 0.32 if absf(z) > TUBE_END - 0.5 else 0.2
				LandmarkMeshes.strut(near, (p0 + Vector3(0, 0, z)) * s, (p1 + Vector3(0, 0, z)) * s, r * s, WHITE if r > 0.3 else PANEL)
				if absf(z) > TUBE_END - 0.5:
					LandmarkMeshes.strut(far, (p0 + Vector3(0, 0, z)) * s, (p1 + Vector3(0, 0, z)) * s, r * s, WHITE)
				z += end * 7.0
		# Sills along the tube's feet, glowing strip lights along them.
		for side: float in [-1.0, 1.0]:
			var mid := Vector3(side * (TUBE_R + 0.3), 0.5, (z0 + z1) / 2.0)
			var half := Vector3(0.8, 0.5, absf(z1 - z0) / 2.0)
			PropMeshes._box(near, mid * s, half * s, STEEL)
			PropMeshes._box(far, mid * s, half * s, STEEL)
			PropMeshes._box(near, (mid + Vector3(-side * 0.85, 0.2, 0)) * s, Vector3(0.06, 0.12, half.z) * s, GLOW_BLUE)
	# The garden inside the dome, both sides of the road: round trees in pots.
	for side: float in [-1.0, 1.0]:
		for z: float in [-8.0, 0.0, 8.0]:
			var p := Vector3(side * 19.0, 0, z + side * 2.0)
			PropMeshes._frustum(near, p * s, 1.4 * s, 1.6 * s, 1.0 * s, 8, PANEL, 0.0)
			PropMeshes._frustum(near, (p + Vector3(0, 1.0, 0)) * s, 0.3 * s, 0.25 * s, 3.0 * s, 5, PropMeshes.BARK, 0.0)
			PropMeshes._blob(near, (p + Vector3(0, 5.0, 0)) * s, Vector3(2.4, 2.2, 2.4) * s, PLANT, 0.0, 800 + int(z) + int(side * 7), 0.15)
	# Base ring footprints, skipping where the tubes leave.
	var feet: Array[Vector3] = []
	for k in 28:
		var a := TAU * k / 28.0
		var p := Vector3(cos(a), 0, sin(a)) * DOME_R
		if absf(p.x) < TUBE_R + 2.0:
			continue
		feet.append(Vector3(p.x * s, p.z * s, 3.5 * s))
	for side: float in [-1.0, 1.0]:
		for z: float in [-8.0, 0.0, 8.0]:
			feet.append(Vector3(side * 19.0 * s, (z + side * 2.0) * s, 3.0 * s))
		for end: float in [-1.0, 1.0]:
			for k in 5:
				feet.append(Vector3(side * (TUBE_R + 0.5) * s, end * lerpf(DOME_R - 2.0, TUBE_END, k / 4.0) * s, 1.5 * s))
	# Glass reaches the ground at the tube feet: lowest over the road band.
	var clear := sqrt(TUBE_R * TUBE_R - BAND * BAND) * s
	# A tunnel: where the lap bends inside the tubes, the tube feet near the
	# walls are dropped rather than the road band left unprotected.
	return {"rank": Landmark.Rank.HERO, "near": near.commit(), "far": far.commit(), "footprints": feet,
		"clearance": clear, "crosses_road": true,
		"extras": [{"name": "Glass", "mesh": glass.commit(), "material": WaterKit.glass_material()}]}


## A rocket standing on its launch pad beside a lattice tower.
static func rocket_pad(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	# Pad: a wide low drum with a darker ring.
	PropMeshes._frustum(st, Vector3.ZERO, 13.0 * s, 12.0 * s, 1.2 * s, 16, STEEL_DARK, 0.0)
	PropMeshes._frustum(st, Vector3(0, 1.2, 0) * s, 8.0 * s, 7.5 * s, 0.4 * s, 16, STEEL, 0.0)
	# Rocket: body in stripes, nose cone, four fins and the engine bell.
	var body := [[1.6, 6.0, WHITE], [7.6, 3.0, RED], [10.6, 9.0, WHITE], [19.6, 2.0, RED], [21.6, 5.0, WHITE]]
	for part: Array in body:
		PropMeshes._frustum(st, Vector3(0, part[0], 0) * s, 2.4 * s, 2.4 * s, part[1] * s, 12, part[2], 0.0)
	PropMeshes._frustum(st, Vector3(0, 26.6, 0) * s, 2.4 * s, 0.0, 6.5 * s, 12, RED, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.4, 0) * s, 1.0 * s, 1.9 * s, 1.2 * s, 10, STEEL_DARK, 0.0)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.25
		var root := d * 2.3
		var tip := d * 5.0
		for o: float in [-1.0, 1.0]:
			PropMeshes._quad(st, (root + side * o + Vector3(0, 7.5, 0)) * s, (root + side * o + Vector3(0, 1.6, 0)) * s,
				(tip + side * o + Vector3(0, 1.6, 0)) * s, (tip + side * o + Vector3(0, 4.0, 0)) * s, RED, side * o)
	# Round windows near the top.
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		PropMeshes._blob(st, Vector3(cos(a) * 2.35, 23.5, sin(a) * 2.35) * s, Vector3(0.55, 0.55, 0.55) * s, GLOW_BLUE, 0.0, 900 + k, 0.0)
	# Lattice tower beside it, with an arm to the rocket.
	var tower := Vector3(7.0, 1.6, 0)
	var w := 1.6
	var corners: Array[Vector3] = [Vector3(-w, 0, -w), Vector3(w, 0, -w), Vector3(w, 0, w), Vector3(-w, 0, w)]
	for c in corners:
		LandmarkMeshes.strut(st, (tower + c) * s, (tower + c + Vector3(0, 28, 0)) * s, 0.18 * s, ORANGE)
	for level in 8:
		var y := level * 3.5 + 1.0
		for k in 4:
			var a := tower + corners[k] + Vector3(0, y, 0)
			var b := tower + corners[(k + 1) % 4] + Vector3(0, y + 3.5, 0)
			LandmarkMeshes.strut(st, a * s, b * s, 0.1 * s, ORANGE)
			LandmarkMeshes.strut(st, a * s, (tower + corners[(k + 1) % 4] + Vector3(0, y, 0)) * s, 0.1 * s, ORANGE)
	LandmarkMeshes.box(st, Vector3(4.4, 22.0, 0) * s, Vector3(2.6, 0.35, 0.5) * s, STEEL)
	PropMeshes._blob(st, Vector3(7.0, 30.0, 0) * s, Vector3(0.6, 0.6, 0.6) * s, RED, 0.0, 910, 0.0)
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": [Vector3(1.5 * s, 0.0, 14.0 * s)]}


## A wide crater straddling the road after a ramp: a dark floor and a rim
## of lumpy rock either side, left open where the road crosses.
static func big_crater(size: float) -> Dictionary:
	var s := size
	var st := PropMeshes._begin()
	var r := 30.0
	# Floor in rings, skipping the road band so it never fights the verges.
	var sides := 28
	var rings := 4
	for i in rings:
		var r0 := r * i / rings
		var r1 := r * (i + 1) / rings
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var q: Array[Vector3] = [Vector3(cos(a0) * r0, 0.03, sin(a0) * r0), Vector3(cos(a1) * r0, 0.03, sin(a1) * r0),
				Vector3(cos(a1) * r1, 0.03, sin(a1) * r1), Vector3(cos(a0) * r1, 0.03, sin(a0) * r1)]
			var nearest := minf(minf(absf(q[0].x), absf(q[1].x)), minf(absf(q[2].x), absf(q[3].x)))
			if nearest < BAND + 0.5:
				continue
			var shade := CRATER.lerp(MOON_DARK, float(i) / rings)
			PropMeshes._quad(st, q[0] * s, q[1] * s, q[2] * s, q[3] * s, shade, Vector3.UP)
	# Rim boulders.
	var feet: Array[Vector3] = []
	for k in 36:
		var a := TAU * k / 36.0
		var p := Vector3(cos(a), 0, sin(a)) * (r + 1.5)
		if absf(p.x) < BAND + 3.5:
			continue
		var h := 1.4 + (k % 3) * 0.5
		PropMeshes._blob(st, (p + Vector3(0, h * 0.4, 0)) * s, Vector3(3.2, h, 2.8) * s, MOON if k % 2 else MOON_DARK, 0.0, 950 + k, 0.25)
		feet.append(Vector3(p.x * s, p.z * s, 3.5 * s))
	# Small boulders scattered on the floor.
	for k in 10:
		var a := TAU * k / 10.0 + 0.3
		var p := Vector3(cos(a), 0, sin(a)) * (10.0 + (k % 3) * 5.0)
		if absf(p.x) < BAND + 2.0:
			continue
		PropMeshes._blob(st, (p + Vector3(0, 0.4, 0)) * s, Vector3(1.4, 0.9, 1.2) * s, MOON_DARK, 0.0, 990 + k, 0.25)
		feet.append(Vector3(p.x * s, p.z * s, 1.8 * s))
	## Life anchors: tops of rim boulders (k = 0, 3, 18, 21: h 1.4, top 1.96)
	## well off the road, where little aliens stand.
	var anchors: Array[Dictionary] = []
	for k: int in [0, 3, 18, 21]:
		var a := TAU * k / 36.0
		anchors.append({"at": Vector3(cos(a) * (r + 1.5), 1.9, sin(a) * (r + 1.5)) * s, "radius": 2.0 * s})
	return {"rank": Landmark.Rank.SECONDARY, "near": st.commit(), "footprints": feet, "crosses_road": true,
		"life_anchors": anchors}


static func _sphere(azimuth: float, elevation: float) -> Vector3:
	return Vector3(cos(azimuth) * cos(elevation), sin(elevation), sin(azimuth) * cos(elevation)) * DOME_R


## Whether a point of the dome lies inside one of the road's glass tubes.
static func _in_tube(p: Vector3) -> bool:
	return absf(p.z) > 6.0 and p.x * p.x + p.y * p.y < (TUBE_R + 1.0) * (TUBE_R + 1.0)


## One dome panel that a tube cuts through, split into small pieces, keeping
## those outside the tube's own glass.
static func _glass_cut(st: SurfaceTool, a0: float, a1: float, e0: float, e1: float, s: float) -> void:
	const STEPS := 6
	for u in STEPS:
		for v in STEPS:
			var b0 := lerpf(a0, a1, float(u) / STEPS)
			var b1 := lerpf(a0, a1, float(u + 1) / STEPS)
			var f0 := lerpf(e0, e1, float(v) / STEPS)
			var f1 := lerpf(e0, e1, float(v + 1) / STEPS)
			var q00 := _sphere(b0, f0)
			var q10 := _sphere(b1, f0)
			var q01 := _sphere(b0, f1)
			var q11 := _sphere(b1, f1)
			var mid := (q00 + q10 + q01 + q11) / 4.0
			if absf(mid.z) > 6.0 and mid.x * mid.x + mid.y * mid.y < TUBE_R * TUBE_R:
				continue
			var out := mid.normalized()
			_glass_tri(st, q00 * s, q10 * s, q11 * s, out)
			_glass_tri(st, q00 * s, q11 * s, q01 * s, out)


static func _glass_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	st.set_normal(out.normalized())
	if n.dot(out) > 0.0:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
