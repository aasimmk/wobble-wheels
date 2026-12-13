class_name TrackBarriers
## The visible side of a track's walls. Track._build_walls keeps the collision
## (a plain plane on the wall line) and calls build() for what you see:
##
## - a barrier in the track's `barrier_style`, standing just outside the wall
##   line, so its face is where the cars actually bump;
## - a concrete skirt below the surface where the road is raised;
## - a railing instead of the barrier on bridges and high raised sections.
##
## Nothing here has collision.

const SKIRT_COLOR := Color("cfc6b4")
const RAIL_COLOR := Color("eceae2")
const TYRE_COLOR := Color("2e2d30")
## Road raised this high above the ground (metres) gets a railing.
const RAILING_HEIGHT := 2.0
## Width of the barrier blocks and the radius of their rounded top.
const BLOCK_WIDTH := 0.5
const BLOCK_ROUND := 0.2
## The barrier starts this far under the surface, so banks never show a gap.
const SINK := 0.15
const TYRE_SPACING := 0.85
const TYRE_RADIUS := 0.41
## Tyre stacks are split into chunks this many samples long, so the ones off
## screen are culled.
const TYRE_CHUNK := 20


## Visible wall for one side (0 left, 1 right) of `track`.
static func build(track: Track, side_index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Barrier"
	var side := -1.0 if side_index == 0 else 1.0
	var tops := track.wall_tops[side_index]
	var bottoms := track.wall_bottoms[side_index]
	var kept := track.wall_kept[side_index]
	var n := tops.size()
	var ground := ground_level(track)

	var railing := elevated_samples(track)

	# Distance along the wall line, so blocks and tyres are evenly spaced.
	var along := PackedFloat32Array()
	along.resize(n + 1)
	for i in n:
		along[i + 1] = along[i] + Vector2(tops[i].x, tops[i].z).distance_to(Vector2(tops[(i + 1) % n].x, tops[(i + 1) % n].z))

	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blocks := SurfaceTool.new()
	blocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tyre_chunks: Array[Array] = []
	var has_blocks := false
	var has_trim := false

	for i in n:
		if not kept[i]:
			continue
		var j := (i + 1) % n
		var out_a := track.right_at(i) * side
		var out_b := track.right_at(j) * side
		var base_a := tops[i] - Vector3.UP * track.wall_height
		var base_b := tops[j] - Vector3.UP * track.wall_height
		# Concrete skirt from the ground up to a gently raised surface (or a
		# bank). Higher up, TrackDressing builds a deck on pillars instead.
		if not railing[i] and not railing[j] \
				and (base_a.y - bottoms[i] > 0.1 or base_b.y - bottoms[j] > 0.1):
			_skirt(trim, base_a, base_b, bottoms[i], bottoms[j], out_a, out_b, i)
			has_trim = true
		if railing[i] or railing[j]:
			_railing(trim, track, base_a, base_b, out_a, out_b)
			has_trim = true
		elif track.barrier_style == Track.BarrierStyle.TYRE_STACKS:
			var chunk := i / TYRE_CHUNK
			while tyre_chunks.size() <= chunk:
				tyre_chunks.append([])
			var start := ceilf(along[i] / TYRE_SPACING)
			var stop := along[i + 1] / TYRE_SPACING
			var k := start
			while k < stop:
				var t := (k * TYRE_SPACING - along[i]) / maxf(along[i + 1] - along[i], 0.001)
				var out := out_a.lerp(out_b, t).normalized()
				var pos := base_a.lerp(base_b, t) + out * TYRE_RADIUS
				tyre_chunks[chunk].append([pos, int(k)])
				k += 1.0
		else:
			_blocks(blocks, track.wall_height, base_a, base_b, out_a, out_b, along[i], along[i + 1], side < 0.0)
			has_blocks = true

	if has_blocks:
		var mat := ShaderMaterial.new()
		if track.barrier_style == Track.BarrierStyle.STADIUM:
			mat.shader = load("res://game/tracks/materials/stadium_barrier.gdshader")
		else:
			mat.shader = load("res://game/tracks/materials/barrier.gdshader")
		mat.set_shader_parameter("color_a", track.barrier_colors[0])
		mat.set_shader_parameter("color_b", track.barrier_colors[1 % track.barrier_colors.size()])
		var mesh := MeshInstance3D.new()
		mesh.name = "Blocks"
		mesh.mesh = blocks.commit()
		mesh.material_override = mat
		root.add_child(mesh)
	if has_trim:
		var mat := TrackEnvironment.material(Color.WHITE)
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mesh := MeshInstance3D.new()
		mesh.name = "Trim"
		mesh.mesh = trim.commit()
		mesh.material_override = mat
		root.add_child(mesh)
	if not tyre_chunks.is_empty():
		_add_tyres(root, track, tyre_chunks)
	return root


## The flat ground the track stands on.
static func ground_level(track: Track) -> float:
	var lowest := INF
	for p in track.samples:
		lowest = minf(lowest, p.y)
	return minf(lowest, 0.0)


## 1 where the road is a bridge or raised more than RAILING_HEIGHT off the
## ground: there it gets railings and stands on a deck and pillars.
static func elevated_samples(track: Track) -> PackedByteArray:
	var ground := ground_level(track)
	var n := track.sample_count()
	var out := PackedByteArray()
	out.resize(n)
	for i in n:
		# The road itself is raised (a bank only lifts the outer verge).
		var raised := track.samples[i].y - ground > RAILING_HEIGHT
		var bridge := is_bridge(track.wall_bottoms[0][i], ground) or is_bridge(track.wall_bottoms[1][i], ground)
		out[i] = 1 if raised or bridge else 0
	return out


## A wall that stops short of the ground (see Track._wall_bottom) is on a bridge.
static func is_bridge(bottom: float, ground: float) -> bool:
	return bottom > ground + 0.01


## Rounded block profile, (outward, up) from the surface at the wall line,
## with its normals. Inner face, rounded top, outer face.
static func _block_profile(height: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var r := BLOCK_ROUND
	out.append(Vector4(0.0, -SINK, -1.0, 0.0))
	for step in 4:
		var angle := PI - step * PI / 6.0
		out.append(Vector4(r + cos(angle) * r, height - r + sin(angle) * r, cos(angle), sin(angle)))
	for step in 4:
		var angle := PI / 2.0 - step * PI / 6.0
		out.append(Vector4(BLOCK_WIDTH - r + cos(angle) * r, height - r + sin(angle) * r, cos(angle), sin(angle)))
	out.append(Vector4(BLOCK_WIDTH, -SINK, 1.0, 0.0))
	return out


## Godot's front faces wind clockwise; `flip` reverses the triangles for the
## left wall, whose profile runs the other way round.
static func _blocks(st: SurfaceTool, height: float, base_a: Vector3, base_b: Vector3, out_a: Vector3, out_b: Vector3, along_a: float, along_b: float, flip: bool) -> void:
	var profile := _block_profile(height)
	var count := profile.size()
	for k in count - 1:
		var p0 := profile[k]
		var p1 := profile[k + 1]
		var u0 := float(k) / (count - 1)
		var u1 := float(k + 1) / (count - 1)
		var a0 := base_a + out_a * p0.x + Vector3.UP * p0.y
		var a1 := base_a + out_a * p1.x + Vector3.UP * p1.y
		var b0 := base_b + out_b * p0.x + Vector3.UP * p0.y
		var b1 := base_b + out_b * p1.x + Vector3.UP * p1.y
		var na0 := (out_a * p0.z + Vector3.UP * p0.w).normalized()
		var na1 := (out_a * p1.z + Vector3.UP * p1.w).normalized()
		var nb0 := (out_b * p0.z + Vector3.UP * p0.w).normalized()
		var nb1 := (out_b * p1.z + Vector3.UP * p1.w).normalized()
		var pos := [a0, b0, a1, b1]
		var nrm := [na0, nb0, na1, nb1]
		var uv := [Vector2(u0, along_a), Vector2(u0, along_b), Vector2(u1, along_a), Vector2(u1, along_b)]
		for idx in ([0, 2, 1, 2, 3, 1] if flip else [0, 1, 2, 2, 1, 3]):
			_vertex(st, pos[idx], nrm[idx], uv[idx])


static func _vertex(st: SurfaceTool, pos: Vector3, normal: Vector3, uv: Vector2) -> void:
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(pos)


## Concrete below a raised road, facing out from the track, in panels.
static func _skirt(st: SurfaceTool, base_a: Vector3, base_b: Vector3, bottom_a: float, bottom_b: float, out_a: Vector3, out_b: Vector3, index: int) -> void:
	var shade := 1.0 if index % 2 else 0.97
	st.set_color(SKIRT_COLOR * Color(shade, shade, shade))
	var a := Vector3(base_a.x, bottom_a, base_a.z) + out_a * BLOCK_WIDTH
	var b := Vector3(base_b.x, bottom_b, base_b.z) + out_b * BLOCK_WIDTH
	var a_top := base_a + out_a * BLOCK_WIDTH + Vector3.UP * 0.05
	var b_top := base_b + out_b * BLOCK_WIDTH + Vector3.UP * 0.05
	st.set_normal(out_a)
	for v in [a, b, a_top, a_top, b, b_top]:
		st.add_vertex(v)


## A low concrete kerb with posts and two rails on top: the bridge look.
static func _railing(st: SurfaceTool, track: Track, base_a: Vector3, base_b: Vector3, out_a: Vector3, out_b: Vector3) -> void:
	var accent := track.barrier_colors[1 % track.barrier_colors.size()]
	var h := track.wall_height
	# Kerb along the edge.
	_beam(st, base_a, base_b, out_a, out_b, Vector2(0.0, BLOCK_WIDTH), Vector2(-SINK, 0.32), SKIRT_COLOR)
	# Rails.
	var mid := BLOCK_WIDTH / 2.0
	_beam(st, base_a, base_b, out_a, out_b, Vector2(mid - 0.05, mid + 0.05), Vector2(0.68, 0.76), RAIL_COLOR)
	_beam(st, base_a, base_b, out_a, out_b, Vector2(mid - 0.07, mid + 0.07), Vector2(h - 0.1, h), accent)
	# One post per segment.
	var post := base_a + out_a * mid
	var along := (base_b - base_a).normalized()
	_post(st, post, along, out_a, 0.07, 0.32, h - 0.1, RAIL_COLOR)


## A beam with a rectangular cross-section (outward u0..u1, up v0..v1) from a to b.
static func _beam(st: SurfaceTool, base_a: Vector3, base_b: Vector3, out_a: Vector3, out_b: Vector3, u: Vector2, v: Vector2, color: Color) -> void:
	st.set_color(color)
	var corners := [Vector2(u.x, v.x), Vector2(u.x, v.y), Vector2(u.y, v.y), Vector2(u.y, v.x)]
	var normals := [Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, -1)]
	for k in 4:
		var c0: Vector2 = corners[k]
		var c1: Vector2 = corners[(k + 1) % 4]
		var nn: Vector2 = normals[k]
		var a0 := base_a + out_a * c0.x + Vector3.UP * c0.y
		var a1 := base_a + out_a * c1.x + Vector3.UP * c1.y
		var b0 := base_b + out_b * c0.x + Vector3.UP * c0.y
		var b1 := base_b + out_b * c1.x + Vector3.UP * c1.y
		st.set_normal((out_a * nn.x + Vector3.UP * nn.y).normalized())
		for p in [a0, b0, a1, a1, b0, b1]:
			st.add_vertex(p)


## A square vertical post of half-width `r` from v0 to v1 above `at`.
static func _post(st: SurfaceTool, at: Vector3, along: Vector3, out: Vector3, r: float, v0: float, v1: float, color: Color) -> void:
	st.set_color(color)
	var dirs := [out, along, -out, -along]
	for k in 4:
		var d: Vector3 = dirs[k]
		var e: Vector3 = dirs[(k + 1) % 4]
		var c0 := at + d * r - e * r
		var c1 := at + d * r + e * r
		st.set_normal(d)
		var verts := [c0 + Vector3.UP * v0, c1 + Vector3.UP * v0, c0 + Vector3.UP * v1,
			c0 + Vector3.UP * v1, c1 + Vector3.UP * v0, c1 + Vector3.UP * v1]
		for p in verts:
			st.add_vertex(p)
	# Cap.
	st.set_normal(Vector3.UP)
	var top := at + Vector3.UP * v1
	var c := [top + out * r + along * r, top + out * r - along * r, top - out * r - along * r, top - out * r + along * r]
	for p in [c[0], c[1], c[2], c[0], c[2], c[3]]:
		st.add_vertex(p)


static func _add_tyres(root: Node3D, track: Track, chunks: Array[Array]) -> void:
	var mesh := tyre_stack_mesh(track.wall_height)
	var mat := TrackEnvironment.material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	var painted := track.barrier_colors
	for chunk in chunks:
		if chunk.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = chunk.size()
		for k in chunk.size():
			var entry: Array = chunk[k]
			var pos: Vector3 = entry[0]
			var number: int = entry[1]
			var spin := float(number * 37 % 360)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, deg_to_rad(spin)), pos))
			var color := TYRE_COLOR
			if number % 4 == 3:
				color = painted[(number / 4) % painted.size()]
			mm.set_instance_color(k, color)
		var instance := MultiMeshInstance3D.new()
		instance.name = "Tyres"
		instance.multimesh = mm
		instance.material_override = mat
		# Hundreds of small tyres would cost more in the shadow passes than
		# they add; the barrier's own shading carries the shape.
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)


