extends Node3D
## Grey-box car built from primitive meshes. The art pass (item 8) replaces it
## with a real model that exposes the same two arrays. The nose faces -Z.

@export var body_color := Color("e63946")
@export var trim_color := Color("f1faee")
@export var glass_color := Color("a8dadc")
@export var tyre_color := Color("1d1d1f")

## Pivots that turn left and right with the steering.
var front_wheels: Array[Node3D] = []
## Nodes that spin around X as the car rolls.
var wheel_spinners: Array[Node3D] = []
## Where dust and drift smoke start, in model space (origin at ground level).
## A hovering racer puts it under its body, for a downdraft.
var effect_anchor := Vector3(0.0, 0.12, 0.8)

var _paint_material: StandardMaterial3D


func _ready() -> void:
	_paint_material = _material(body_color)
	_box(Vector3(1.3, 0.45, 2.2), Vector3(0, 0.5, 0), body_color, _paint_material)
	_box(Vector3(1.0, 0.42, 1.0), Vector3(0, 0.93, 0.2), glass_color)
	_box(Vector3(1.04, 0.06, 1.04), Vector3(0, 1.17, 0.2), body_color, _paint_material)
	_box(Vector3(1.32, 0.16, 0.12), Vector3(0, 0.42, -1.12), trim_color)
	_box(Vector3(0.3, 0.12, 0.05), Vector3(-0.42, 0.6, -1.11), Color("ffd166"))
	_box(Vector3(0.3, 0.12, 0.05), Vector3(0.42, 0.6, -1.11), Color("ffd166"))
	_box(Vector3(0.24, 0.5, 2.22), Vector3(0, 0.51, 0), trim_color)

	for x in [-0.7, 0.7]:
		front_wheels.append(_wheel(Vector3(x, 0.32, -0.72)))
		_wheel(Vector3(x, 0.32, 0.75))


func _wheel(at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	var spinner := Node3D.new()
	pivot.add_child(spinner)
	wheel_spinners.append(spinner)

	var tyre := CylinderMesh.new()
	tyre.top_radius = 0.32
	tyre.bottom_radius = 0.32
	tyre.height = 0.28
	tyre.radial_segments = 12
	var tyre_node := MeshInstance3D.new()
	tyre_node.mesh = tyre
	tyre_node.material_override = _material(tyre_color)
	tyre_node.rotation.z = PI / 2.0
	spinner.add_child(tyre_node)

	# A white bar across the hub so the spin is visible.
	var hub := MeshInstance3D.new()
	var hub_mesh := BoxMesh.new()
	hub_mesh.size = Vector3(0.3, 0.42, 0.1)
	hub.mesh = hub_mesh
	hub.material_override = _material(trim_color)
	spinner.add_child(hub)
	return pivot


## Repaint the body, e.g. in a racer's colour.
func set_paint(color: Color) -> void:
	body_color = color
	if _paint_material:
		_paint_material.albedo_color = color


func _box(size: Vector3, at: Vector3, color: Color, material: StandardMaterial3D = null) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material if material else _material(color)
	add_child(node)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	return material
