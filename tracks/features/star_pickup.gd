class_name StarPickup
extends Area3D
## One spinning star. A car that touches it gets a star; the star pops, hides,
## and comes back after `respawn_seconds`.

const GOLD := Color("ffd23f")

static var _mesh: ArrayMesh
static var _material: StandardMaterial3D

var respawn_seconds := 20.0
var _visual: MeshInstance3D
var _tween: Tween


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := SphereShape3D.new()
	shape.radius = 1.2
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	_visual = MeshInstance3D.new()
	_visual.mesh = star_mesh()
	_visual.material_override = star_material()
	add_child(_visual)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_visual.rotate_y(2.5 * delta)


func _on_body_entered(body: Node3D) -> void:
	var car := TrackFeature.car_from(body)
	if car == null or not monitoring:
		return
	car.add_star()
	set_deferred("monitoring", false)
	if _tween:
		_tween.kill()
	var tween := create_tween()
	_tween = tween
	tween.tween_property(_visual, "scale", Vector3.ONE * 1.8, 0.12)
	tween.tween_property(_visual, "scale", Vector3.ZERO, 0.15)
	tween.tween_callback(func(): _visual.visible = false)
	tween.tween_interval(respawn_seconds)
	tween.tween_callback(func():
		_visual.visible = true
		monitoring = true)
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Show the star again straight away, e.g. at the start of a race.
func restore() -> void:
	if _tween:
		_tween.kill()
	_visual.visible = true
	_visual.scale = Vector3.ONE
	set_deferred("monitoring", true)


## A flat five-pointed star, 1.2 m across, standing upright (facing +Z).
static func star_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var outline: Array[Vector3] = []
	for i in 10:
		var angle := PI / 2.0 + i * PI / 5.0
		var r := 0.6 if i % 2 == 0 else 0.26
		outline.append(Vector3(cos(angle) * r, sin(angle) * r, 0.0))
	var half := Vector3(0, 0, 0.09)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a := outline[i]
		var b := outline[(i + 1) % 10]
		for face: Vector3 in [half, -half]:
			st.set_normal(face.normalized())
			st.add_vertex(face * 1.6)
			st.add_vertex(a + face)
			st.add_vertex(b + face)
		var side := (b - a).cross(Vector3.BACK).normalized()
		st.set_normal(side)
		for v in [a + half, b + half, a - half, a - half, b + half, b - half]:
			st.add_vertex(v)
	_mesh = st.commit()
	return _mesh


static func star_material() -> StandardMaterial3D:
	if _material:
		return _material
	_material = StandardMaterial3D.new()
	_material.albedo_color = GOLD
	_material.emission_enabled = true
	_material.emission = GOLD
	_material.emission_energy_multiplier = 0.35
	_material.metallic = 0.3
	_material.roughness = 0.35
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material
