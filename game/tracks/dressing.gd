class_name TrackDressing
## Visual detail added to a built track (phase V1 of docs/VISUAL_POLISH_PLAN.md):
## kerbs on tight corners, grass tufts and flowers on the verges, advertising
## boards along the straights, and the deck, abutments and pillars of any
## bridge. Pure decoration: no collision, and the road, verges and walls are
## left exactly as Track built them.

const CONCRETE := Color("cfc6b4")
const CONCRETE_DARK := Color("aaa192")
## An arena bridge's underside and the beams across it (arena plan, A5).
const ARENA_UNDERSIDE := Color("2e2a38")
const ARENA_BEAM := Color("1c1a24")
## Kerb across the road edge: from this far inside it to this far outside it.
const KERB_INSIDE := 0.25
const KERB_OUTSIDE := 1.15
## Samples a kerb run reaches past the tight part at each end.
const KERB_PAD := 2
## Plants are grouped this many samples per MultiMesh, so each group can be
## culled and faded on its own.
const PLANT_CHUNK := 12
const PLANT_RANGE := 42.0
## Tufts per square metre of verge, and chance of a flower cluster per sample and side.
const TUFT_DENSITY := 0.32
const FLOWER_CHANCE := 0.4
const FLOWER_COLORS := [Color("fbf8ef"), Color("f6d55c"), Color("f5a6c8"), Color("c3a6e6"), Color("f6a05a")]
## Advertising boards: invented brands from the content plan, and the game.
const BRANDS := ["WOBBLE WHEELS", "Steinhau", "Lumière", "Brenner", "Falcetta", "Sparkwell", "Tsumuji", "Ashby"]
const BOARD_COLORS := [
	[Color("fdfcdc"), Color("e76f51")],
	[Color("264653"), Color("f1faee")],
	[Color("e9c46a"), Color("264653")],
	[Color("2a9d8f"), Color("fdfcdc")],
	[Color("f4a261"), Color("3d2c2e")],
	[Color("fdfcdc"), Color("2a9d8f")],
	[Color("9d79bc"), Color("fdfcdc")],
	[Color("90be6d"), Color("1d3557")],
]
const BOARD_WIDTH := 6.5
const BOARD_HEIGHT := 1.6
## Boards keep this far (metres along the lap) from the start line, where the
## start area stands, and this far apart.
const BOARD_START_CLEAR := 55.0
const BOARD_SPACING := 60.0
const MAX_BOARDS := 8
const BOARD_ANGLE := deg_to_rad(40.0)
const DECK_DEPTH := 0.9
const PILLAR_SPACING := 4


static func build(track: Track) -> void:
	var root := Node3D.new()
	root.name = "Dressing"
	track.add_child(root)
	_build_kerbs(track, root)
	if track.theme == null or track.theme.verge_plants:
		_build_plants(track, root)
	# Arenas carry no sponsor boards (arena plan, A3): the stands stand there.
	if track.theme == null or track.theme.arena_kit == null:
		_build_boards(track, root)
	_build_bridges(track, root)


# --- Kerbs -----------------------------------------------------------------

