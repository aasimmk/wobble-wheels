extends Node3D
## Look at the city offices and places to eat (CityShops, gameplay review G6)
## without a track, fronts toward the camera, drawn the way the street draws
## them (a MultiMesh with each set's first tint), in one row seen from
## across the street:
##   godot --path . res://tools/shop_gallery.tscn -- --screenshot=/abs/shops.png \
##       [--cities=paris,tokyo] [--night] [--zoom=1] [--wait=1]
## Prints each building's triangle count.

const CITIES: Array[String] = ["paris", "london", "new_york", "tokyo", "sydney", "rome", "cairo", "dubai", "agra", "mumbai", "rio", "san_francisco"]
const CELL_X := 15.0


func _ready() -> void:
	var theme: WorldTheme = null
	if DevTools.args.has("night"):
		theme = load("res://game/tracks/themes/tokyo.tres") as WorldTheme
	TrackEnvironment.add_sky_and_sun(self, theme)
	var cities: PackedStringArray = PackedStringArray(CITIES)
	if DevTools.args.has("cities"):
		cities = String(DevTools.args["cities"]).split(",", false)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/tracks/scenery/prop.gdshader")
	var count := 0
	for row in cities.size():
		var scenery := load("res://game/tracks/scenery/%s.tres" % cities[row]) as Scenery
		var sets: Array[PropSet] = []
		for set: PropSet in scenery.props:
			if set.frontage and CityShops.get_mesh(set.builder) != null:
				sets.append(set)
		for set in sets:
			var mesh := set.resolve_mesh()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.use_colors = true
			mm.mesh = mesh
			mm.instance_count = 1
			# Turn the front (-Z) toward the camera at +Z.
			mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
			mm.set_instance_color(0, Color.WHITE)
			var tint := set.tints[0] if not set.tints.is_empty() else Color.WHITE
			var lin := tint.srgb_to_linear()
			mm.set_instance_custom_data(0, Color(lin.r, lin.g, lin.b, 0.0))
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = material
			node.position = Vector3(count * CELL_X, 0.0, 0.0)
			count += 1
			add_child(node)
			var tris := 0
			for s in mesh.get_surface_count():
				tris += (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			print("[shop_gallery] %s: %d triangles, %s m" % [set.builder, tris, mesh.get_aabb().size.snapped(Vector3.ONE * 0.1)])
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = TrackEnvironment.material(Color("b9b4aa"))
	add_child(floor_mesh)
	var camera := Camera3D.new()
	camera.fov = 45.0
	add_child(camera)
	camera.current = true
	# From across the street, a little above a car's camera.
	var mid := Vector3((count - 1) * CELL_X / 2.0, 14.0, 0.0)
	var reach := count * CELL_X * 0.62 + 10.0
	camera.look_at_from_position(mid + Vector3(0.0, -6.0, reach), mid)
	# --zoom=N: look at the Nth building (from 0) up close, for its sign.
	if DevTools.args.has("zoom"):
		var at := Vector3(int(DevTools.args["zoom"]) * CELL_X, 5.5, 0.0)
		camera.look_at_from_position(at + Vector3(0.0, -2.0, 16.0), at)
