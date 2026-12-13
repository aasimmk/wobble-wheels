class_name TrackShortcut
extends TrackFeature
## A dirt path that leaves the road through a gap in the wall, cuts across
## the inside of a corner and rejoins the road further on. Cars on it count as
## on the road. A few stars along it reward finding it.
##
## `distance` is where it leaves the road and `end_distance` where it rejoins;
## `side` is +1 to leave on the right of the racing direction, -1 on the left.
## `offset` is unused.

const POST_COLOR := Color("7a5230")
const RAIL_COLORS := [Color("b07d4f"), Color("a0703f")]

@export var end_distance := 120.0
@export_enum("Left:-1", "Right:1") var side := 1
@export var width := 7.0
@export var fence_height := 0.9
@export var stars := 3

var points := PackedVector3Array()


func plan(track: Track) -> void:
	var start := track.index_at_distance(distance)
	var end := track.index_at_distance(end_distance)
	var edge := track.road_width / 2.0 * side
	var p0 := track.surface_point(start, edge)
	var p3 := track.surface_point(end, edge)
	var reach := p0.distance_to(p3) * 0.35
	# Leave and rejoin at 45 degrees to the road.
	var p1 := p0 + (track.tangents[start] + track.right_at(start) * side).normalized() * reach
	var p2 := p3 + (-track.tangents[end] + track.right_at(end) * side).normalized() * reach
	points.clear()
	var steps := maxi(roundi(p0.distance_to(p3) / 2.0), 8)
	for i in steps + 1:
		var t := float(i) / steps
		var p := p0.bezier_interpolate(p1, p2, p3, t)
		p.y = lerpf(p0.y, p3.y, t)
		points.append(p)
	track.add_path(points, width)


## Length of the path in metres.
func path_length() -> float:
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	return total


func build(track: Track) -> Node3D:
	var root := Node3D.new()
	root.add_child(_dirt())
	for fence_side: float in [-1.0, 1.0]:
		root.add_child(_fence(track, fence_side))
	for i in stars:
		var t := (i + 1.0) / (stars + 1.0)
		var at := roundi(t * (points.size() - 1))
		var star := StarPickup.new()
		star.position = points[at] + Vector3.UP * 0.9
		root.add_child(star)
	return root


func _right(i: int) -> Vector3:
	var a := points[maxi(i - 1, 0)]
	var b := points[mini(i + 1, points.size() - 1)]
	return (b - a).cross(Vector3.UP).normalized()


func _dirt() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var lift := Vector3.UP * 0.035
	var along := 0.0
	for i in points.size() - 1:
		var step := points[i].distance_to(points[i + 1])
		var a0 := points[i] - _right(i) * width / 2.0 + lift
		var a1 := points[i] + _right(i) * width / 2.0 + lift
		var b0 := points[i + 1] - _right(i + 1) * width / 2.0 + lift
		var b1 := points[i + 1] + _right(i + 1) * width / 2.0 + lift
		var verts := [a0, b0, a1, a1, b0, b1]
		var uvs := [Vector2(-width / 2.0, along), Vector2(-width / 2.0, along + step), Vector2(width / 2.0, along),
			Vector2(width / 2.0, along), Vector2(-width / 2.0, along + step), Vector2(width / 2.0, along + step)]
		for k in 6:
			st.set_uv(uvs[k])
			st.add_vertex(verts[k])
		along += step
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/materials/dirt.gdshader")
	mat.set_shader_parameter("half_width", width / 2.0)
	var mesh := MeshInstance3D.new()
	mesh.name = "Dirt"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


## A low fence along one edge of the path, outside the main road's walls only
## (it starts a metre inside the wall line so there is no slot to slip through).
func _fence(track: Track, fence_side: float) -> StaticBody3D:
	var limit := track.road_width / 2.0 + track.verge_width - 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in points.size() - 1:
		var a := points[i] + _right(i) * width / 2.0 * fence_side
		var b := points[i + 1] + _right(i + 1) * width / 2.0 * fence_side
		if _inside_road(track, a, limit) or _inside_road(track, b, limit):
			continue
		var up := Vector3.UP * fence_height
		var quad := [a, b, a + up, a + up, b, b + up]
		faces.append_array(PackedVector3Array(quad))
		# What you see: a wooden rail fence, a post at each point and two rails.
		var out := _right(i) * fence_side
		_wood(st, a, a, out, Vector2(-0.07, 0.07), Vector2(-0.05, fence_height + 0.08), POST_COLOR, true)
		for rail in 2:
			var y := fence_height * (0.45 + 0.5 * rail)
			_wood(st, a, b, out, Vector2(-0.03, 0.03), Vector2(y - 0.07, y + 0.07), RAIL_COLORS[(i + rail) % 2], false)
	var mat := TrackEnvironment.material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = mat

	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var fence := StaticBody3D.new()
	fence.name = "FenceRight" if fence_side > 0.0 else "FenceLeft"
	fence.add_to_group("walls")
	fence.physics_material_override = PhysicsMaterial.new()
	fence.physics_material_override.friction = 0.0
	fence.physics_material_override.bounce = 0.2
	fence.add_child(collider)
	fence.add_child(mesh)
	return fence


## A wooden beam from a to b (or, with `post`, an upright at a), with a
## cross-section of u (outward) by v (up).
static func _wood(st: SurfaceTool, a: Vector3, b: Vector3, out: Vector3, u: Vector2, v: Vector2, color: Color, post: bool) -> void:
	st.set_color(color)
	var along := (b - a).normalized() if not post else out.cross(Vector3.UP).normalized()
	if post:
		# Square post: four faces round the vertical axis.
		var dirs := [out, along, -out, -along]
		for k in 4:
			var d: Vector3 = dirs[k]
			var e: Vector3 = dirs[(k + 1) % 4]
			var c0 := a + d * u.y - e * u.y
			var c1 := a + d * u.y + e * u.y
			st.set_normal(d)
			for p in [c0 + Vector3.UP * v.x, c1 + Vector3.UP * v.x, c0 + Vector3.UP * v.y,
					c0 + Vector3.UP * v.y, c1 + Vector3.UP * v.x, c1 + Vector3.UP * v.y]:
				st.add_vertex(p)
		st.set_normal(Vector3.UP)
		var top := a + Vector3.UP * v.y
		for p in [top + (out + along) * u.y, top + (out - along) * u.y, top - (out + along) * u.y,
				top + (out + along) * u.y, top - (out + along) * u.y, top + (along - out) * u.y]:
			st.add_vertex(p)
		return
	var corners := [Vector2(u.x, v.x), Vector2(u.x, v.y), Vector2(u.y, v.y), Vector2(u.y, v.x)]
	var normals := [-out, Vector3.UP, out, Vector3.DOWN]
	for k in 4:
		var c0: Vector2 = corners[k]
		var c1: Vector2 = corners[(k + 1) % 4]
		var a0 := a + out * c0.x + Vector3.UP * c0.y
		var a1 := a + out * c1.x + Vector3.UP * c1.y
		var b0 := b + out * c0.x + Vector3.UP * c0.y
		var b1 := b + out * c1.x + Vector3.UP * c1.y
		st.set_normal(normals[k])
		for p in [a0, b0, a1, a1, b0, b1]:
			st.add_vertex(p)


static func _inside_road(track: Track, pos: Vector3, limit: float) -> bool:
	var index := track.nearest_index(pos)
	return absf(track.lateral_offset(pos, index)) < limit
