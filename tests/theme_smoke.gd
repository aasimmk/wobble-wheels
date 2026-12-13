extends Node
## Headless checks for world themes and surface zones (roadmap step 15,
## content plan A1, A2 and A8). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/theme_smoke.tscn
## Exits 0 on success, 1 on failure.
##
## Themes: every track in Game.TRACKS has a theme (or falls back to
## greybox.tres); every theme in game/tracks/themes/ loads with its Scenery and
## PropSets; greybox.tres holds exactly the values that were hard-coded
## before themes existed, and the environment built from it uses them.
##
## Surface zones, on a test track built here (not on the grey-box tracks):
## one zone of each surface. Each leaves a plain lane at least a car wide; a
## full-width zone is narrowed and one in a hairpin is refused; overlapping
## zones resolve to the later one; driving headless, the car's surface_mods
## apply inside and clear outside, top speed and grip change on ice, sand and
## mud by the SurfaceDef's multipliers, each surface's effect fires, and no
## zone holds the car up for more than three seconds. No scattered prop on
## the test track lands in the road, verge or wall.
##
## On every track in Game.TRACKS, built for real: each Landmark stays inside
## its triangle budget (a hero also has a far LOD), its footprints keep off
## the road band, anything spanning the road clears it by MIN_CLEARANCE, and
## each focus straight points at its landmark. Authored surface zones are all
## active and leave a plain lane; ramps never cover the full road;
## the world's gravity stays in GRAVITY_RANGE and its speed scale in
## SPEED_RANGE, and a themed world has an
## ambience loop and a final-lap music layer. Every track races exactly the
## lap setting, arenas included. Arenas (arena plan, A4): a
## crush-car bed covers at most two thirds of the floor and a mud pit at
## most half, each leaving a plain lane.

const TIMEOUT_SECONDS := 240.0
## Fewer checks than this means a part of the run died silently.
const MIN_CHECKS := 200
## The car drives this far left of the centre line, inside every zone.
const LANE := -2.0
## Wider than the toy car (about 1.6 m across the wheels).
const CAR_WIDTH := 1.8
const SURFACES := ["ice", "sand", "mud", "cobbles", "jelly"]
## Lowest a landmark may span the road: a car mid-jump off a ramp fits under.
const MIN_CLEARANCE := 4.5
## A focus straight's direction may miss its landmark by this much (degrees).
const FOCUS_CONE := 35.0
## Gravity a world may set: floatier jumps, never heavier ones.
const GRAVITY_RANGE := Vector2(0.5, 1.0)
## Speed scale a world may set: never slower than the racers' own tuning,
## and never so fast that the race speed setting's Fast leaves the tested range.
const SPEED_RANGE := Vector2(1.0, 1.2)

## The values game/tracks/track_environment.gd and game/tracks/track.gd hard-coded
## before WorldTheme (step 14), which greybox.tres must reproduce.
const OLD := {
	"sun_color": Color("fff1dc"), "ambient_color": Color("fff3e3"), "fog_color": Color("cfe6fb"),
	"ambient_energy": 0.55, "ambient_sky_contribution": 0.3, "exposure": 1.25,
	"saturation": 1.15, "contrast": 1.05, "fog_density": 0.6, "fog_begin": 60.0,
	"fog_end": 420.0, "fog_curve": 1.6, "sun_energy": 1.4, "sun_angle": Vector2(-40, 35),
	"road_color": Color("77736e"), "line_color": Color("f1faee"),
	"sky_top_color": Color(0.24, 0.55, 0.96), "sky_horizon_color": Color(0.78, 0.9, 1.0),
	"sky_ground_color": Color(0.55, 0.68, 0.5), "cloud_cover": 0.45,
	"gravity_scale": 1.0, "music": &"race",
}

var _failures := 0
var _checks := 0
var _done := false
var _track: Track
var _car: Car
var _resets := 0
var _events: Array[StringName] = []
var _zones := {}


