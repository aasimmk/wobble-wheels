class_name Countryside
extends Node3D
## The countryside round a track (phase V3), apart from the scattered props:
## rolling hills with far-off woods on a ring round the flat ground, a ring of
## mountains at the horizon, the open sea, a city skyline and landmarks (a
## windmill with turning sails, a barn, a small lake). What moves in the
## background (birds, butterflies, the balloon, boats) is Life's.
##
## Pure decoration: no collision, and nothing here moves the simulation.

## Hills: angular segments and rings from the ground plane's edge outward.
const HILL_SEGMENTS := 120
const HILL_RINGS := 20
## How far the hills reach past the ground plane's far corner, in metres.
const HILL_REACH := 430.0
## Distance over which the hills rise from the flat ground.
const HILL_RISE := 45.0
const MOUNTAIN_SEGMENTS := 84
## Landmark footprints (radius seen from above, metres) and distance band
## beyond the wall: name -> [radius, band_min, band_max].
const LANDMARKS := {
	"windmill": [7.8, 8.0, 26.0],
	"barn": [9.5, 6.0, 24.0],
	"lake": [13.0, 4.0, 22.0],
}

## Every landmark placed on the ground: {"name", "position" (track space), "radius"}.
var landmarks: Array[Dictionary] = []

var _track: Track
var _scatter: PropScatter
var _centre := Vector2.ZERO
var _half := Vector2.ZERO
var _noise: FastNoiseLite
var _scenery: Scenery

## Height of the sea surface, a hair above the ground plane: on the sea side
## the water covers the outer strip of the ground (see SHORE_INSET).
const SEA_LEVEL := 0.04
## How far inside the ground plane's edge the shoreline runs, metres, so the
## sea is in sight from a road along the shore.
const SHORE_INSET := 22.0


## Hills, mountains, sea, skyline and landmarks. Landmarks reserve their
## ground in `scatter`, so call this before the scatter builds its props.
func build(track: Track, scenery: Scenery, scatter: PropScatter) -> void:
	_track = track
	_scatter = scatter
	_scenery = scenery
	_centre = scatter.ground_rect.get_center()
	_half = scatter.ground_rect.size / 2.0
	_noise = FastNoiseLite.new()
	_noise.seed = scatter.track_seed()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.0075
	_noise.fractal_octaves = 3
	if scenery.hills:
		_build_hills(scenery)
	if scenery.mountains:
		_build_mountains(scenery)
	if scenery.sea:
		_build_sea()
	if scenery.skyline:
		_build_skyline(scenery)
	var k := 0
	for landmark_name in scenery.landmarks:
		_place_landmark(landmark_name, float(k) / maxf(scenery.landmarks.size(), 1))
		k += 1


# --- Hills --------------------------------------------------------------------

## Distance from the middle of the ground to the edge of the ground plane,
## looking along `dir`.
func _rect_reach(dir: Vector2) -> float:
	var rx := _half.x / maxf(absf(dir.x), 0.0001)
	var rz := _half.y / maxf(absf(dir.y), 0.0001)
	return minf(rx, rz)


## How far `p` (x, z) is outside the ground plane, measured from the middle.
func _beyond_ground(p: Vector2) -> float:
	var off := p - _centre
	var r := off.length()
	if r < 0.001:
		return -_half.x
	return r - _rect_reach(off / r)


## Hill height at `p`, `beyond` metres outside the ground plane. Just under
## the ground plane inside it, so the seam never shows.
func _hill_height(p: Vector2, beyond: float) -> float:
	if beyond <= 0.0:
		return -0.03 + beyond * 0.02
	var rise := smoothstep(0.0, HILL_RISE, beyond)
	var n := _noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5
	var amp := lerpf(4.0, 24.0, smoothstep(30.0, 260.0, beyond))
	var land := -0.03 + rise * (0.6 + amp * n * n * 1.6) * _scenery.hill_height
	var wet := sea_weight(p)
	if wet <= 0.0:
		return land
	# A gentle beach sloping down under the water.
	var under := -0.03 - minf(beyond * 0.05, 8.0)
	return lerpf(land, under, wet)


## 1 looking out to open sea from the middle of the ground, 0 on land,
## easing between over the edges of the sea's arc.
func sea_weight(p: Vector2) -> float:
	return sea_weight_off(_scenery, p - _centre)


