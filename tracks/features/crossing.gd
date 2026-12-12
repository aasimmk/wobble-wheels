class_name TrackCrossing
extends TrackFeature
## A zebra crossing painted across the road (city street kit, content plan
## A5): white bars along the driving direction, `length` metres deep. Paint
## only: no collision and no effect on cars.

@export var length := 4.0
## Width of each bar and of the gap after it, across the road, metres.
@export var bar := 0.6
@export var gap := 0.6

## Lift above the road (the road sits at 0.02; surface patches at 0.035).
const LIFT := 0.03


func build(track: Track) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := track.road_width / 2.0 - 0.9
	var first := track.index_at_distance(distance)
	var steps := maxi(ceili(length / track.sample_spacing), 1)
	var x := -half
	while x + bar <= half:
		for k in steps:
			var i := (first + k) % track.sample_count()
			var j := (i + 1) % track.sample_count()
			var a0 := track.surface_point(i, x) + Vector3.UP * LIFT
			var a1 := track.surface_point(i, x + bar) + Vector3.UP * LIFT
			var b0 := track.surface_point(j, x) + Vector3.UP * LIFT
			var b1 := track.surface_point(j, x + bar) + Vector3.UP * LIFT
			var normal := (b0 - a0).cross(a1 - a0).normalized()
			if normal.y < 0.0:
				normal = -normal
			st.set_normal(normal)
			for v in [a0, b0, a1, a1, b0, b1]:
				st.add_vertex(v)
		x += bar + gap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("f1f2ee")
	mat.roughness = 0.6
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var root := Node3D.new()
	root.add_child(mesh)
	return root