static func _build_kerbs(track: Track, root: Node3D) -> void:
	var n := track.sample_count()
	var half := track.road_width / 2.0
	# Which side (+1 right, -1 left) wants a kerb at each sample, or 0.
	var want := PackedInt32Array()
	want.resize(n)
	for i in n:
		var curvature := track.curvature_at(i, 3)
		if absf(curvature) * track.kerb_radius > 1.0:
			want[i] = -1 if curvature > 0.0 else 1  # inside of the turn
	var padded := want.duplicate()
	for i in n:
		if want[i] == 0:
			continue
		for k in range(-KERB_PAD, KERB_PAD + 1):
			var j := posmod(i + k, n)
			if padded[j] == 0:
				padded[j] = want[i]
	# Drop samples where a shortcut leaves the road.
	for i in n:
		if padded[i] != 0 and not track.paths.is_empty():
			if track._distance_to_paths(track.surface_point(i, half * padded[i])) < 1.5:
				padded[i] = 0

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for i in n:
		var j := (i + 1) % n
		var side := padded[i]
		if side == 0 or padded[j] != side:
			continue
		# Taper the ends of each run.
		var taper_a := _kerb_taper(padded, i, side)
		var taper_b := _kerb_taper(padded, j, side)
		_kerb_segment(track, st, i, j, side, taper_a, taper_b)
		any = true
	if not any:
		return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/materials/kerb.gdshader")
	mat.set_shader_parameter("color_a", track.theme.kerb_colors[0])
	mat.set_shader_parameter("color_b", track.theme.kerb_colors[1 % track.theme.kerb_colors.size()])
	var mesh := MeshInstance3D.new()
	mesh.name = "Kerbs"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)


## 1 inside a kerb run, falling to 0.25 at its first and last sample.
static func _kerb_taper(sides: PackedInt32Array, i: int, side: int) -> float:
	var n := sides.size()
	var reach := 0
	for k in 3:
		if sides[posmod(i - k - 1, n)] != side or sides[(i + k + 1) % n] != side:
			break
		reach += 1
	return 0.25 + 0.25 * reach


static func _kerb_segment(track: Track, st: SurfaceTool, i: int, j: int, side: int, taper_a: float, taper_b: float) -> void:
	var half := track.road_width / 2.0
	# Across the kerb: road-side lip, crest, outer lip, as (fraction, lift).
	var profile := [Vector2(0.0, 0.03), Vector2(0.45, 0.085), Vector2(1.0, 0.04)]
	var along_a := track.distances[i]
	var along_b := track.distances[i] + track.sample_spacing
	var points_a: Array[Vector3] = []
	var points_b: Array[Vector3] = []
	for p: Vector2 in profile:
		var la := (half - KERB_INSIDE + (KERB_INSIDE + KERB_OUTSIDE) * taper_a * p.x) * side
		var lb := (half - KERB_INSIDE + (KERB_INSIDE + KERB_OUTSIDE) * taper_b * p.x) * side
		points_a.append(track.surface_point(i, la) + track.surface_normal(i, la) * p.y)
		points_b.append(track.surface_point(j, lb) + track.surface_normal(j, lb) * p.y)
	for c in 2:
		var u0: float = profile[c].x
		var u1: float = profile[c + 1].x
		var a0 := points_a[c]
		var a1 := points_a[c + 1]
		var b0 := points_b[c]
		var b1 := points_b[c + 1]
		var normal := (b0 - a0).cross(a1 - a0).normalized()
		if normal.y < 0.0:
			normal = -normal
		st.set_normal(normal)
		var verts := [a0, b0, a1, a1, b0, b1]
		var uvs := [Vector2(u0, along_a), Vector2(u0, along_b), Vector2(u1, along_a),
			Vector2(u1, along_a), Vector2(u0, along_b), Vector2(u1, along_b)]
		for k in 6:
			st.set_uv(uvs[k])
			st.add_vertex(verts[k])


# --- Plants ----------------------------------------------------------------

