class_name TrackDirtJump
extends TrackRamp
## A packed-dirt jump for monster truck arenas (arena plan, A4). It is a
## TrackRamp, so track_smoke drives it like every ramp (at the starter's
## gravity and at both ends of the racer band) and theme_smoke checks it
## leaves room beside it. Three shapes:
##
## - KICKER: the ramp's own wedge, in dirt.
## - TABLETOP: an up-slope, a flat top `top_length` long and a long gentle
##   down-slope, so a short hop lands on the top and a big one on the far side.
## - ROLLERS: two low humps in a row, `height` the taller; little air, lots
##   of bounce.
##
## Only the mesh and the look differ from a ramp; it has no other effect.
## The take-off face and sides are painted in the show's barrier colours,
## because plain dirt on a dirt floor is hard to see coming.

enum Shape { KICKER, TABLETOP, ROLLERS }

@export var shape := Shape.TABLETOP
## TABLETOP: length of the flat top, metres.
@export var top_length := 5.0
## TABLETOP: length of the down-slope as a share of the up-slope.
@export var down_share := 1.0
## ROLLERS: gap between the two humps, metres.
@export var roller_gap := 2.0


## A small hop off rollers is not a jump: track_smoke checks air time only
## on kickers and tabletops.
func expects_air() -> bool:
	return shape != Shape.ROLLERS


## Metres the jump covers along the lap, from its foot to its far end.
func footprint() -> float:
	match shape:
		Shape.TABLETOP:
			return length + top_length + length * down_share
		Shape.ROLLERS:
			return length * 2.0 + roller_gap
		_:
			return length / PEAK


func build(track: Track) -> Node3D:
	var foot := track.feature_transform(self)
	var body := StaticBody3D.new()
	# Local frame: +X along the racing direction from the foot, +Y up, Z across.
	var forward := -foot.basis.z
	body.transform = Transform3D(Basis(forward, foot.basis.y, forward.cross(foot.basis.y)), foot.origin)
	var profiles: Array[PackedVector2Array] = []
	match shape:
		Shape.KICKER:
			var reach := length / PEAK
			profiles.append(PackedVector2Array([Vector2(0, 0), Vector2(length, height), Vector2(reach, 0)]))
		Shape.TABLETOP:
			var top_end := length + top_length
			profiles.append(PackedVector2Array([Vector2(0, 0), Vector2(length, height), Vector2(top_end, height),
				Vector2(top_end + length * down_share, 0)]))
		Shape.ROLLERS:
			for k in 2:
				var start := k * (length + roller_gap)
				var h := height if k == 1 else height * 0.75
				profiles.append(PackedVector2Array([Vector2(start, 0), Vector2(start + length * 0.5, h), Vector2(start + length, 0)]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for profile in profiles:
		_extrude(st, profile)
		var points := PackedVector3Array()
		for p in profile:
			for z: float in [-width / 2.0, width / 2.0]:
				points.append(Vector3(p.x, p.y, z))
		var collider := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		collider.shape = hull
		body.add_child(collider)
	var mesh := MeshInstance3D.new()
	mesh.name = "Dirt"
	mesh.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/tracks/arena/dirt_jump.gdshader")
	var road := track.theme.road_params if track.theme else {}
	for key: StringName in [&"dirt_light", &"dirt_dark", &"rut_color", &"lip_color"]:
		if road.has(key):
			mat.set_shader_parameter(key, road[key])
	mat.set_shader_parameter("jump_height", height)
	mat.set_shader_parameter("painted", 1.0)
	if track.theme and track.theme.barrier_colors.size() >= 2:
		mat.set_shader_parameter("stripe_a", track.theme.barrier_colors[0])
		mat.set_shader_parameter("stripe_b", track.theme.barrier_colors[1])
	mesh.material_override = mat
	body.add_child(mesh)
	return body


## The profile (x along, y up) swept across the jump's width, with closed
## sides. UV: (metres along the surface, metres across); vertex colour red is
## the height share, for the shader's darker packed crest.
func _extrude(st: SurfaceTool, profile: PackedVector2Array) -> void:
	var half := width / 2.0
	var along := 0.0
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var seg := a.distance_to(b)
		var n2 := Vector2(-(b.y - a.y), b.x - a.x).normalized()
		var normal := Vector3(n2.x, n2.y, 0.0)
		# A slight bulge across the width so the top reads as heaped dirt.
		var quad := [Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half), Vector3(b.x, b.y, half), Vector3(a.x, a.y, half)]
		var uvs := [Vector2(along, -half), Vector2(along + seg, -half), Vector2(along + seg, half), Vector2(along, half)]
		_tri_quad(st, quad, uvs, normal, [a.y, b.y, b.y, a.y])
		along += seg
	# Sides: the profile filled down to the ground, each side facing out.
	for side: float in [-1.0, 1.0]:
		var z := half * side
		for i in range(1, profile.size() - 1):
			var tri := [Vector3(profile[0].x, 0, z), Vector3(profile[i].x, profile[i].y, z), Vector3(profile[i + 1].x, profile[i + 1].y, z)]
			_tri(st, tri, Vector3(0, 0, side))
		if profile[-1].y > 0.01:
			_tri(st, [Vector3(profile[0].x, 0, z), Vector3(profile[-1].x, profile[-1].y, z), Vector3(profile[-1].x, 0, z)], Vector3(0, 0, side))


func _tri_quad(st: SurfaceTool, quad: Array, uvs: Array, normal: Vector3, heights: Array) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	var geometric := (quad[1] - quad[0]).cross(quad[2] - quad[0]) as Vector3
	if geometric.dot(normal) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		st.set_color(Color(clampf(float(heights[i]) / maxf(height, 0.01), 0.0, 1.0), 0, 0))
		st.set_normal(normal)
		st.set_uv(uvs[i])
		st.add_vertex(quad[i])


func _tri(st: SurfaceTool, tri: Array, normal: Vector3) -> void:
	var order := [0, 1, 2]
	var geometric := (tri[1] - tri[0]).cross(tri[2] - tri[0]) as Vector3
	if geometric.dot(normal) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		st.set_color(Color(0.3, 0, 0))
		st.set_normal(normal)
		st.set_uv(Vector2((tri[i] as Vector3).x, (tri[i] as Vector3).y))
		st.add_vertex(tri[i])
