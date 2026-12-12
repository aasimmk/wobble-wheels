class_name FxKit
extends RefCounted
## Builds the small particle emitters the V4 effects use. Every emitter is a
## GPUParticles3D drawing soft camera-facing dots from one shared texture,
## unshaded, with no shadows. Meshes and draw materials are cached and shared
## by every car, so effects add few material or state changes.
##
## Each emitter remembers its base particle count in metadata "base_amount";
## apply_scale() sets the real count from Feel.effects_scale.

## Soft round dot, white, used by every particle.
static var _dot: Texture2D
## Draw-pass quad meshes by size, each with the same kind of material.
static var _quads := {}


## A soft round dot texture: white in the middle, fading to clear.
static func dot_texture() -> Texture2D:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.85))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		texture.width = 32
		texture.height = 32
		_dot = texture
	return _dot


## A camera-facing quad of `size` metres with the shared particle material.
static func quad(size: float) -> QuadMesh:
	var key := "%.3f" % size
	if _quads.has(key):
		return _quads[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = dot_texture()
	material.disable_receive_shadows = true
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	mesh.material = material
	_quads[key] = mesh
	return mesh


## A gradient that fades `color` out over the particle's life.
static func fade(color: Color, hold := 0.3) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color, 0.0))
	gradient.add_point(hold, color)
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = 32
	return texture


## A gradient of several colours, for a random colour per particle.
static func palette(colors: Array[Color]) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gradient.offsets = PackedFloat32Array()
	gradient.colors = PackedColorArray()
	for i in colors.size():
		gradient.add_point(float(i) / colors.size(), colors[i])
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = 64
	return texture


## Size over life: grows from `from` to 1 (puffs) or shrinks to 0 (sparks).
static func size_curve(from: float, to: float) -> CurveTexture:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, from))
	curve.add_point(Vector2(1.0, to))
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture


## A new emitter. `base_amount` is the count at effects_scale 1.
static func emitter(name: String, base_amount: int, lifetime: float, process: ParticleProcessMaterial,
		mesh: Mesh, one_shot: bool) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = name
	particles.set_meta(&"base_amount", base_amount)
	particles.lifetime = lifetime
	particles.one_shot = one_shot
	particles.explosiveness = 1.0 if one_shot else 0.0
	particles.process_material = process
	particles.draw_pass_1 = mesh
	particles.emitting = false
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-12, -3, -12), Vector3(24, 14, 24))
	apply_scale(particles)
	return particles


## Set an emitter's count from Feel.effects_scale; hides it at 0.
static func apply_scale(particles: GPUParticles3D) -> void:
	var count := Feel.particle_count(int(particles.get_meta(&"base_amount", 8)))
	particles.visible = count > 0
	if count == 0:
		particles.emitting = false
	elif particles.amount != count:
		particles.amount = count


## Fire a one-shot burst (no-op when effects are off).
static func burst(particles: GPUParticles3D) -> void:
	if particles.visible:
		particles.restart()
