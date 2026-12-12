extends Node3D
## Flat driving area for item 2: a fenced field with ramps, a cone slalom and
## three big target cones (red, yellow, blue) for the playtest gate.
##
## Touching a target cone makes it bounce and fills its dot in the top-right
## corner. Each touch is printed as "[playtest] ..." so a session can be logged.
## Physics layers: 1 = world, 2 = cars, 3 (value 4) = loose props.

const SIZE := 200.0
const WALL_HEIGHT := 1.2

const TARGETS := {
	"red": {"color": Color("e63946"), "at": Vector3(30, 0, -20)},
	"yellow": {"color": Color("ffb703"), "at": Vector3(-30, 0, -50)},
	"blue": {"color": Color("219ebc"), "at": Vector3(12, 0, -85)},
}

signal target_touched(target_name: String)

var _dots := {}
var _touched: Array[String] = []
var _start_msec := 0


func _ready() -> void:
	_start_msec = Time.get_ticks_msec()
	TrackEnvironment.add_sky_and_sun(self)
	TrackEnvironment.add_ground(self, Vector3.ZERO, Vector2(SIZE, SIZE))
	_add_walls()
	_add_ramp(Vector3(0, 0, -30), 0.0, Vector3(8, 1.0, 5), Color("f4a261"))
	_add_ramp(Vector3(-45, 0, 0), 180.0, Vector3(12, 2.0, 6), Color("f4a261"))
	_add_ramp(Vector3(50, 0, -60), 90.0, Vector3(16, 1.4, 10), Color("f4a261"))
	for i in 8:
		_add_cone(Vector3(-15 + (1.2 if i % 2 else -1.2), 0, 10 - i * 8))
	for target_name in TARGETS:
		_add_target(target_name, TARGETS[target_name]["at"], TARGETS[target_name]["color"])
	_add_hud()


## Where cars start: near the south fence, facing north (-Z).
func spawn_transform() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 30))


func _add_walls() -> void:
	var half := SIZE / 2.0
	var color := Color("ffd166")
	_add_box(Vector3(SIZE, WALL_HEIGHT, 1), Vector3(0, WALL_HEIGHT / 2, -half), color)
	_add_box(Vector3(SIZE, WALL_HEIGHT, 1), Vector3(0, WALL_HEIGHT / 2, half), color)
	_add_box(Vector3(1, WALL_HEIGHT, SIZE), Vector3(-half, WALL_HEIGHT / 2, 0), color)
	_add_box(Vector3(1, WALL_HEIGHT, SIZE), Vector3(half, WALL_HEIGHT / 2, 0), color)


## A wedge that rises toward local -Z after rotating by yaw_degrees.
## size is (width, height, length).
func _add_ramp(at: Vector3, yaw_degrees: float, size: Vector3, color: Color) -> void:
	var prism := PrismMesh.new()
	prism.size = Vector3(size.z, size.y, size.x)
	prism.left_to_right = 1.0
	var ramp := StaticBody3D.new()
	ramp.position = at + Vector3.UP * size.y / 2.0
	ramp.rotation_degrees.y = 90.0 + yaw_degrees
	add_child(ramp)
	var mesh := MeshInstance3D.new()
	mesh.mesh = prism
	mesh.material_override = _material(color)
	ramp.add_child(mesh)
	var collider := CollisionShape3D.new()
	collider.shape = prism.create_convex_shape()
	ramp.add_child(collider)


func _add_cone(at: Vector3) -> void:
	var cone := RigidBody3D.new()
	cone.position = at + Vector3.UP * 0.4
	cone.mass = 0.4
	cone.collision_layer = 4
	cone.collision_mask = 1 | 2 | 4
	add_child(cone)
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = 0.8
	var collider := CollisionShape3D.new()
	collider.shape = shape
	cone.add_child(collider)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.04
	mesh.bottom_radius = 0.32
	mesh.height = 0.8
	mesh.radial_segments = 10
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = mesh
	mesh_node.material_override = _material(Color("fb8500"))
	cone.add_child(mesh_node)


func _add_target(target_name: String, at: Vector3, color: Color) -> void:
	var root := Node3D.new()
	root.name = "Target_" + target_name
	root.position = at
	add_child(root)

	var post := StaticBody3D.new()
	root.add_child(post)
	var post_shape := CylinderShape3D.new()
	post_shape.radius = 0.8
	post_shape.height = 3.0
	var post_collider := CollisionShape3D.new()
	post_collider.shape = post_shape
	post_collider.position.y = 1.5
	post.add_child(post_collider)

	var material := _material(color)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 0.9
	cone.height = 2.4
	var cone_node := MeshInstance3D.new()
	cone_node.mesh = cone
	cone_node.position.y = 1.2
	cone_node.material_override = material
	post.add_child(cone_node)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	var ball_node := MeshInstance3D.new()
	ball_node.mesh = ball
	ball_node.position.y = 2.8
	ball_node.material_override = material
	post.add_child(ball_node)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	root.add_child(area)
	var area_shape := CylinderShape3D.new()
	area_shape.radius = 1.8
	area_shape.height = 3.0
	var area_collider := CollisionShape3D.new()
	area_collider.shape = area_shape
	area_collider.position.y = 1.5
	area.add_child(area_collider)
	area.body_entered.connect(func(_body): _on_target(target_name, post, material))


func _on_target(target_name: String, post: Node3D, material: StandardMaterial3D) -> void:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(post, "scale", Vector3(1.25, 1.25, 1.25), 0.08)
	tween.tween_property(post, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var glow := create_tween()
	glow.tween_property(material, "emission_energy_multiplier", 1.5, 0.05)
	glow.tween_property(material, "emission_energy_multiplier", 0.0, 0.8)

	var seconds := (Time.get_ticks_msec() - _start_msec) / 1000.0
	print("[playtest] %s cone touched at %.1f s" % [target_name, seconds])
	target_touched.emit(target_name)
	if _touched.has(target_name):
		return
	_touched.append(target_name)
	_set_dot(target_name, true)
	if _touched.size() == TARGETS.size():
		print("[playtest] all three cones touched, order: %s" % ", ".join(_touched))
		get_tree().create_timer(2.5).timeout.connect(_reset_dots)


func _reset_dots() -> void:
	_touched.clear()
	for target_name in _dots:
		_set_dot(target_name, false)


func _add_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var row := HBoxContainer.new()
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.offset_left = -230.0
	row.offset_right = -24.0
	row.offset_top = 24.0
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 14)
	layer.add_child(row)
	for target_name in TARGETS:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(56, 56)
		row.add_child(dot)
		_dots[target_name] = dot
		_set_dot(target_name, false)


func _set_dot(target_name: String, filled: bool) -> void:
	var style := StyleBoxFlat.new()
	var color: Color = TARGETS[target_name]["color"]
	style.bg_color = color if filled else Color(1, 1, 1, 0.45)
	style.set_corner_radius_all(28)
	style.set_border_width_all(4 if filled else 7)
	style.border_color = Color.WHITE if filled else color
	_dots[target_name].add_theme_stylebox_override("panel", style)


func _add_box(size: Vector3, at: Vector3, color: Color) -> void:
	var box := StaticBody3D.new()
	box.add_to_group("walls")
	box.position = at
	add_child(box)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	box.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = mesh
	mesh_node.material_override = _material(color)
	box.add_child(mesh_node)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	return material
