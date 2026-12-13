class_name WeatherFx
extends Node3D
## Falling rain or snow for one player view (weather and laps plan, A2 and
## A3). main.gd makes one per player camera with make(), and shelter() keeps
## the rain off the road under bridge and raised decks.
##
## The particles live in world space, so a streak keeps falling where it was
## when the car drives on. The emitter box follows its camera, pushed ahead
## along the car's motion so a car at top speed never drives out of it, and
## sits on its player's own render layer: in split-screen each half draws its
## own weather and never the other player's (view_mask()).
##
## Nothing draws within NEAR_FADE metres of the camera, and nothing comes at
## it: no drops on the screen. Purely visual; the simulation never sees it.

## Render layers (1-based): player i's weather on LAYER + i. PlayerMarker
## uses 17 to 20; nothing else uses 15 or 16.
const LAYER := 15
const MAX_PLAYERS := 2
## Emission box half size, metres: wide enough round the camera that the
## edges are past the fog of rain, tall enough to fill the view upward.
const BOX := Vector3(18.0, 9.0, 18.0)
## The box centre sits this far above the camera, so it reaches from just
## below the camera to about 17 m over it.
const RISE := 8.0
## Snow's box: lower and shallower. A flake lives only a couple of seconds
## and falls a few metres in that time, so it has to be born where the camera
## looks (from just above the road to a few metres over the camera), not in
## the sky above, where rain is born and has time to fall into view.
const SNOW_BOX := Vector3(14.0, 5.0, 14.0)
const SNOW_RISE := 2.0
## How far ahead of the camera the box may move, metres, and how many
## seconds of the car's motion that is.
const MAX_LEAD := 20.0
const LEAD_SECONDS := 0.6
## Weather fades out between these distances from the camera, metres.
const NEAR_FADE := Vector2(2.0, 3.5)
## Behind the menu the camera hangs high over the track with nothing near
## it, so weather fades out further away: no big soft flakes over the tiles.
const MENU_NEAR_FADE := Vector2(6.0, 10.0)
## Metres a particle falls in its lifetime beyond the box height, so it
## reaches the road from the top of the box.
const FALL_MARGIN := 4.0
## Deck colliders are cut into pieces about this long, metres, so a curved
## or sloping deck is covered closely.
const SHELTER_PIECE := 12.0
## A deck collider reaches this far below the ground, metres, and this far
## above the road surface.
const SHELTER_MARGIN := Vector2(1.0, 0.1)

## The weather falling in the race now, or null (clear, or the setting off).
## Car effects read it for tyre spray and snow puffs.
static var falling: WeatherDef
## Whether cars throw up spray: rain on a paved road. A dirt road (the mud
## arena) already throws its own mud. Set by main.gd with the weather.
static var sprays := false
var def: WeatherDef
var camera: Camera3D
var slot := 0
## Behind the menu (MenuBackdrop): never more than the Low share, so the
## tiles stay easy to read (plan, F9), and no car reads `falling`.
var menu := false
var particles: GPUParticles3D
var _last := Vector3.ZERO
var _velocity := Vector3.ZERO
var _started := false


## Weather `p_def` for the view of `p_camera`, which belongs to player `p_slot`.
static func make(p_def: WeatherDef, p_camera: Camera3D, p_slot: int) -> WeatherFx:
	var fx := WeatherFx.new()
	fx.name = "Weather%d" % (p_slot + 1)
	fx.def = p_def
	fx.camera = p_camera
	fx.slot = clampi(p_slot, 0, MAX_PLAYERS - 1)
	return fx


## The cull mask for player `p_slot`'s camera: everything in `base` except
## the other players' weather.
static func view_mask(p_slot: int, base: int) -> int:
	var mask := base
	for i in MAX_PLAYERS:
		if i != p_slot:
			mask &= ~(1 << (LAYER - 1 + i))
	return mask


## Particles per view for `p_def` now: the quality preset's weather share,
## halved again with Calm screen on (plan, A6).
static func amount_for(p_def: WeatherDef) -> int:
	var scale := Quality.weather_scale() * (0.5 if Feel.is_calm() else 1.0)
	return maxi(roundi(p_def.amount * scale), 1)