## sea_weight for an offset from the middle of the ground. Static, so the
## prop scatter can keep props on the beach before the countryside exists.
static func sea_weight_off(scenery: Scenery, off: Vector2) -> float:
	if scenery == null or not scenery.sea:
		return 0.0
	if off.length_squared() < 1.0:
		return 0.0
	var heading := deg_to_rad(scenery.sea_heading)
	var diff := absf(angle_difference(off.angle(), heading))
	var half := deg_to_rad(scenery.sea_arc) / 2.0
	return 1.0 - smoothstep(half - 0.35, half + 0.05, diff)


## True if something of `radius` at `p` (track space x, z) would stand in
## the track's sea. Works before the countryside is built (landmarks use it).
static func in_sea(track: Track, p: Vector2, radius: float) -> bool:
	if track.scenery == null or not track.scenery.sea:
		return false
	var rect := PropScatter.ground_rect_for(track)
	var off := p - rect.get_center()
	var r := off.length()
	if r < 1.0:
		return false
	var w := sea_weight_off(track.scenery, off)
	if w <= 0.0:
		return false
	return r + radius + 2.0 > shore_reach(rect.size / 2.0, off / r, w)


## Distance from the middle of the ground (half size `half`) to the shoreline
## in direction `dir`, for a sea weight `w` there (see _build_sea).
static func shore_reach(half: Vector2, dir: Vector2, w: float) -> float:
	var reach := minf(half.x / maxf(absf(dir.x), 0.0001), half.y / maxf(absf(dir.y), 0.0001))
	return lerpf(reach + 600.0, reach - SHORE_INSET, w)


func _build_hills(scenery: Scenery) -> void:
	var outer := _half.length() + HILL_REACH
	var grid: Array[PackedVector3Array] = []
	var beyond: Array[PackedFloat32Array] = []
	for ring in HILL_RINGS + 1:
		var f := pow(float(ring) / HILL_RINGS, 1.7)
		var row := PackedVector3Array()
		var row_beyond := PackedFloat32Array()
		for s in HILL_SEGMENTS:
			var a := TAU * s / HILL_SEGMENTS
			var dir := Vector2(cos(a), sin(a))
			var edge := _rect_reach(dir)
			var r := lerpf(edge - 12.0, outer, f)
			var p := _centre + dir * r
			row.append(Vector3(p.x, _hill_height(p, r - edge), p.y))
			row_beyond.append(r - edge)
		grid.append(row)
		beyond.append(row_beyond)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := scenery.hill_colors
	for ring in HILL_RINGS:
		for s in HILL_SEGMENTS:
			var t := (s + 1) % HILL_SEGMENTS
			var a0 := grid[ring][s]
			var a1 := grid[ring][t]
			var b0 := grid[ring + 1][s]
			var b1 := grid[ring + 1][t]
			var e := (beyond[ring][s] + beyond[ring + 1][t]) / 2.0
			for tri: Array in [[a0, b0, a1], [a1, b0, b1]]:
				var mid: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
				# Patchwork fields: one colour per 70 m cell, lighter up high.
				var cell := Vector2i(floori(mid.x / 70.0), floori(mid.z / 70.0))
				var color := colors[absi(hash(cell)) % colors.size()]
				color = color.lightened(clampf(mid.y / 60.0, 0.0, 0.15))
				_hill_tri(st, tri[0], tri[1], tri[2], color, clampf(e / 30.0, 0.0, 1.0))
	_add_hill_trees(st, scenery.hill_trees)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/hills.gdshader")
	if scenery.ground_tones.size() >= 3:
		mat.set_shader_parameter("green_dark", scenery.ground_tones[0])
		mat.set_shader_parameter("green_mid", scenery.ground_tones[1])
		mat.set_shader_parameter("green_light", scenery.ground_tones[2])
	var mesh := MeshInstance3D.new()
	mesh.name = "Hills"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## One upward-facing flat triangle; `blend` goes in UV.x for the hills shader.
func _hill_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, blend: float) -> void:
	var n := (b - a).cross(c - a)
	if n.y > 0.0:
		var swap := b
		b = c
		c = swap
		n = -n
	st.set_color(color)
	st.set_normal(-n.normalized())
	st.set_uv(Vector2(blend, 0.0))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## Little woods dotted over the hills, part of the hills mesh (no extra draw call).
func _add_hill_trees(st: SurfaceTool, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _scatter.track_seed() + 404
	var greens := [Color("3f8a45"), Color("4f9a3a"), Color("2f7d4f"), Color("5fa83f")]
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 8:
		tries += 1
		# Woods in clumps: a clump centre, then a few trees round it.
		var a := rng.randf() * TAU
		var dir := Vector2(cos(a), sin(a))
		var edge := _rect_reach(dir)
		var centre := _centre + dir * (edge + rng.randf_range(25.0, 230.0))
		for k in rng.randi_range(3, 7):
			var p := centre + Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0))
			var height := rng.randf_range(5.0, 9.0)
			var radius := height * rng.randf_range(0.28, 0.36)
			var color: Color = greens[rng.randi() % greens.size()]
			var pine := rng.randf() < 0.45
			var b := _beyond_ground(p)
			if b < 20.0 or sea_weight(p) > 0.2:
				continue
			var base := Vector3(p.x, _hill_height(p, b) - 0.5, p.y)
			_hill_tree(st, base, height, radius, color, pine)
			placed += 1


