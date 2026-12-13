extends Node3D
## Look at ambient life meshes (ambient life plan, A4) without a track:
##   godot --path . res://tools/life_gallery.tscn -- --kinds=gull,dolphin,jet \
##       --screenshot=/abs/path.png [--view=side|top|front] [--wait=1] [--night]
## Lays the kinds out in rows, each scaled to fit a 4 m cell (the scale is
## printed; --true_size keeps metres), lit like a day track, with the glow
## look of the scenery props. Prints each kind's triangle count and budget.

const CELL := 4.0


func _ready() -> void:
	var theme: WorldTheme = null
	if DevTools.args.has("night"):
		theme = load("res://game/tracks/themes/tokyo.tres") as WorldTheme
	TrackEnvironment.add_sky_and_sun(self, theme)
	var kinds: PackedStringArray = String(DevTools.args.get("kinds", "bird,butterfly")).split(",", false)
	var cols := mini(kinds.size(), 6)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/prop.gdshader")
	for i in kinds.size():
		var kind := kinds[i]
		var mesh := LifeMeshes.get_mesh(kind)
		var aabb := mesh.get_aabb()
		var big := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		var s := 1.0 if DevTools.args.has("true_size") else CELL * 0.8 / maxf(big, 0.001)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.scale = Vector3.ONE * s
		var col := i % cols
		var row := i / cols
		node.position = Vector3((col - (cols - 1) / 2.0) * CELL, 0.4 - aabb.position.y * s, row * CELL)
		add_child(node)
		var tris := LifeMeshes.triangle_count(mesh)
		var label := Label3D.new()
		label.text = "%s\n%d/%d x%.2f" % [kind, tris, LifeMeshes.budget(kind), s]
		label.font_size = 64
		label.pixel_size = 0.006
		label.position = node.position + Vector3(0, 0.05, 1.7)
		label.rotation_degrees.x = -50.0
		add_child(label)
		print("[life_gallery] %s: %d triangles (budget %d), size %s m, shown x%.2f" % [kind, tris, LifeMeshes.budget(kind), aabb.size.snapped(Vector3.ONE * 0.01), s])
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120.0, 120.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = TrackEnvironment.material(Color("9cc8a0"))
	add_child(floor_mesh)
	var rows := (kinds.size() + cols - 1) / cols
	var camera := Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.current = true
	var mid := Vector3(0, 1.0, (rows - 1) * CELL / 2.0)
	var reach := maxf(cols, rows) * CELL * 0.45 + 2.0
	match String(DevTools.args.get("view", "three_quarter")):
		"side":
			camera.look_at_from_position(mid + Vector3(0.0, 1.5, reach + 3.0), mid)
		"top":
			camera.look_at_from_position(mid + Vector3(0.0, reach + 4.0, 0.5), mid)
		"front":
			camera.look_at_from_position(mid + Vector3(0.0, 2.0, -reach - 3.0), mid)
		_:
			camera.look_at_from_position(mid + Vector3(reach * 0.35, reach * 0.6, reach * 0.8), mid)