## Particles behind the menu for `p_def`: the race count, capped at the Low
## preset's share (plan, F9).
static func menu_amount_for(p_def: WeatherDef) -> int:
	var low: float = Quality.PRESETS["low"]["weather"]
	return mini(amount_for(p_def), maxi(roundi(p_def.amount * low), 1))


## Seconds a particle lives: the weather's own `life` if set (snow), else
## long enough to fall from the top of the box to below the camera's road.
static func lifetime_for(p_def: WeatherDef) -> float:
	if p_def.life > 0.0:
		return p_def.life
	return (BOX.y * 2.0 + FALL_MARGIN) / maxf(p_def.fall_speed, 0.1)


## Half size of the emission box for `p_def`: shallower for short-lived snow.
static func box_for(p_def: WeatherDef) -> Vector3:
	return SNOW_BOX if p_def.life > 0.0 else BOX


## How far above the camera the box centre sits for `p_def`.
static func rise_for(p_def: WeatherDef) -> float:
	return SNOW_RISE if p_def.life > 0.0 else RISE


## Collision boxes under every bridge and raised deck of `track`, so rain and
## snow stop on the deck instead of falling through it onto the road below
## (plan, A5). Each box fills the whole space from the deck down to the
## ground: weather is born anywhere in its box, so a box that only covered
## the deck would still let rain be born under it. Returns the node holding
## them, already added to the track, or null if the track has no deck.
## Compatibility (Low) may ignore them.
static func shelter(track: Track) -> Node3D:
	var deck := TrackBarriers.elevated_samples(track)
	if deck.count(1) == 0:
		return null
	var root := Node3D.new()
	root.name = "WeatherShelter"
	var n := track.sample_count()
	var step := maxi(roundi(SHELTER_PIECE / track.sample_spacing), 1)
	var width := track.road_width + 2.0 * (track.verge_width + TrackBarriers.BLOCK_WIDTH)
	var ground := TrackBarriers.ground_level(track)
	var i := 0
	while i < n:
		if not deck[i]:
			i += 1
			continue
		var last := i
		while last + 1 < n and deck[last + 1] and last - i < step:
			last += 1
		var a := track.samples[i]
		var b := track.samples[(last + 1) % n]
		var along := b - a
		if along.length() < 0.1:
			along = track.tangents[i] * track.sample_spacing
		var mid := (a + b) / 2.0
		var depth := mid.y - ground + SHELTER_MARGIN.x + SHELTER_MARGIN.y
		var box := GPUParticlesCollisionBox3D.new()
		box.size = Vector3(width, depth, along.length() + 1.0)
		box.basis = Basis.looking_at(along.normalized(), Vector3.UP)
		box.position = mid + box.basis.y * (SHELTER_MARGIN.y - depth / 2.0)
		root.add_child(box)
		i = last + 1
	track.add_child(root)
	return root


## Makes `mat` (a road or ground material) wet when its shader has the
## uniforms: `wetness` at least `amount`, and ripple rings unless the
## preset turns them off. A theme's own wetness (the mud arena) is kept if
## it is higher.
static func wet_road(mat: ShaderMaterial, amount: float) -> void:
	if mat == null or mat.shader == null or amount <= 0.0:
		return
	var names: Array[StringName] = []
	for u in mat.shader.get_shader_uniform_list():
		names.append(StringName(u["name"]))
	if &"wetness" in names:
		var current: Variant = mat.get_shader_parameter(&"wetness")
		var base := float(current) if current != null else 0.0
		mat.set_shader_parameter(&"wetness", maxf(base, amount))
	if &"ripple_strength" in names:
		mat.set_shader_parameter(&"ripple_strength", 1.0 if Quality.ripples_enabled() else 0.0)