func _hill_tree(st: SurfaceTool, base: Vector3, height: float, radius: float, color: Color, pine: bool) -> void:
	var sides := 5
	var top := base + Vector3.UP * height
	var mid := base + Vector3.UP * height * (0.25 if pine else 0.55)
	var r := radius if pine else radius * 1.2
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0)) * r
		var d1 := Vector3(cos(a1), 0, sin(a1)) * r
		var shade := color.lightened(0.1) if k % 2 == 0 else color
		var out := (d0 + d1).normalized()
		_flat_tri(st, mid + d0, mid + d1, top, shade, out + Vector3.UP * 0.5)
		var low := base + Vector3.UP * (0.6 if pine else height * 0.2)
		_flat_tri(st, mid + d0, mid + d1, low, shade.darkened(0.15), out - Vector3.UP * 0.5)


func _flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, out: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
		n = -n
	st.set_color(color)
	st.set_normal(-n.normalized())
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


# --- Mountains ------------------------------------------------------------------

func _build_mountains(scenery: Scenery) -> void:
	var outer := _half.length() + HILL_REACH
	var rng := RandomNumberGenerator.new()
	rng.seed = _scatter.track_seed() + 909
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 2:
		var radius := outer - 60.0 + row * 190.0
		var base_height := 36.0 + row * 30.0
		var color: Color = scenery.mountain_colors[mini(row, scenery.mountain_colors.size() - 1)]
		var peaks := PackedFloat32Array()
		for s in MOUNTAIN_SEGMENTS:
			var a := TAU * s / MOUNTAIN_SEGMENTS
			var n := _noise.get_noise_2d(cos(a) * 900.0 + row * 500.0, sin(a) * 900.0) * 0.5 + 0.5
			# Every other point is a peak, the rest saddles, for a jagged ridge.
			var jag := rng.randf_range(0.75, 1.15) if s % 2 == 0 else rng.randf_range(0.45, 0.65)
			peaks.append(base_height * (0.6 + 1.3 * n) * jag)
		var top := 0.0
		for h in peaks:
			top = maxf(top, h)
		for s in MOUNTAIN_SEGMENTS:
			var t := (s + 1) % MOUNTAIN_SEGMENTS
			var a0 := TAU * s / MOUNTAIN_SEGMENTS
			var a1 := TAU * (s + 1) / MOUNTAIN_SEGMENTS
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var c := Vector3(_centre.x, 0, _centre.y)
			var foot0 := c + d0 * (radius - 40.0) + Vector3.DOWN * 12.0
			var foot1 := c + d1 * (radius - 40.0) + Vector3.DOWN * 12.0
			var mid0 := c + d0 * radius + Vector3.UP * peaks[s] * 0.5
			var mid1 := c + d1 * radius + Vector3.UP * peaks[t] * 0.5
			var ridge0 := c + d0 * (radius + 50.0) + Vector3.UP * peaks[s]
			var ridge1 := c + d1 * (radius + 50.0) + Vector3.UP * peaks[t]
			var inward := -(d0 + d1).normalized()
			var mid_dir := Vector2(d0.x + d1.x, d0.z + d1.z).normalized()
			if sea_weight(_centre + mid_dir * 100.0) > 0.4:
				continue
			for tri: Array in [[foot0, foot1, mid0], [mid0, foot1, mid1], [mid0, mid1, ridge0], [ridge0, mid1, ridge1]]:
				var y: float = maxf(maxf(tri[0].y, tri[1].y), tri[2].y)
				var shade := color.lightened(0.06) if (s + row) % 2 == 0 else color
				if y > top * 0.8 and tri[2] in [ridge0, ridge1]:
					shade = scenery.snow_color
				_flat_tri(st, tri[0], tri[1], tri[2], shade, inward + Vector3.UP * 0.3)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	var mesh := MeshInstance3D.new()
	mesh.name = "Mountains"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


# --- Landmarks ------------------------------------------------------------------