static func _build_plants(track: Track, root: Node3D) -> void:
	var n := track.sample_count()
	var half := track.road_width / 2.0
	var outer := half + track.verge_width
	var near := half + KERB_OUTSIDE + 0.3
	var far := outer - 0.45
	if far <= near:
		return
	var tuft_mesh := _tuft_mesh()
	var flower_mesh := _flower_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/materials/plants.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var per_sample := track.sample_spacing * (far - near) * TUFT_DENSITY
	var chunk_start := 0
	while chunk_start < n:
		var tufts: Array[Transform3D] = []
		var tuft_tints := PackedColorArray()
		var flowers: Array[Transform3D] = []
		var flower_colors := PackedColorArray()
		for i in range(chunk_start, mini(chunk_start + PLANT_CHUNK, n)):
			var j := (i + 1) % n
			for side: float in [-1.0, 1.0]:
				var count := int(per_sample) + (1 if rng.randf() < fmod(per_sample, 1.0) else 0)
				for k in count:
					# More tufts toward the wall, where no wheels reach.
					var lateral := (far - (far - near) * pow(rng.randf(), 1.7)) * side
					var at := _plant_transform(track, i, j, rng.randf(), lateral, rng)
					if at == Transform3D():
						continue
					tufts.append(at.scaled_local(Vector3.ONE * rng.randf_range(0.75, 1.35)))
					var shade := rng.randf_range(0.85, 1.12)
					tuft_tints.append(Color(shade, shade, shade, 0.0))
				if rng.randf() < FLOWER_CHANCE:
					var color: Color = FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
					var centre := rng.randf_range(near + 0.4, far) * side
					var t := rng.randf()
					for k in rng.randi_range(3, 6):
						var at := _plant_transform(track, i, j, clampf(t + rng.randf_range(-0.25, 0.25), 0.0, 1.0), centre + rng.randf_range(-0.6, 0.6), rng)
						if at == Transform3D():
							continue
						flowers.append(at.scaled_local(Vector3.ONE * rng.randf_range(0.8, 1.2)))
						flower_colors.append(Color(color, 1.0))
		if Quality.tufts_enabled():  # off below High; the RNG still runs, so flowers don't move
			_add_plant_chunk(root, "Tufts", tuft_mesh, mat, tufts, tuft_tints)
		_add_plant_chunk(root, "Flowers", flower_mesh, mat, flowers, flower_colors)
		chunk_start += PLANT_CHUNK


## Where a plant stands on the verge between samples i and j, upright on the
## (possibly banked) surface, or an empty transform if a shortcut is there.
static func _plant_transform(track: Track, i: int, j: int, t: float, lateral: float, rng: RandomNumberGenerator) -> Transform3D:
	var pos := track.surface_point(i, lateral).lerp(track.surface_point(j, lateral), t)
	if not track.paths.is_empty() and track._distance_to_paths(pos) < 1.0:
		return Transform3D()
	var up := track.surface_normal(i, lateral)
	var basis := Basis(up, rng.randf() * TAU) * _align_up(up)
	return Transform3D(basis, pos + up * 0.01)


static func _align_up(up: Vector3) -> Basis:
	if up.is_equal_approx(Vector3.UP):
		return Basis()
	var axis := Vector3.UP.cross(up).normalized()
	return Basis(axis, Vector3.UP.angle_to(up))


static func _add_plant_chunk(root: Node3D, kind: String, mesh: Mesh, mat: Material, transforms: Array[Transform3D], custom: PackedColorArray) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# White instance colours: the Compatibility renderer reads vertex COLOR as
	# black on a MultiMesh without them (Low quality preset).
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, custom[k])
	var instance := MultiMeshInstance3D.new()
	instance.name = kind
	instance.multimesh = mm
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = PLANT_RANGE
	instance.visibility_range_end_margin = 6.0
	instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	root.add_child(instance)


## Five grass blades fanned around the origin. UV.x 0 marks "use the vertex colour".
static func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color("4f7f33")
	var tip := Color("a9cf63")
	for b in 6:
		var angle := TAU * b / 6.0 + 0.4 * (b % 2)
		var dir := Vector3(cos(angle), 0, sin(angle))
		var side := dir.cross(Vector3.UP).normalized()
		var height := 0.28 + 0.1 * ((b * 7) % 3)
		var lean := dir * (0.08 + 0.04 * (b % 3))
		var root_pos := dir * 0.04
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2.ZERO)
		st.set_color(base)
		st.add_vertex(root_pos - side * 0.035)
		st.set_color(base)
		st.add_vertex(root_pos + side * 0.035)
		st.set_color(tip)
		st.add_vertex(root_pos + lean + Vector3.UP * height)
	return st.commit()