func _ready() -> void:
	top_level = true
	particles = GPUParticles3D.new()
	particles.name = "Particles"
	particles.local_coords = false
	particles.lifetime = lifetime_for(def)
	particles.preprocess = particles.lifetime
	particles.amount = _amount()
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.layers = 1 << (LAYER - 1 + slot)
	var box := box_for(def)
	var reach := box + Vector3(MAX_LEAD, box.y + FALL_MARGIN, MAX_LEAD)
	particles.visibility_aabb = AABB(-reach, reach * 2.0)
	if DevTools.args.has("screenshot"):
		# Stills compare run to run (plan, F7).
		particles.use_fixed_seed = true
		particles.seed = 1 + slot
	particles.process_material = _process_material()
	particles.draw_pass_1 = _snow_mesh() if def.kind == WeatherDef.Kind.SNOW else _rain_mesh()
	particles.collision_base_size = 0.05
	add_child(particles)
	add_to_group(Feel.GROUP)
	Settings.changed.connect(_on_setting_changed)
	if slot == 0 and not menu:
		falling = def
	_follow(0.0)


func _exit_tree() -> void:
	if slot == 0 and not menu and falling == def:
		falling = null
		sprays = false


## Re-reads the quality share (Feel calls it when the preset changes).
func apply_effects_scale() -> void:
	if particles:
		particles.amount = _amount()


func _near_fade() -> Vector2:
	return MENU_NEAR_FADE if menu else NEAR_FADE


func _amount() -> int:
	return menu_amount_for(def) if menu else amount_for(def)


func _process(delta: float) -> void:
	_follow(delta)


func _follow(delta: float) -> void:
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		return
	var at := camera.global_position
	if _started and delta > 0.0:
		var step := (at - _last) / delta
		_velocity = _velocity.lerp(step, clampf(delta * 4.0, 0.0, 1.0))
	_started = true
	_last = at
	var lead := Vector3(_velocity.x, 0.0, _velocity.z) * LEAD_SECONDS
	if lead.length() > MAX_LEAD:
		lead = lead.normalized() * MAX_LEAD
	global_position = at + lead + Vector3(0.0, rise_for(def), 0.0)


func _on_setting_changed(key: StringName) -> void:
	if key == &"game/calm_screen":
		apply_effects_scale()
	elif key == &"game/weather":
		visible = WeatherDef.mode() != WeatherDef.Mode.OFF or DevTools.args.has("weather")
		if slot == 0 and not menu:
			falling = def if visible else null


func _process_material() -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box_for(def)
	var fall := Vector3(0.0, -def.fall_speed, 0.0) + def.wind
	m.direction = fall.normalized()
	m.spread = 0.0
	m.initial_velocity_min = fall.length() * 0.92
	m.initial_velocity_max = fall.length() * 1.08
	m.gravity = Vector3.ZERO
	m.scale_min = 0.8
	m.scale_max = 1.2
	# A random start angle per particle: the snow shader's sway phase.
	m.angle_min = 0.0
	m.angle_max = 360.0
	# Stop on bridge decks (shelter()).
	m.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	return m


## Soft round flakes that face the camera and sway (snow.gdshader).
func _snow_mesh() -> QuadMesh:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/weather/snow.gdshader")
	mat.set_shader_parameter(&"color", def.color)
	mat.set_shader_parameter(&"rim_color", def.rim_color)
	mat.set_shader_parameter(&"dot_texture", FxKit.dot_texture())
	mat.set_shader_parameter(&"sway", def.sway)
	mat.set_shader_parameter(&"life", lifetime_for(def))
	mat.set_shader_parameter(&"near_fade", _near_fade())
	var quad := QuadMesh.new()
	quad.size = Vector2(def.size.x, def.size.x)
	quad.material = mat
	return quad


## Upright streaks that turn to face the camera round the vertical.
func _rain_mesh() -> QuadMesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = def.color
	mat.albedo_texture = FxKit.dot_texture()
	# Streaks stand upright and turn to face the camera round the vertical.
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	var fade := _near_fade()
	mat.distance_fade_min_distance = fade.x
	mat.distance_fade_max_distance = fade.y
	var quad := QuadMesh.new()
	quad.size = def.size
	quad.material = mat
	return quad