## Finds clear ground for a landmark, starting `fraction` of the way round
## the lap, reserves it and builds the landmark there.
func _place_landmark(landmark_name: String, fraction: float) -> void:
	if not LANDMARKS.has(landmark_name):
		push_warning("Countryside: unknown landmark '%s'" % landmark_name)
		return
	var spec: Array = LANDMARKS[landmark_name]
	var radius: float = spec[0]
	var n := _track.sample_count()
	var rng := RandomNumberGenerator.new()
	rng.seed = _scatter.track_seed() + hash(landmark_name)
	var start := roundi((0.2 + fraction) * n) % n
	var outer := _track.road_width / 2.0 + _track.verge_width + PropScatter.WALL_THICKNESS
	for attempt in 240:
		var i := (start + attempt * 5) % n
		var side := 1.0 if (attempt + rng.randi()) % 2 == 0 else -1.0
		var band := rng.randf_range(spec[1], spec[2])
		var flat := Vector3(_track.samples[i].x, 0.0, _track.samples[i].z)
		var pos := flat + _track.right_at(i) * side * (outer + band + radius)
		if not _scatter.is_clear(pos, radius):
			continue
		_scatter.reserve(pos, radius + 2.0)
		landmarks.append({"name": landmark_name, "position": pos, "radius": radius})
		# Face the road, a little toward oncoming cars.
		var to_road := (flat - pos).normalized()
		var facing := (to_road - _track.tangents[i] * 0.5 * side).normalized()
		facing.y = 0.0
		var basis := Basis(Vector3.UP.cross(facing).normalized(), Vector3.UP, facing.normalized())
		match landmark_name:
			"windmill": _build_windmill(Transform3D(basis, pos))
			"barn": _build_barn(Transform3D(basis, pos))
			"lake": _build_lake(pos, radius, rng)
		return
	push_warning("Countryside: no room for the %s" % landmark_name)


static func _landmark_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.7
	return mat


func _build_windmill(at: Transform3D) -> void:
	var root := Node3D.new()
	root.name = "Windmill"
	root.transform = at
	add_child(root)
	var mat := _landmark_material()
	var tower := MeshInstance3D.new()
	tower.name = "Tower"
	tower.mesh = PropMeshes.get_mesh("windmill")
	tower.material_override = mat
	root.add_child(tower)
	var sails := Spinner.new()
	sails.name = "Sails"
	sails.mesh = PropMeshes.get_mesh("windmill_sails")
	sails.material_override = mat
	sails.position = PropMeshes.WINDMILL_HUB
	root.add_child(sails)


func _build_barn(at: Transform3D) -> void:
	var barn := MeshInstance3D.new()
	barn.name = "Barn"
	barn.transform = at
	barn.mesh = PropMeshes.get_mesh("barn")
	barn.material_override = _landmark_material()
	add_child(barn)