## A small chunky flower: a green stem and a puffy head the instance colours.
static func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := Color("4f7f33")
	var head_y := 0.3
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2.ZERO)
	st.set_color(stem)
	for v in [Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0), Vector3(0, head_y, 0),
			Vector3(0, 0, -0.02), Vector3(0, 0, 0.02), Vector3(0, head_y, 0)]:
		st.add_vertex(v)
	# Head: five petals round a centre, as a low double-sided cone.
	var petals := 5
	var radius := 0.13
	var centre := Vector3(0, head_y + 0.03, 0)
	for p in petals * 2:
		var a0 := TAU * p / (petals * 2)
		var a1 := TAU * (p + 1) / (petals * 2)
		var r0 := radius if p % 2 == 0 else radius * 0.55
		var r1 := radius if (p + 1) % 2 == 0 else radius * 0.55
		var e0 := Vector3(cos(a0) * r0, head_y, sin(a0) * r0)
		var e1 := Vector3(cos(a1) * r1, head_y, sin(a1) * r1)
		st.set_uv(Vector2(1.0, 0.0))
		st.set_color(Color.WHITE)
		st.add_vertex(centre)
		st.add_vertex(e0)
		st.add_vertex(e1)
	return st.commit()


# --- Advertising boards ----------------------------------------------------

static func _build_boards(track: Track, root: Node3D) -> void:
	var n := track.sample_count()
	var ground := TrackBarriers.ground_level(track)
	var reach := maxi(roundi(8.0 / track.sample_spacing), 2)
	var placed: Array[float] = []
	var side := 1.0
	for i in n:
		if placed.size() >= MAX_BOARDS:
			break
		var at := track.distances[i]
		if at < BOARD_START_CLEAR or at > track.length - BOARD_START_CLEAR:
			continue
		var too_close := false
		for other in placed:
			if absf(other - at) < BOARD_SPACING:
				too_close = true
		if too_close:
			continue
		# Straight for at least 16 m either side.
		var straight := true
		for k in range(-reach, reach + 1):
			if absf(track.curvature_at(posmod(i + k, n), 3)) > 1.0 / 110.0:
				straight = false
				break
		if not straight:
			continue
		for attempt in 2:
			var s := side if attempt == 0 else -side
			var spot := _board_spot(track, i, s, ground)
			if spot != Transform3D():
				_add_board(root, spot, placed.size())
				placed.append(at)
				side = -s
				break


## Transform of a board behind the wall at sample i, facing the road, or an
## empty transform if the spot is not clear.
static func _board_spot(track: Track, i: int, side: float, ground: float) -> Transform3D:
	var side_index := 0 if side < 0.0 else 1
	if track.wall_kept[side_index][i] == 0:
		return Transform3D()
	var top := track.wall_tops[side_index][i]
	var surface := top.y - track.wall_height
	if TrackBarriers.is_bridge(track.wall_bottoms[side_index][i], ground) or surface - ground > 0.5:
		return Transform3D()
	var out := track.right_at(i) * side
	var pos := Vector3(top.x, surface, top.z) + out * 3.4
	# Keep clear of every other part of the track (and any shortcut).
	var n := track.sample_count()
	var keep := track.road_width / 2.0 + track.verge_width + 4.0
	for k in n:
		var ring := absi(k - i)
		if mini(ring, n - ring) * track.sample_spacing < 30.0:
			continue  # the board's own stretch of road
		if Vector2(track.samples[k].x - pos.x, track.samples[k].z - pos.z).length() < keep:
			return Transform3D()
	if not track.paths.is_empty() and track._distance_to_paths(pos) < 6.0:
		return Transform3D()
	# +Z faces the road, turned toward oncoming cars so the brand reads from
	# the driving line, the way trackside boards are angled.
	var z := (-out * cos(BOARD_ANGLE) - track.tangents[i] * sin(BOARD_ANGLE)).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, Vector3.UP, z), pos)


