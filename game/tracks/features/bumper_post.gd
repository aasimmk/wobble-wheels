class_name BumperPost
extends StaticBody3D
## A soft pinball post. A car that touches it bounces off toward the road with
## a boing. It is in the "walls" group, so the car's wall assist also turns it
## to glance round the post rather than stop dead.

signal bumped(car: Car)

const RADIUS := 0.7
const COLORS := [Color("ff4fa3"), Color("8338ec"), Color("3a86ff")]

## World direction pointing from the post back toward the road.
var toward_road := Vector3.ZERO
var push := 9.0
var color := COLORS[0]

var _visual: Node3D


func _ready() -> void:
	add_to_group("walls")
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.0
	physics_material_override.bounce = 0.0
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = 1.3
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.65
	add_child(collider)

	_visual = Node3D.new()
	add_child(_visual)
	var post := CylinderMesh.new()
	post.top_radius = RADIUS
	post.bottom_radius = RADIUS
	post.height = 1.0
	var post_node := MeshInstance3D.new()
	post_node.mesh = post
	post_node.position.y = 0.5
	post_node.material_override = TrackEnvironment.material(color)
	_visual.add_child(post_node)
	var cap := SphereMesh.new()
	cap.radius = RADIUS
	cap.height = RADIUS
	cap.is_hemisphere = true
	var cap_node := MeshInstance3D.new()
	cap_node.mesh = cap
	cap_node.position.y = 1.0
	cap_node.material_override = TrackEnvironment.material(Color.WHITE)
	_visual.add_child(cap_node)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var area_shape := CylinderShape3D.new()
	area_shape.radius = RADIUS + 1.8
	area_shape.height = 2.0
	var area_collider := CollisionShape3D.new()
	area_collider.shape = area_shape
	area_collider.position.y = 1.0
	area.add_child(area_collider)
	area.body_entered.connect(_on_body_entered)
	add_child(area)


func _on_body_entered(body: Node3D) -> void:
	var car := TrackFeature.car_from(body)
	if car == null:
		return
	car.knock(toward_road * push, 0.45)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.35, 0.8, 1.35), 0.06)
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	bumped.emit(car)
	car.fx.emit(&"boing", 1.0)