## A flat lake with a wobbly shore and a sandy rim.
func _build_lake(pos: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var points := 22
	var shore := PackedFloat32Array()
	for k in points:
		shore.append(radius * rng.randf_range(0.72, 0.86))
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sand := Color("e6d6a3")
	for k in points:
		var t := (k + 1) % points
		var d0 := Vector3(cos(TAU * k / points), 0, sin(TAU * k / points))
		var d1 := Vector3(cos(TAU * t / points), 0, sin(TAU * t / points))
		var w0 := d0 * shore[k] + Vector3.UP * 0.05
		var w1 := d1 * shore[t] + Vector3.UP * 0.05
		var centre := Vector3.UP * 0.05
		water.set_normal(Vector3.UP)
		for v: Array in [[centre, 1.0], [w0, 0.0], [w1, 0.0]]:
			water.set_uv(Vector2(v[1], 0.0))
			water.add_vertex(v[0])
		var o0 := d0 * (shore[k] + 1.8) + Vector3.UP * 0.025
		var o1 := d1 * (shore[t] + 1.8) + Vector3.UP * 0.025
		var i0 := d0 * (shore[k] - 0.3) + Vector3.UP * 0.035
		var i1 := d1 * (shore[t] - 0.3) + Vector3.UP * 0.035
		rim.set_normal(Vector3.UP)
		rim.set_color(sand)
		for v in [i0, o0, i1, o0, o1, i1]:
			rim.add_vertex(v)
	var lake := Node3D.new()
	lake.name = "Lake"
	lake.position = pos
	add_child(lake)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://game/tracks/scenery/lake.gdshader")
	var water_mesh := MeshInstance3D.new()
	water_mesh.name = "Water"
	water_mesh.mesh = water.commit()
	water_mesh.material_override = water_mat
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.add_child(water_mesh)
	var rim_mat := _landmark_material()
	rim_mat.roughness = 0.95
	var rim_mesh := MeshInstance3D.new()
	rim_mesh.name = "Shore"
	rim_mesh.mesh = rim.commit()
	rim_mesh.material_override = rim_mat
	rim_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.add_child(rim_mesh)


# --- Sea and skyline -------------------------------------------------------------

## The sea: a fan over the sea's arc, from a shoreline SHORE_INSET metres
## inside the ground's edge out to the horizon. Toward the ends of the arc the
## shoreline swings far out, so the water tapers away behind the hills, which
## dip under it there (see _hill_height). UV.x runs 0 at the shoreline to 1
## far out, for the sea shader's shallows.
func _build_sea() -> void:
	var outer := _half.length() + HILL_REACH + 900.0
	var segments := 96
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var centre := Vector3(_centre.x, SEA_LEVEL, _centre.y)
	for k in segments:
		var a0 := TAU * k / segments
		var a1 := TAU * (k + 1) / segments
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var w0 := sea_weight(_centre + d0 * 1000.0)
		var w1 := sea_weight(_centre + d1 * 1000.0)
		if w0 <= 0.0 and w1 <= 0.0:
			continue
		var shore0 := shore_reach(_half, d0, w0)
		var shore1 := shore_reach(_half, d1, w1)
		var rings: Array[float] = [0.0, 0.25, 1.0]
		var radii0: Array[float] = [shore0, shore0 + 110.0, maxf(outer, shore0 + 200.0)]
		var radii1: Array[float] = [shore1, shore1 + 110.0, maxf(outer, shore1 + 200.0)]
		for r in 2:
			var p00 := centre + Vector3(d0.x, 0, d0.y) * radii0[r]
			var p01 := centre + Vector3(d1.x, 0, d1.y) * radii1[r]
			var p10 := centre + Vector3(d0.x, 0, d0.y) * radii0[r + 1]
			var p11 := centre + Vector3(d1.x, 0, d1.y) * radii1[r + 1]
			for v: Array in [[p00, rings[r]], [p10, rings[r + 1]], [p11, rings[r + 1]], [p00, rings[r]], [p11, rings[r + 1]], [p01, rings[r]]]:
				st.set_uv(Vector2(v[1], 0.0))
				st.add_vertex(v[0])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/sea.gdshader")
	var mesh := MeshInstance3D.new()
	mesh.name = "Sea"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## Building silhouettes round the horizon in two hazy rows, one mesh: a low
## near row on the flat apron and a taller far row.
func _build_skyline(scenery: Scenery) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _scatter.track_seed() + 515
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[Vector4] = [Vector4(70.0, 150.0, 8.0, 26.0), Vector4(190.0, 330.0, 16.0, 46.0)]
	for row in rows.size():
		var spec := rows[row]
		var color: Color = scenery.skyline_colors[mini(row, scenery.skyline_colors.size() - 1)]
		var a := 0.0
		while a < TAU:
			var dir := Vector2(cos(a), sin(a))
			var r := _rect_reach(dir) + rng.randf_range(spec.x, spec.y)
			var width := rng.randf_range(14.0, 30.0)
			var height := rng.randf_range(spec.z, spec.w)
			var p := _centre + dir * r
			var base := Vector3(p.x, -0.5, p.y)
			var right := Vector3(-dir.y, 0.0, dir.x)
			var depth := rng.randf_range(10.0, 18.0)
			var shade := color.darkened(rng.randf_range(0.0, 0.12))
			LandmarkMeshes.box(st, base + Vector3.UP * (height / 2.0), Vector3(width / 2.0, height / 2.0, depth / 2.0), shade,
				Basis(right, Vector3.UP, Vector3(dir.x, 0, dir.y)))
			# Sloping grey roofs on about half of them, a dome now and then.
			if rng.randf() < 0.5:
				PropMeshes._frustum(st, base + Vector3.UP * height, width * 0.45, width * 0.2, height * 0.12, 4, shade.darkened(0.15), 0.0)
			elif rng.randf() < 0.12:
				PropMeshes._blob(st, base + Vector3.UP * height, Vector3(width * 0.3, width * 0.3, width * 0.3), shade.lightened(0.1), 0.0, rng.randi(), 0.0, true)
			a += (width * 1.05) / r
	var mat := _landmark_material()
	mat.roughness = 1.0
	var mesh := MeshInstance3D.new()
	mesh.name = "Skyline"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


## Windmill sails: turn slowly about their own axis (local Z).
class Spinner extends MeshInstance3D:
	var speed := 0.6

	func _process(delta: float) -> void:
		rotate_object_local(Vector3.BACK, speed * delta)