static func _add_board(root: Node3D, at: Transform3D, number: int) -> void:
	var colors: Array = BOARD_COLORS[number % BOARD_COLORS.size()]
	var back: Color = colors[0]
	var ink: Color = colors[1]
	var text: String = BRANDS[number % BRANDS.size()]
	var board := Node3D.new()
	board.name = "Board%d" % number
	board.transform = at
	root.add_child(board)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bottom := 1.25
	var w := BOARD_WIDTH / 2.0
	# Panel with a white frame, then two legs.
	_box(st, Vector3(0, bottom + BOARD_HEIGHT / 2.0, -0.08), Vector3(w + 0.08, BOARD_HEIGHT / 2.0 + 0.08, 0.06), Color("f1efe8"))
	_box(st, Vector3(0, bottom + BOARD_HEIGHT / 2.0, -0.01), Vector3(w, BOARD_HEIGHT / 2.0, 0.02), back)
	_box(st, Vector3(0, bottom + BOARD_HEIGHT / 2.0, -0.15), Vector3(w, BOARD_HEIGHT / 2.0, 0.02), back)
	for leg_x: float in [-w * 0.7, w * 0.7]:
		_box(st, Vector3(leg_x, bottom / 2.0, -0.12), Vector3(0.09, bottom / 2.0 + 0.1, 0.09), Color("8a8580"))
	var mat := TrackEnvironment.material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = mat
	board.add_child(mesh)

	var label := Label3D.new()
	label.text = text
	label.font_size = 128
	label.outline_size = 0
	label.modulate = ink
	# Unshaded, so the text reads even on a board facing away from the sun.
	label.shaded = false
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# About 0.62 em per character in the default font; fit 85% of the panel.
	label.pixel_size = minf(0.0105, BOARD_WIDTH * 0.85 / (text.length() * 0.62 * label.font_size))
	label.position = Vector3(0, bottom + BOARD_HEIGHT / 2.0, 0.02)
	board.add_child(label)
	# The same brand on the back, for anyone seeing it from another part of the lap.
	var back_label := label.duplicate() as Label3D
	back_label.position = Vector3(0, bottom + BOARD_HEIGHT / 2.0, -0.16)
	back_label.rotation = Vector3(0, PI, 0)
	board.add_child(back_label)


