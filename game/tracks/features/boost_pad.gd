class_name TrackBoostPad
extends TrackFeature
## A glowing strip on the road. Any car that drives over it gets a burst of
## speed, whether or not the player is pressing accelerate. A toy boost
## bottle (BoostBottle, visual only) floats over the middle of the pad.
##
## The trigger reaches REACH past the painted strip on every side and up past
## the bottle, so a car takes the boost as soon as any of it rolls onto the
## strip (the physics ball sits in the middle of a body about 2 m wide), not
## only when its middle drives through the bottle.

## Metres the trigger reaches past each edge of the strip.
const REACH := 1.0
## Height of the trigger: past the bottle's nose, so a hop over the pad still
## takes it.
const TRIGGER_HEIGHT := 3.0

@export var width := 5.0
@export var length := 6.0
## Top speed while boosted, as a multiple of the car's normal top speed.
@export var multiplier := 1.4
@export var seconds := 1.5


func build(track: Track) -> Node3D:
	var root := Node3D.new()
	root.transform = track.feature_transform(self)
	root.transform.origin += root.transform.basis.y * 0.05 - root.transform.basis.z * length / 2.0

	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/tracks/features/boost_arrows.gdshader")
	if track.theme and track.theme.boost_colors.size() >= 2:
		material.set_shader_parameter("color_a", track.theme.boost_colors[0])
		material.set_shader_parameter("color_b", track.theme.boost_colors[1])
	if track.theme:
		material.set_shader_parameter("sprinkles", 1.0 if track.theme.boost_sprinkles else 0.0)
		material.set_shader_parameter("bubbles", 1.0 if track.theme.boost_bubbles else 0.0)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	if track.theme and track.theme.boost_bubbles:
		root.add_child(_bubbles())
	var bottle := BoostBottle.new()
	bottle.name = "BoostBottle"
	root.add_child(bottle)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := BoxShape3D.new()
	shape.size = Vector3(width + REACH * 2.0, TRIGGER_HEIGHT, length + REACH * 2.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = TRIGGER_HEIGHT / 2.0
	area.add_child(collider)
	area.body_entered.connect(func(body: Node3D):
		var car := TrackFeature.car_from(body)
		if car:
			car.boost(multiplier, seconds)
			bottle.pop())
	root.add_child(area)
	return root


## A few soft bubbles rising from the pad: slow, no flashing, cheap on CPU.
func _bubbles() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Bubbles"
	p.amount = 10
	p.lifetime = 2.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(width / 2.0, 0.1, length / 2.0)
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.4
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	sphere.radial_segments = 8
	sphere.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.97, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = mat
	p.mesh = sphere
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
