class_name TrackEnvironment
## Shared sky, sun and grass ground for track and test scenes.
## The look follows phase V0 of docs/VISUAL_POLISH_PLAN.md; the colours and
## angles come from a WorldTheme (game/tracks/themes/greybox.tres by default).

static func add_sky_and_sun(parent: Node, theme: WorldTheme = null) -> void:
	if theme == null:
		theme = WorldTheme.default_theme()
	# Weather greys the sky a little, dims the sun and brings the fog in, but
	# never nearer than WeatherDef.MIN_FOG_BEGIN (weather and laps plan, A1).
	var weather := WeatherDef.active(theme) if WeatherDef.changes_sky(theme) else null
	var cloud_cover := theme.cloud_cover
	var sun_energy := theme.sun_energy
	var fog_begin := theme.fog_begin
	var fog_color := theme.fog_color
	if weather:
		cloud_cover = minf(cloud_cover + weather.cloud_add, 1.0)
		sun_energy *= weather.sun_scale
		fog_begin = weather.fog_begin(fog_begin)
		fog_color = fog_color.lerp(Color.WHITE, weather.fog_whiten)
	var sky_material := ShaderMaterial.new()
	sky_material.shader = theme.sky_shader
	_set_if_uniform(sky_material, &"top_color", theme.sky_top_color)
	_set_if_uniform(sky_material, &"horizon_color", theme.sky_horizon_color)
	_set_if_uniform(sky_material, &"ground_color", theme.sky_ground_color)
	_set_if_uniform(sky_material, &"cloud_cover", cloud_cover)
	for key: StringName in theme.sky_params:
		_set_if_uniform(sky_material, key, theme.sky_params[key])
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_REALTIME

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# Mostly a fixed warm ambient with a little sky, so the blue sky no
	# longer tints every colour (the grey-box look was lit almost only by it).
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme.ambient_color
	env.ambient_light_energy = theme.ambient_energy
	env.ambient_light_sky_contribution = theme.ambient_sky_contribution
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = theme.exposure
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	# Glow only for emissive things (stars, boost pads, lights).
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.1
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = theme.saturation
	env.adjustment_contrast = theme.contrast
	# Depth fog in the horizon colour, so distance reads and far things fade
	# into the sky instead of popping.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = fog_color
	env.fog_light_energy = 1.0
	env.fog_density = theme.fog_density
	env.fog_depth_begin = fog_begin
	env.fog_depth_end = theme.fog_end
	env.fog_depth_curve = theme.fog_curve
	env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	world_env.add_to_group(Quality.ENVIRONMENT_GROUP)
	parent.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(theme.sun_angle.x, theme.sun_angle.y, 0)
	sun.light_color = theme.sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 120.0
	sun.add_to_group(Quality.SUN_GROUP)
	Quality.apply_environment(env, sun)  # the quality preset trims the above
	parent.add_child(sun)


## A flat collidable floor (physics layer 1) centred on `center`.
static func add_ground(parent: Node, center: Vector3, size: Vector2, theme: WorldTheme = null) -> StaticBody3D:
	if theme == null:
		theme = WorldTheme.default_theme()
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.position = Vector3(center.x, 0, center.z)
	parent.add_child(ground)
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 2.0, size.y)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = -1.0
	ground.add_child(collider)

	var plane := PlaneMesh.new()
	plane.size = size
	var material := ShaderMaterial.new()
	material.shader = theme.ground_shader
	apply_ground_params(material, theme)
	plane.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	ground.add_child(mesh)
	return ground


## The theme's extra ground uniforms on a ground or verge material.
## Snow dusts it when the weather says so and the shader has `snow_cover`
## (grass; ground that is snow already has no such uniform).
static func apply_ground_params(mat: ShaderMaterial, theme: WorldTheme) -> void:
	for key: StringName in theme.ground_params:
		_set_if_uniform(mat, key, theme.ground_params[key])
	var weather := WeatherDef.active(theme)
	if weather and weather.verge_snow > 0.0:
		_set_if_uniform(mat, &"snow_cover", weather.verge_snow)


## Sets a shader parameter only if the shader declares it, so a theme's
## custom sky shader need not have every colour.
static func _set_if_uniform(mat: ShaderMaterial, uniform: StringName, value: Variant) -> void:
	for u in mat.shader.get_shader_uniform_list():
		if StringName(u["name"]) == uniform:
			mat.set_shader_parameter(uniform, value)
			return


static func material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	return mat