## Three stacked tyres, `height` tall in all, centred on the origin. The
## vertex colour is white on the tread and dark in the hole, so the
## instance colour paints the tread.
static func tyre_stack_mesh(height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 8
	var tyre := height / 3.0
	var outer := TYRE_RADIUS
	var inner := TYRE_RADIUS * 0.45
	for k in 3:
		var y0 := -0.05 + k * tyre
		# Bulging tread: two bands, out then in.
		var rings := [Vector2(outer * 0.86, y0 + 0.01), Vector2(outer, y0 + tyre * 0.5), Vector2(outer * 0.86, y0 + tyre - 0.01)]
		for band in 2:
			var r0: Vector2 = rings[band]
			var r1: Vector2 = rings[band + 1]
			var slope := Vector2(r1.y - r0.y, -(r1.x - r0.x)).normalized()
			for s in sides:
				var a0 := TAU * s / sides
				var a1 := TAU * (s + 1) / sides
				var d0 := Vector3(cos(a0), 0, sin(a0))
				var d1 := Vector3(cos(a1), 0, sin(a1))
				var n0 := (d0 * slope.x + Vector3.UP * slope.y).normalized()
				var n1 := (d1 * slope.x + Vector3.UP * slope.y).normalized()
				var p := [d0 * r0.x + Vector3.UP * r0.y, d1 * r0.x + Vector3.UP * r0.y,
					d0 * r1.x + Vector3.UP * r1.y, d1 * r1.x + Vector3.UP * r1.y]
				var nn := [n0, n1, n0, n1]
				st.set_color(Color.WHITE)
				for idx in [0, 1, 2, 1, 3, 2]:
					st.set_normal(nn[idx])
					st.add_vertex(p[idx])
	# Top of the stack: a ring of rubber around a dark hole.
	var top := -0.05 + 3.0 * tyre - 0.01
	for s in sides:
		var a0 := TAU * s / sides
		var a1 := TAU * (s + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var up := Vector3.UP * top
		st.set_normal(Vector3.UP)
		st.set_color(Color(0.85, 0.85, 0.85))
		for p in [d0 * outer * 0.86 + up, d1 * outer * 0.86 + up, d0 * inner + up,
				d1 * outer * 0.86 + up, d1 * inner + up, d0 * inner + up]:
			st.add_vertex(p)
		st.set_color(Color(0.08, 0.08, 0.08))
		var down := Vector3.UP * (top - 0.35)
		st.set_normal(-d0)
		for p in [d0 * inner + up, d1 * inner + up, d0 * inner + down,
				d1 * inner + up, d1 * inner + down, d0 * inner + down]:
			st.add_vertex(p)
		st.set_normal(Vector3.UP)
		for p in [d0 * inner + down, d1 * inner + down, Vector3.UP * (top - 0.35)]:
			st.add_vertex(p)
	return st.commit()