func _ready() -> void:
	get_tree().create_timer(TIMEOUT_SECONDS).timeout.connect(_on_timeout)
	await get_tree().process_frame
	print("  [themes]")
	_check_track_themes()
	_check_theme_files()
	_check_greybox_values()
	await _check_environment()
	print("  [tracks: landmarks and hazards]")
	for track_id in Game.TRACKS:
		await _check_built_track(track_id)
	print("  [surface zones]")
	await _build_test_track()
	_check_zone_rules()
	_check_overlap()
	_check_props()
	await _check_driving()
	_expect(_checks >= MIN_CHECKS, "reached the end after %d checks" % _checks)
	_done = true
	print("theme_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _on_timeout() -> void:
	if not _done:
		print("FAIL theme_smoke did not finish within %.0f s" % TIMEOUT_SECONDS)
		get_tree().quit(1)


# --- Themes ----------------------------------------------------------------

func _check_track_themes() -> void:
	for track_id in Game.TRACKS:
		var packed := load("res://game/tracks/%s.tscn" % track_id) as PackedScene
		var track := packed.instantiate() as Track
		var theme := track.theme if track.theme else WorldTheme.default_theme()
		_expect(theme != null, "%s: has a theme (%s)" % [track_id, theme.resource_path if theme else "none"])
		if theme:
			_check_theme(theme, track_id)
			# Every race, arenas included, runs the lap setting (weather and
			# laps plan, Part B): a fresh install races three laps everywhere.
			_expect(Game.race_laps(theme) == Game.laps, "%s: races the lap setting (%d)" % [track_id, Game.race_laps(theme)])
		track.free()


func _check_theme_files() -> void:
	var files := DirAccess.get_files_at("res://game/tracks/themes/")
	var count := 0
	for file in files:
		if file.ends_with(".tres"):
			var theme := load("res://game/tracks/themes/" + file) as WorldTheme
			_expect(theme != null, "game/tracks/themes/%s loads as a WorldTheme" % file)
			if theme:
				_check_theme(theme, file)
				count += 1
	_expect(count >= 1, "%d theme file(s) in game/tracks/themes/" % count)


## The theme's scenery, prop sets, music, icon and look fields all resolve.
func _check_theme(theme: WorldTheme, label: String) -> void:
	var ok := theme.scenery != null
	var why := "no scenery"
	if ok:
		for set in theme.scenery.props:
			if set == null or set.id == "" or (set.mesh == null and set.builder == ""):
				ok = false
				why = "a PropSet with no id or no mesh"
	_expect(ok, "%s: scenery and every PropSet load (%s)" % [label, "%d sets" % theme.scenery.props.size() if ok else why])
	_expect(theme.sky_shader != null and theme.ground_shader != null, "%s: sky and ground shaders load" % label)
	_expect(Music.THEMES.has(theme.music), "%s: music '%s' is a Music theme" % [label, theme.music])
	_expect(Icon.KINDS.has(theme.tile_icon) and theme.display_name != "", "%s: menu tile has a name and a known icon" % label)
	_expect(theme.barrier_style != Track.BarrierStyle.FROM_THEME and theme.barrier_colors.size() >= 2 and theme.kerb_colors.size() >= 2,
		"%s: barrier style, barrier and kerb colours set" % label)
	_expect(theme.ambient_loop == "" or ResourceLoader.exists(theme.ambient_loop), "%s: ambient loop empty or present" % label)


func _check_greybox_values() -> void:
	var grey := load("res://game/tracks/themes/greybox.tres") as WorldTheme
	var wrong: Array[String] = []
	for key: String in OLD:
		var want: Variant = OLD[key]
		var got: Variant = grey.get(key)
		var same := false
		if want is Color:
			same = (got as Color).is_equal_approx(want)
		elif want is float:
			same = is_equal_approx(got, want)
		else:
			same = got == want
		if not same:
			wrong.append("%s=%s (was %s)" % [key, got, want])
	_expect(wrong.is_empty(), "greybox.tres equals the old hard-coded values%s" % ("" if wrong.is_empty() else ": " + ", ".join(wrong)))
	_expect(grey.barrier_style == Track.BarrierStyle.STRIPED_BLOCKS
		and grey.barrier_colors[0].is_equal_approx(Color("f2efe6")) and grey.barrier_colors[1].is_equal_approx(Color("e9874a")),
		"greybox.tres keeps the striped f2efe6/e9874a barriers")
	_expect(grey.scenery == load("res://game/tracks/scenery/countryside.tres"), "greybox.tres uses the countryside scenery")
	_expect(grey.verge_speed < 0.0 and grey.verge_drag < 0.0, "greybox.tres leaves verge handling to each car")
	# greybox_02 keeps its own tyre stacks over the theme's blocks.
	var two := (load("res://game/tracks/greybox_02.tscn") as PackedScene).instantiate() as Track
	_expect(two.barrier_style == Track.BarrierStyle.TYRE_STACKS, "greybox_02 keeps its tyre-stack override")
	two.free()


## The environment built from greybox.tres is the one the constants built,
## with Weather off: grey-box rain changes the sky (weather and laps plan).
func _check_environment() -> void:
	var weather: int = Settings.get_value(&"game/weather")
	Settings.set_value(&"game/weather", WeatherDef.Mode.OFF)
	var holder := Node3D.new()
	add_child(holder)
	TrackEnvironment.add_sky_and_sun(holder)
	Settings.set_value(&"game/weather", weather)
	var env := (holder.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sun := holder.get_node("Sun") as DirectionalLight3D
	_expect(env.ambient_light_color.is_equal_approx(OLD["ambient_color"]) and is_equal_approx(env.ambient_light_energy, 0.55)
		and env.fog_light_color.is_equal_approx(OLD["fog_color"]) and is_equal_approx(env.fog_depth_begin, 60.0)
		and is_equal_approx(env.fog_depth_end, 420.0) and is_equal_approx(env.tonemap_exposure, 1.25),
		"environment: ambient, fog and exposure as before")
	_expect(sun.light_color.is_equal_approx(OLD["sun_color"]) and is_equal_approx(sun.light_energy, 1.4)
		and sun.rotation_degrees.is_equal_approx(Vector3(-40, 35, 0)), "sun: colour, energy and angle as before")
	var sky := env.sky.sky_material as ShaderMaterial
	_expect(sky.shader == preload("res://game/tracks/sky.gdshader")
		and (sky.get_shader_parameter("top_color") as Color).is_equal_approx(Color(0.24, 0.55, 0.96)),
		"sky: the sky shader with the old top colour")
	_expect(holder.get_node("WorldEnvironment").is_in_group(Quality.ENVIRONMENT_GROUP) and sun.is_in_group(Quality.SUN_GROUP),
		"environment and sun still join the Quality groups")
	var p := Quality.preset()
	_expect(env.ssao_enabled == p["ssao"] and env.fog_enabled == p["fog"] and sun.shadow_enabled == p["sun_shadows"],
		"the quality preset is applied after the theme")
	holder.queue_free()
	await get_tree().process_frame


# --- Landmarks and hazards on the real tracks -------------------------------

func _check_built_track(track_id: String) -> void:
	var track := (load("res://game/tracks/%s.tscn" % track_id) as PackedScene).instantiate() as Track
	add_child(track)
	await get_tree().process_frame
	var theme := track.theme
	_expect(theme.gravity_scale >= GRAVITY_RANGE.x and theme.gravity_scale <= GRAVITY_RANGE.y,
		"%s: gravity scale %.2f in range" % [track_id, theme.gravity_scale])
	_expect(theme.speed_scale >= SPEED_RANGE.x and theme.speed_scale <= SPEED_RANGE.y,
		"%s: speed scale %.2f in range" % [track_id, theme.speed_scale])
	if theme != WorldTheme.default_theme():
		_expect(theme.ambient_loop != "" and ResourceLoader.exists(theme.ambient_loop), "%s: has an ambience loop" % track_id)
		_expect(Music.LAYERS.has(theme.music), "%s: music '%s' has a final-lap layer" % [track_id, theme.music])
	for landmark in Landmark.all_on(track):
		_check_landmark(track, landmark, track_id)
	for feature in track.features:
		var label := "%s: %s at %.0f m" % [track_id, feature.get_script().get_global_name(), feature.distance]
		if feature is SurfaceZone:
			var zone := feature as SurfaceZone
			_expect(zone.active, "%s is active (not refused)" % label)
			_expect(zone.plain_lane(track) >= CAR_WIDTH, "%s leaves a %.1f m plain lane" % [label, zone.plain_lane(track)])
			if theme.group == WorldTheme.Group.ARENA:
				_expect(zone.lane_to - zone.lane_from <= track.road_width / 2.0 + 0.01,
					"%s covers %.1f m, at most half the arena floor" % [label, zone.lane_to - zone.lane_from])
		elif feature is TrackCrushCars:
			var row := feature as TrackCrushCars
			_expect(row.bed_width() <= track.road_width * TrackCrushCars.MAX_SHARE + 0.01 and row.plain_lane(track) >= CAR_WIDTH,
				"%s covers %.1f m of %.1f, leaving a %.1f m plain lane" % [label, row.bed_width(), track.road_width, row.plain_lane(track)])
		elif feature is TrackRamp:
			_expect((feature as TrackRamp).width <= track.road_width - CAR_WIDTH, "%s leaves room beside it" % label)
	track.queue_free()
	await get_tree().process_frame


func _check_landmark(track: Track, landmark: Landmark, track_id: String) -> void:
	var label := "%s: %s (%s)" % [track_id, landmark.name, landmark.kind]
	var hero := landmark.rank == Landmark.Rank.HERO
	var budget := Landmark.HERO_TRIANGLES if hero else Landmark.SECONDARY_TRIANGLES
	_expect(landmark.triangles > 0 and landmark.triangles <= budget, "%s: %d triangles within %d" % [label, landmark.triangles, budget])
	if hero:
		_expect(landmark.has_node("Far"), "%s: hero has a far LOD" % label)
	var on_road := 0
	for f in landmark.footprints:
		if Landmark.on_road_band(track, Vector2(f.x, f.y), f.z):
			on_road += 1
	_expect(on_road == 0, "%s: %d footprints, none on the road band" % [label, landmark.footprints.size()])
	if landmark.clearance < INF:
		_expect(landmark.clearance >= MIN_CLEARANCE, "%s: clears the road by %.1f m" % [label, landmark.clearance])
	for d in landmark.focus_distances:
		var i := track.index_at_distance(d)
		var to := landmark.global_position - track.samples[i]
		var flat_to := Vector2(to.x, to.z).normalized()
		var ahead := Vector2(track.tangents[i].x, track.tangents[i].z).normalized()
		var miss := rad_to_deg(absf(ahead.angle_to(flat_to)))
		_expect(miss <= FOCUS_CONE, "%s: the straight at %.0f m points at it (%.0f deg off)" % [label, d, miss])


# --- Surface zones ---------------------------------------------------------

## A long-straight loop with a 20 m hairpin at one end and a gentle sweep at
## the other. Racing starts at (0, 100) heading -Z down the first straight.
func _build_test_track() -> void:
	_track = Track.new()
	_track.name = "ZoneTrack"
	_track.control_points = PackedVector2Array([
		Vector2(0, 100), Vector2(0, 50), Vector2(0, 0), Vector2(0, -50), Vector2(0, -100),
		Vector2(6, -115), Vector2(20, -121), Vector2(34, -115), Vector2(40, -100),
		Vector2(40, -50), Vector2(40, 0), Vector2(40, 50), Vector2(40, 100),
		Vector2(55, 150), Vector2(20, 185), Vector2(-15, 150)])
	var features: Array[TrackFeature] = []
	# The driving zones: three on the first straight, two on the second.
	features.append(_zone("ice", 40.0, 30.0, LANE, 6.0))
	features.append(_zone("sand", 85.0, 30.0, LANE, 6.0))
	features.append(_zone("mud", 130.0, 30.0, LANE, 6.0))
	features.append(_zone("cobbles", 290.0, 25.0, LANE, 6.0))
	features.append(_zone("jelly", 335.0, 10.0, LANE, 6.0))
	# Rule checks: full width (narrowed), in the hairpin (refused).
	features.append(_zone("ice", 375.0, 10.0, 0.0, 30.0, "full_width"))
	features.append(_zone("sand", 232.0, 10.0, 0.0, 4.0, "hairpin"))
	# Overlap: sand then mud on the right lane, sharing 10 m.
	features.append(_zone("sand", 60.0, 20.0, 4.0, 3.0, "overlap_a"))
	features.append(_zone("mud", 70.0, 20.0, 4.0, 3.0, "overlap_b"))
	_track.features = features
	add_child(_track)
	await get_tree().process_frame
	_expect(_track.theme == WorldTheme.default_theme(), "a track with no theme gets greybox.tres")
	_expect(_track.scenery == _track.theme.scenery and _track.barrier_style == Track.BarrierStyle.STRIPED_BLOCKS,
		"a track with no overrides takes scenery and barriers from its theme")

	_car = (load("res://game/cars/car.tscn") as PackedScene).instantiate() as Car
	_car.player_slot = -1
	add_child(_car)
	_car.apply_def(Game.car_def())
	_track.attach_car(_car)
	_track.car_reset.connect(func(_c: Car) -> void: _resets += 1)
	_car.fx.connect(func(id: StringName, _s: float) -> void: _events.append(id))
	CarEffects.attach(_car)
	await _ticks(2)


func _zone(surface: String, at: float, length: float, offset: float, width: float, key := "") -> SurfaceZone:
	var zone := SurfaceZone.new()
	zone.surface = load("res://game/tracks/features/surfaces/%s.tres" % surface)
	zone.distance = at
	zone.length = length
	zone.offset = offset
	zone.width = width
	_zones[key if key != "" else surface] = zone
	return zone


func _check_zone_rules() -> void:
	var median := _track.median_corner_radius()
	print("    median corner radius %.1f m, lap %.0f m" % [median, _track.length])
	_expect(SurfaceZone.PLAIN_LANE >= CAR_WIDTH, "the plain lane (%.1f m) is wider than a car" % SurfaceZone.PLAIN_LANE)
	for surface: String in SURFACES:
		var zone: SurfaceZone = _zones[surface]
		_expect(zone.active and zone.plain_lane(_track) >= SurfaceZone.PLAIN_LANE,
			"%s: placed, leaving a %.1f m plain lane" % [surface, zone.plain_lane(_track)])
		_expect(_track.has_node("SurfaceZone%d" % _track.features.find(zone)), "%s: its patch is built" % surface)
	var full: SurfaceZone = _zones["full_width"]
	_expect(full.active and full.plain_lane(_track) >= SurfaceZone.PLAIN_LANE - 0.01,
		"a 30 m wide zone is narrowed to leave a %.1f m plain lane" % full.plain_lane(_track))
	var hairpin: SurfaceZone = _zones["hairpin"]
	_expect(not hairpin.active and hairpin.tightest_radius(_track) < median,
		"a zone in the %.0f m hairpin is refused" % hairpin.tightest_radius(_track))
	_expect(not _track.has_node("SurfaceZone%d" % _track.features.find(hairpin)), "the refused zone builds nothing")


func _check_overlap() -> void:
	var a: SurfaceZone = _zones["overlap_a"]
	var b: SurfaceZone = _zones["overlap_b"]
	var found: Array[String] = []
	for at: float in [65.0, 75.0, 85.0, 95.0]:
		var index := _track.index_at_distance(at)
		var pos := _track.surface_point(index, 4.0) + Vector3.UP * Car.BALL_RADIUS
		var zone := _track.surface_at(pos, index)
		found.append("a" if zone == a else "b" if zone == b else "-")
	var want: Array[String] = ["a", "b", "b", "-"]
	_expect(found == want, "overlapping zones: the later one wins, none after (%s)" % ",".join(found))


## No scattered prop on the test track lands in its road, verge or wall.
func _check_props() -> void:
	var scatter := _track.get_node_or_null("Scenery/Props") as PropScatter
	_expect(scatter != null, "the test track builds its theme's props")
	if scatter == null:
		return
	var outer := _track.road_width / 2.0 + _track.verge_width + 0.5
	var bad := 0
	var total := 0
	for set in _track.scenery.props:
		for t in scatter.positions_for(set):
			total += 1
			var p := Vector2(t.origin.x, t.origin.z)
			for i in _track.sample_count():
				var a := _track.samples[i]
				var b := _track.samples[(i + 1) % _track.sample_count()]
				if Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(p) < outer:
					bad += 1
					break
	_expect(total > 0 and bad == 0, "%d props, none in the road, verge or wall (%d bad)" % [total, bad])


func _check_driving() -> void:
	var stats := _car.stats
	# Top speed: drive in at full speed, read the speed deep in the zone.
	var plain := await _speed_at(20.0)
	_expect(absf(plain - _car.get_max_speed()) < 0.3, "plain road: full speed %.1f m/s" % plain)
	for surface: String in ["ice", "sand", "mud"]:
		var zone: SurfaceZone = _zones[surface]
		var speed := await _speed_at(zone.distance + zone.length - 5.0)
		var want := _car.get_max_speed() * zone.surface.top_speed
		_expect(absf(speed - want) < 0.4, "%s: top speed %.1f m/s (x%.2f wants %.1f)" % [surface, speed, zone.surface.top_speed, want])

	# Grip: the same sideways push dies away more slowly on lower grip.
	var plain_slide := await _slide_at(20.0, null)
	for surface: String in ["ice", "sand", "mud"]:
		var zone: SurfaceZone = _zones[surface]
		var slide := await _slide_at(zone.distance + 10.0, zone.surface)
		var want := plain_slide * exp(stats.grip * (1.0 - zone.surface.grip) * 10.0 / 60.0)
		_expect(slide > plain_slide * 1.05 and absf(slide - want) < 0.15,
			"%s: grip x%.2f, slide %.2f m/s left after 10 ticks (plain %.2f, wants %.2f)" % [surface, zone.surface.grip, slide, plain_slide, want])

	# Ice: a gentle turn at moderate speed counts as drifting (skid sound).
	_expect(await _drifts_at(_zones["ice"].distance + 5.0) and not await _drifts_at(20.0),
		"ice: a gentle turn skids there and not on plain road")

	# Through every zone: mods on inside, cleared after, the effect fires,
	# never held up for 3 s.
	for surface: String in SURFACES:
		await _drive_through(_zones[surface])

	# A standing start inside each zone gets going: nothing holds the car.
	for surface: String in SURFACES:
		var zone: SurfaceZone = _zones[surface]
		_place(zone.distance + zone.length / 2.0)
		await _ticks(3)
		var moving := false
		for i in 90:
			_car.throttle = 1.0
			await get_tree().physics_frame
			moving = moving or _car.forward_speed > 5.0
		_car.throttle = 0.0
		_expect(moving, "%s: a standing start inside gets going within 1.5 s" % surface)
	_expect(_resets == 0, "no car reset during the zone drives (%d)" % _resets)


func _place(at: float) -> void:
	_car.throttle = 0.0
	_car.steer_input = 0.0
	_car.respawn(_track.transform_at(_track.index_at_distance(at), LANE))


## Speed on reaching `at`, driving at full throttle from 70 m before it
## (from 15 m into the lap for the plain-road reading).
func _speed_at(at: float) -> float:
	_place(maxf(at - 70.0, 15.0) if at > 20.0 else 2.0)
	await _ticks(3)
	await _drive_to(at, 8.0)
	return _car.forward_speed


## Sideways speed left 10 ticks after a 4 m/s sideways push at `at`.
func _slide_at(at: float, surface: SurfaceDef) -> float:
	_place(at)
	await _ticks(3)
	if _car.surface_mods != surface:
		_expect(false, "slide test: surface at %.0f m is %s" % [at, _car.surface_mods.id if _car.surface_mods else &"road"])
	var forward := _car.get_forward()
	var right := forward.cross(Vector3.UP)
	_car.ball.linear_velocity = forward * 8.0 + right * 4.0
	await _ticks(10)
	return _car.ball.linear_velocity.dot(right)


## True if a light steer at 60% of top speed counts as drifting at `at`.
func _drifts_at(at: float) -> bool:
	_place(at)
	await _ticks(3)
	var forward := _car.get_forward()
	_car.ball.linear_velocity = forward * _car.stats.max_speed * 0.6
	_car.forward_speed = _car.stats.max_speed * 0.6
	_car.throttle = 0.6
	_car.steer_input = 0.4
	var drifted := false
	for i in 20:
		await get_tree().physics_frame
		drifted = drifted or _car.is_drifting()
	_car.steer_input = 0.0
	_car.throttle = 0.0
	return drifted


func _drive_through(zone: SurfaceZone) -> void:
	var surface := zone.surface
	_place(zone.distance - 40.0)
	await _ticks(3)
	_events.clear()
	var inside_time := 0.0
	var saw_mods := false
	var airborne := false
	var dust := false
	var effects := _car.body.get_node_or_null("Effects/Dust") as GPUParticles3D
	var end := zone.distance + zone.length + 8.0
	for i in 60 * 8:
		_steer_lane()
		await get_tree().physics_frame
		if _car.surface_mods == surface:
			saw_mods = true
			inside_time += 1.0 / 60.0
			dust = dust or (effects != null and effects.emitting)
		if saw_mods:
			airborne = airborne or not _car.grounded
		if fposmod(_progress() - end, _track.length) < 50.0:
			break
	_car.throttle = 0.0
	_car.steer_input = 0.0
	var label := String(surface.id)
	_expect(saw_mods, "%s: surface_mods set while on the zone" % label)
	_expect(_car.surface_mods == null, "%s: surface_mods cleared after leaving" % label)
	_expect(inside_time > 0.2 and inside_time < 3.0, "%s: crossed in %.1f s (under 3 s)" % [label, inside_time])
	match surface.id:
		&"mud":
			_expect(_events.has(&"splash"), "mud: splashes on entry")
		&"jelly":
			_expect(_events.has(&"boing"), "jelly: boings on entry")
			_expect(airborne, "jelly: a small bounce lifts the car off the surface")
		&"cobbles":
			var pulses := _events.count(&"cobbles")
			_expect(pulses >= 2, "cobbles: %d rumble pulses while crossing" % pulses)
		&"sand":
			_expect(dust, "sand: the dust trail runs")
		&"ice":
			_expect(not _events.has(&"splash") and not _events.has(&"boing"), "ice: no splash or boing")


func _drive_to(at: float, max_seconds: float) -> void:
	var goal := fposmod(at, _track.length)
	for i in roundi(max_seconds * 60):
		_steer_lane()
		await get_tree().physics_frame
		if fposmod(_progress() - goal, _track.length) < 50.0:
			break
	_car.throttle = 0.0
	_car.steer_input = 0.0


## Full throttle, steering to hold the LANE offset.
func _steer_lane() -> void:
	var index := _track.tracked_index(_car)
	var ahead := (index + 3) % _track.sample_count()
	var target := _track.surface_point(ahead, LANE)
	var to_target := target - _car.ball.global_position
	var diff := angle_difference(_car.heading, atan2(-to_target.x, -to_target.z))
	_car.steer_input = clampf(-diff * 2.5, -1.0, 1.0)
	_car.throttle = 1.0


func _progress() -> float:
	return _track.progress_at(_car.ball.global_position, _track.tracked_index(_car))


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1
