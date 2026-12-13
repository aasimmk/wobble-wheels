class_name TrackRamp
extends TrackFeature
## A jump ramp. With a ramp narrower than the road, children who don't want to
## jump can drive past it on the flat.

## Fraction of the footprint taken by the up-slope; the rest is a short
## down-slope, so a car meeting the ramp from behind climbs it rather than
## hitting a vertical face.
const PEAK := 0.82

@export var width := 6.0
@export var height := 1.3
## Length of the up-slope. Longer is gentler: about 7 x height feels right.
@export var length := 9.0
## Dino Valley's geyser jump: the ramp is warm stone with a steam plume
## puffing gently from its lip. Looks only; the jump is the same ramp.
@export var geyser := false


## True when driving it at speed should leave the ground for a while
## (track_smoke checks the air time). Arena rollers say no.
func expects_air() -> bool:
	return true


func build(track: Track) -> Node3D:
	var foot := track.feature_transform(self)
	var footprint := length / PEAK
	var prism := PrismMesh.new()
	prism.size = Vector3(footprint, height, width)
	prism.left_to_right = PEAK
	var body := StaticBody3D.new()
	# PrismMesh slopes up along +X; turn +X to face the racing direction.
	body.transform = Transform3D(
		foot.basis.rotated(foot.basis.y, PI / 2.0),
		foot.origin - foot.basis.z * footprint / 2.0 + foot.basis.y * height / 2.0)
	var mesh := MeshInstance3D.new()
	mesh.mesh = prism
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/tracks/features/ramp_chevrons.gdshader")
	if geyser:
		material.set_shader_parameter("color_a", Color("8a7a6a"))
		material.set_shader_parameter("color_b", Color("d8cbb4"))
	mesh.material_override = material
	body.add_child(mesh)
	if geyser:
		body.add_child(_steam(footprint))
	var collider := CollisionShape3D.new()
	collider.shape = prism.create_convex_shape()
	body.add_child(collider)
	return body


## A soft steam plume rising from the ramp's lip (local +X is forward here).
## Slow puffs that fade out; no flashing.
func _steam(footprint: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Steam"
	p.position = Vector3(footprint * (PEAK - 0.5), height / 2.0, 0.0)
	p.amount = 14
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.6, 0.1, width / 2.5)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.2
	p.damping_min = 0.6
	p.damping_max = 1.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(1.0, 1.6))
	p.scale_amount_curve = curve
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.55))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(1.4, 1.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.97, 1.0)
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff.material = mat
	p.mesh = puff
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