## Axis-aligned box (in the SurfaceTool's space) of half-size `half` at `centre`.
static func _box(st: SurfaceTool, centre: Vector3, half: Vector3, color: Color) -> void:
	st.set_color(color)
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for a in 3:
		var n: Vector3 = axes[a]
		var u: Vector3 = axes[(a + 1) % 3]
		var v: Vector3 = axes[(a + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var c := centre + n * s * (half * n).length()
			var du := u * (half * u).length()
			var dv := v * (half * v).length()
			st.set_normal(n * s)
			var quad := [c - du - dv, c + du - dv, c + du + dv, c - du - dv, c + du + dv, c - du + dv]
			if s < 0.0:
				quad = [c - du - dv, c + du + dv, c + du - dv, c - du - dv, c - du + dv, c + du + dv]
			for p in quad:
				st.add_vertex(p)


# --- Bridges ---------------------------------------------------------------

static func _build_bridges(track: Track, root: Node3D) -> void:
	var n := track.sample_count()
	var ground := TrackBarriers.ground_level(track)
	# Raised road and bridges stand on a deck and pillars; lower humps keep
	# the barrier's concrete skirt.
	var bridge := TrackBarriers.elevated_samples(track)
	if bridge.count(1) == 0:
		return
	var half := track.road_width / 2.0
	var edge := half + track.verge_width + TrackBarriers.BLOCK_WIDTH
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# An arena's bridge is part of the show (arena plan, A5): fascias in the
	# show's colour and a dark underside with cross beams, so a truck passing
	# under reads it as a bridge in shadow, not a pale ceiling.
	var arena := track.theme != null and track.theme.arena_kit != null
	var underside := ARENA_UNDERSIDE if arena else CONCRETE_DARK
	var fascia := track.barrier_colors[0] if arena else CONCRETE
	var beam_every := maxi(roundi(4.0 / track.sample_spacing), 1)
	for i in n:
		var j := (i + 1) % n
		if not (bridge[i] or bridge[j]):
			continue
		var la := track.surface_point(i, -edge)
		var ra := track.surface_point(i, edge)
		var lb := track.surface_point(j, -edge)
		var rb := track.surface_point(j, edge)
		var down := Vector3.DOWN * DECK_DEPTH
		# Underside.
		_quad(st, la + down, lb + down, ra + down, rb + down, Vector3.DOWN, underside)
		if arena and i % beam_every == 0:
			var beam := Vector3.DOWN * (DECK_DEPTH + 0.35)
			var span := (lb - la) * 0.25
			_quad(st, la + beam, la + beam + span, ra + beam, ra + beam + span, Vector3.DOWN, ARENA_BEAM)
		# Fascias on both sides, with a slim painted band along the top.
		var right := track.right_at(i)
		_quad(st, la + down, lb + down, la, lb, -right, fascia)
		_quad(st, ra + down, rb + down, ra, rb, right, fascia)
		# Abutment where the bridge meets a raised approach.
		if bridge[i] != bridge[j]:
			var at := i if bridge[j] else j
			var l := track.surface_point(at, -edge)
			var r := track.surface_point(at, edge)
			var lg := Vector3(l.x, ground, l.z)
			var rg := Vector3(r.x, ground, r.z)
			_quad(st, lg, rg, l + down, r + down, track.tangents[at] * (1.0 if bridge[j] else -1.0), CONCRETE)
	var mat := TrackEnvironment.material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.85
	var mesh := MeshInstance3D.new()
	mesh.name = "BridgeDeck"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	root.add_child(mesh)
	_build_pillars(track, root, bridge, ground, half + track.verge_width * 0.55)


static func _build_pillars(track: Track, root: Node3D, bridge: PackedByteArray, ground: float, lateral: float) -> void:
	var n := track.sample_count()
	var half := track.road_width / 2.0
	var keep := half + track.verge_width + 1.3
	var arena := track.theme != null and track.theme.arena_kit != null
	var mat := TrackEnvironment.material(track.barrier_colors[0].darkened(0.35) if arena else CONCRETE)
	mat.roughness = 0.85
	var since := PILLAR_SPACING
	for i in n:
		since += 1
		if not bridge[i] or since < PILLAR_SPACING:
			continue
		var placed := false
		for l: float in [-lateral, lateral]:
			var top := track.surface_point(i, l) + Vector3.DOWN * DECK_DEPTH
			# Never on another road passing underneath (or its verges).
			var clear := true
			for k in n:
				var ring := absi(k - i)
				if mini(ring, n - ring) * track.sample_spacing < 30.0:
					continue
				var p := track.samples[k]
				if p.y < top.y - 1.0 and Vector2(p.x - top.x, p.z - top.z).length() < keep:
					clear = false
					break
			if not clear:
				continue
			var height := top.y - ground
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.55
			cylinder.bottom_radius = 0.65
			cylinder.height = height
			cylinder.radial_segments = 12
			cylinder.rings = 1
			var pillar := MeshInstance3D.new()
			pillar.name = "Pillar"
			pillar.mesh = cylinder
			pillar.material_override = mat
			pillar.position = Vector3(top.x, ground + height / 2.0, top.z)
			root.add_child(pillar)
			placed = true
		if placed:
			since = 0


## Two triangles a0 b0 a1 / a1 b0 b1 with one normal and colour.
static func _quad(st: SurfaceTool, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, normal: Vector3, color: Color) -> void:
	st.set_color(color)
	st.set_normal(normal)
	for p in [a0, b0, a1, a1, b0, b1]:
		st.add_vertex(p)
