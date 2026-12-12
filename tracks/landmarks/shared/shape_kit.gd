class_name ShapeKit
## Shared shapes for landmarks (content phase 3, kept for phase 4): mountain
## cones with a coloured cap, round-topped arches, upright half-tori, square
## lattice towers, stepped pyramids, flat ground patches laid round the road,
## and cliffs built from stacked rock slabs. Flat-shaded with sRGB vertex
## colours, drawn into a SurfaceTool from PropMeshes._begin(), like every
## other landmark piece. Local space as in LandmarkMeshes: the road runs
## along Z, +X is left of the road, Y is up.


## A lumpy mountain or volcano cone: `rings` stacked frustums from `radius`
## at the foot to `top_radius` at `height`, each ring a little jittered so the
## silhouette is not a perfect cone. Rings above `cap_from` (0..1 of the
## height) take `cap_color` (snow, cream or a dark crater rim).
static func cone(st: SurfaceTool, base: Vector3, radius: float, top_radius: float, height: float, sides: int,
		rings: int, color: Color, cap_color: Color, cap_from := 1.1, seed_ := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev: Array[Vector3] = []
	for r in rings + 1:
		var t := float(r) / rings
		var ring_r := lerpf(radius, top_radius, pow(t, 0.8))
		var y := height * t
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			var jitter := 1.0 if r == rings or r == 0 else 1.0 + rng.randf_range(-0.08, 0.08)
			ring.append(base + Vector3(cos(a) * ring_r * jitter, y, sin(a) * ring_r * jitter))
		if r > 0:
			var c := cap_color if t > cap_from else color.darkened(0.06 * (r % 2))
			for k in sides:
				var k1 := (k + 1) % sides
				var out := Vector3(prev[k].x + prev[k1].x - 2.0 * base.x, 0.0, prev[k].z + prev[k1].z - 2.0 * base.z).normalized()
				PropMeshes._quad(st, prev[k], prev[k1], ring[k1], ring[k], c, out + Vector3.UP * 0.4)
		prev = ring
	# Flat top (a crater floor is drawn separately by the caller).
	for k in sides:
		PropMeshes._tri(st, base + Vector3.UP * height, prev[k], prev[(k + 1) % sides], cap_color.darkened(0.15), 0.0, Vector3.UP)


## A round-topped arch in the XY plane, centred on `centre` (its feet at
## centre.y), spanning `half_span` either side on X with the inside of the
## arch rising `rise` above the feet's tops. The rib is `thickness` thick and
## `depth` deep along Z. Legs of `leg` metres stand under each end.
static func arch(st: SurfaceTool, centre: Vector3, half_span: float, rise: float, thickness: float, depth: float,
		color: Color, segments := 10, leg := 0.0, basis := Basis()) -> void:
	var hd := depth / 2.0
	var prev_in := Vector3.ZERO
	var prev_out := Vector3.ZERO
	for k in segments + 1:
		var a := PI * float(k) / segments
		var d := Vector3(cos(a) * half_span, sin(a) * rise + leg, 0.0)
		var d_out := Vector3(cos(a) * (half_span + thickness), sin(a) * (rise + thickness) + leg, 0.0)
		var p_in := centre + basis * d
		var p_out := centre + basis * d_out
		if k > 0:
			var z := basis * Vector3(0, 0, hd)
			var shade := color.darkened(0.08 * (k % 2))
			PropMeshes._quad(st, prev_in - z, p_in - z, p_in + z, prev_in + z, shade, (centre + basis * Vector3(0, leg, 0)) - (prev_in + p_in) / 2.0)
			PropMeshes._quad(st, prev_out - z, p_out - z, p_out + z, prev_out + z, shade, (prev_out + p_out) / 2.0 - (centre + basis * Vector3(0, leg, 0)))
			PropMeshes._quad(st, prev_in + z, p_in + z, p_out + z, prev_out + z, color, z)
			PropMeshes._quad(st, prev_in - z, p_in - z, p_out - z, prev_out - z, color, -z)
		prev_in = p_in
		prev_out = p_out
	if leg > 0.0:
		for side: float in [-1.0, 1.0]:
			var x := side * (half_span + thickness / 2.0)
			LandmarkMeshes.box(st, centre + basis * Vector3(x, leg / 2.0, 0.0), Vector3(thickness / 2.0, leg / 2.0, hd), color.darkened(0.1), basis)


## The upper half of a torus standing upright across the road: its ring in
## the XY plane round `centre` (ground level), `ring_radius` to the middle of
## the tube, `tube_radius` thick, stretched `depth_scale` times along Z so it
## reads as a short tunnel. Faces above `top_from` (0..1 round the tube's
## outside) take `top_color` (icing on a donut).
static func half_torus(st: SurfaceTool, centre: Vector3, ring_radius: float, tube_radius: float, ring_segments: int,
		tube_segments: int, color: Color, top_color: Color, depth_scale := 1.0, top_from := 2.0) -> void:
	for i in ring_segments:
		var a0 := PI * float(i) / ring_segments
		var a1 := PI * float(i + 1) / ring_segments
		for j in tube_segments:
			var b0 := TAU * float(j) / tube_segments
			var b1 := TAU * float(j + 1) / tube_segments
			var p := [_torus_point(a0, b0, ring_radius, tube_radius, depth_scale), _torus_point(a1, b0, ring_radius, tube_radius, depth_scale),
				_torus_point(a1, b1, ring_radius, tube_radius, depth_scale), _torus_point(a0, b1, ring_radius, tube_radius, depth_scale)]
			var mid_b := (b0 + b1) / 2.0
			var mid_a := (a0 + a1) / 2.0
			var ring_dir := Vector3(cos(mid_a), sin(mid_a), 0.0)
			var out := ring_dir * cos(mid_b) + Vector3(0, 0, sin(mid_b))
			# The icing covers the side of the tube facing up and out.
			var up := out.dot(ring_dir) * 0.6 + out.y * 0.4
			var c := top_color if up > top_from else color.darkened(0.05 * (j % 2))
			PropMeshes._quad(st, centre + p[0], centre + p[1], centre + p[2], centre + p[3], c, out)


static func _torus_point(a: float, b: float, ring_radius: float, tube_radius: float, depth_scale: float) -> Vector3:
	var ring_dir := Vector3(cos(a), sin(a), 0.0)
	return ring_dir * (ring_radius + cos(b) * tube_radius) + Vector3(0, 0, sin(b) * tube_radius * depth_scale)


## A square lattice tower: four legs tapering from `base_half` at the foot to
## `top_half` at `height`, with cross-bracing every `level` metres. Bands
## alternate between color_a and color_b, `band` levels at a time.
## `curve` shapes the taper: 1 is a straight line, below 1 flares at the foot.
## Square-section struts, so it costs 12 triangles a strut.
static func lattice_tower(st: SurfaceTool, base: Vector3, height: float, base_half: float, top_half: float,
		level: float, strut: float, color_a: Color, color_b: Color, curve := 0.7, band := 1) -> void:
	var levels := maxi(int(height / level), 1)
	for l in levels:
		var y0 := height * l / levels
		var y1 := height * (l + 1) / levels
		var h0 := lerpf(base_half, top_half, pow(float(l) / levels, curve))
		var h1 := lerpf(base_half, top_half, pow(float(l + 1) / levels, curve))
		var c := color_a if (l / band) % 2 == 0 else color_b
		var corners0: Array[Vector3] = [Vector3(h0, y0, h0), Vector3(-h0, y0, h0), Vector3(-h0, y0, -h0), Vector3(h0, y0, -h0)]
		var corners1: Array[Vector3] = [Vector3(h1, y1, h1), Vector3(-h1, y1, h1), Vector3(-h1, y1, -h1), Vector3(h1, y1, -h1)]
		for k in 4:
			var k1 := (k + 1) % 4
			LandmarkMeshes.strut(st, base + corners0[k], base + corners1[k], strut * (1.4 if l < 2 else 1.0), c)
			# One diagonal brace per face, alternating direction up the tower.
			if l % 2 == 0:
				LandmarkMeshes.strut(st, base + corners0[k], base + corners1[k1], strut * 0.55, c)
			else:
				LandmarkMeshes.strut(st, base + corners0[k1], base + corners1[k], strut * 0.55, c)
			LandmarkMeshes.strut(st, base + corners1[k], base + corners1[k1], strut * 0.6, c)


## A pyramid on a square base of half size `half` (turned `yaw` radians),
## stepped faces shaded per side so the light reads from the chase camera.
static func pyramid(st: SurfaceTool, base: Vector3, half: float, height: float, color: Color, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var apex := base + Vector3.UP * height
	var corners: Array[Vector3] = []
	for k in 4:
		var a := PI / 4.0 + PI / 2.0 * k
		corners.append(base + b * Vector3(cos(a), 0, sin(a)) * half * sqrt(2.0))
	for k in 4:
		var c0 := corners[k]
		var c1 := corners[(k + 1) % 4]
		var mid := (c0 + c1) / 2.0
		var out := (mid - base).normalized() + Vector3.UP * (half / height)
		PropMeshes._tri(st, c0, c1, apex, color.darkened(0.05 * k), 0.0, out)


## A flat patch on the ground made of square cells `cell` metres wide over a
## rectangle of half size `half` round `centre`, at height `y`, keeping only
## cells `clear` says are off the road band (so a rug, a dry gorge or a
## piazza seems to run under the road). `colors` picks a colour per cell by
## `pattern(i, j) -> int` index, or the first colour when not valid.
static func ground_patch(st: SurfaceTool, centre: Vector3, half: Vector2, cell: float, y: float, colors: Array,
		clear: Callable, pattern := Callable()) -> int:
	var nx := maxi(int(half.x * 2.0 / cell), 1)
	var nz := maxi(int(half.y * 2.0 / cell), 1)
	var kept := 0
	for i in nx:
		for j in nz:
			var x0 := centre.x - half.x + i * cell
			var z0 := centre.z - half.y + j * cell
			var mid := Vector2(x0 + cell / 2.0, z0 + cell / 2.0)
			if not clear.call(mid, cell * 0.72):
				continue
			var c: Color = colors[0]
			if pattern.is_valid():
				c = colors[clampi(pattern.call(i, j), 0, colors.size() - 1)]
			PropMeshes._quad(st, Vector3(x0, y, z0), Vector3(x0 + cell, y, z0), Vector3(x0 + cell, y, z0 + cell),
				Vector3(x0, y, z0 + cell), c, Vector3.UP)
			kept += 1
	return kept


## A cliff of stacked rock slabs along a line from `a` to `b` (ground level),
## `height` tall, `thickness` deep, made of `blocks` slabs a layer with
## strata colours from `colors` (bottom to top). The face looks toward
## `facing`. Returns footprints (x, z, radius) along it.
static func cliff(st: SurfaceTool, a: Vector3, b: Vector3, height: float, thickness: float, layers: int,
		colors: Array[Color], facing: Vector3, seed_ := 1) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var along := b - a
	var length := along.length()
	var dir := along / length
	var yaw := atan2(dir.x, dir.z)
	var basis := Basis(Vector3.UP, yaw)
	var blocks := maxi(int(length / 9.0), 1)
	var seg := length / blocks
	var feet: Array[Vector3] = []
	for k in blocks:
		var top := height * rng.randf_range(0.75, 1.1)
		var shift := rng.randf_range(-0.6, 0.6)
		var mid := a + dir * (seg * (k + 0.5))
		for l in layers:
			var y0 := top * l / layers
			var y1 := top * (l + 1) / layers
			var inset := l * 0.5 + rng.randf_range(0.0, 0.6)
			var c: Color = colors[mini(l * colors.size() / layers, colors.size() - 1)]
			var centre := mid + facing * (shift - inset * 0.5) + Vector3.UP * (y0 + y1) / 2.0
			LandmarkMeshes.box(st, centre, Vector3((thickness - inset) / 2.0, (y1 - y0) / 2.0, seg / 2.0 + 0.2), c.darkened(rng.randf_range(0.0, 0.1)), basis)
		feet.append(Vector3(mid.x, mid.z, maxf(thickness, seg) / 2.0 + 1.0))
	return feet
