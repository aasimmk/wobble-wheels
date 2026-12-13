extends Node
## Headless checks for weather (weather and laps plan, A8). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/weather_smoke.tscn
## Exits 0 on success, 1 on failure.
##
## Themes: only the worlds the plan names have weather, each the kind the
## plan gives it, and the weather's own loop plays only where it should.
## Fog: under rain or snow, every world's fog still begins at least
## WeatherDef.MIN_FOG_BEGIN metres out (or nearer only where its own does).
## Amounts: the particle count follows each quality preset and Calm screen.
## Split-screen, on each of the five worlds: each player camera has exactly
## one weather emitter, on its own render layer, which the other camera's
## cull mask hides; nothing within the near fade of the camera draws, and no
## weather node has collision. Rain wets the road; snow does not.
## Snow: grass verges get a snow dusting under forced snow; snow ground does
## not take one. Bridges: under forced rain, every bridge sample of a track
## that crosses itself sits under a deck collider, none of them physics, and
## the road beneath is marked so the asphalt shader leaves out its ripples.
## Menu backdrop: rain or snow behind the menu at no more than the Low share,
## with its loop playing quietly, and nothing on a clear world or with
## Weather off.
## Car effects: tyre spray in rain, never on Low; white snow puffs in snow.
## The setting off leaves no emitter and a dry road. Handling: a car held at
## full throttle down London's start straight is in the same place frame
## for frame with rain and without.

## The worlds with weather, by theme, and the kind each has: snow on the
## cold worlds, rain on the other outdoor worlds and cities.
const WEATHER_WORLDS: Dictionary[String, WeatherDef.Kind] = {
	"london": WeatherDef.Kind.RAIN, "jungle": WeatherDef.Kind.RAIN, "arena_mud": WeatherDef.Kind.RAIN,
	"paris": WeatherDef.Kind.RAIN, "new_york": WeatherDef.Kind.RAIN, "tokyo": WeatherDef.Kind.RAIN,
	"rome": WeatherDef.Kind.RAIN, "agra": WeatherDef.Kind.RAIN, "mumbai": WeatherDef.Kind.RAIN,
	"san_francisco": WeatherDef.Kind.RAIN, "beach": WeatherDef.Kind.RAIN, "dino_valley": WeatherDef.Kind.RAIN,
	"greybox": WeatherDef.Kind.RAIN, "volcano": WeatherDef.Kind.RAIN, "rio": WeatherDef.Kind.RAIN,
	"sydney": WeatherDef.Kind.RAIN, "arena_ranch": WeatherDef.Kind.RAIN, "arena_night": WeatherDef.Kind.RAIN,
	"arctic": WeatherDef.Kind.SNOW, "arena_snow": WeatherDef.Kind.SNOW,
}
## Worlds that never get weather: indoors, in space, under water, sweets,
## and the deserts.
const CLEAR_WORLDS: Array[String] = [
	"space", "underwater", "toy_room", "candy_land", "desert_canyon", "cairo", "dubai",
]
## One of each kind of weather world for the split-screen checks, which load
## two-player races and are slow.
const SPLIT_WORLDS: Array[String] = ["london", "jungle", "arena_mud", "arctic", "arena_snow", "paris"]
## Whether the weather's own loop plays (London's street, Arctic's wind and
## Frost Dome's roof already cover it); every other weather world plays it.
const PLAYS_LOOP: Dictionary[String, bool] = {
	"london": false, "arctic": false, "arena_snow": false,
}
## Surprise rolls taken to check the chance, and how far from it they may be.
const ROLLS := 400
const ROLL_SLACK := 0.1
## A track with a bridge over its own road, for the deck colliders.
const CROSSING_TRACK := "greybox_04"
const TIMEOUT_SECONDS := 240.0
## Physics frames the handling check drives for.
const DRIVE_FRAMES := 240
## Two runs of the same drive differ by a fraction of a millimetre in the
## physics engine; a real grip or speed change moves the car by metres.
const PATH_TOLERANCE := 0.01

var _failures := 0


func _ready() -> void:
	get_tree().create_timer(TIMEOUT_SECONDS).timeout.connect(_on_timeout)
	var weather_before: int = Settings.get_value(&"game/weather")
	var calm_before: bool = Settings.get_value(&"game/calm_screen")
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)
	_check_themes()
	_check_modes()
	_check_fog()
	_check_amounts()
	for world in SPLIT_WORLDS:
		await _check_split_screen(world)
	await _check_snow_ground()
	await _check_shelter()
	await _check_car_effects()
	await _check_menu_backdrop()
	await _check_setting_off()
	await _check_handling()
	Settings.set_value(&"game/weather", weather_before)
	Settings.set_value(&"game/calm_screen", calm_before)
	Quality.forced_level = ""
	DevTools.args.erase("weather")
	Game.player_count = 1
	Game.mode = Game.Mode.FREE_DRIVE
	print("weather_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _check_themes() -> void:
	print("  [themes]")
	var stray: Array[String] = []
	for track_id in Game.TRACKS:
		var track := (load("res://game/tracks/%s.tscn" % track_id) as PackedScene).instantiate() as Track
		var world := track.theme.resource_path.get_file().get_basename() if track.theme else ""
		if track.theme and track.theme.weather and not world in WEATHER_WORLDS:
			stray.append(track_id)
		track.free()
	_expect(stray.is_empty(), "only the listed worlds have weather (others: %s)" % ", ".join(stray))
	var wet: Array[String] = []
	for world in CLEAR_WORLDS:
		if (load("res://game/tracks/themes/%s.tres" % world) as WorldTheme).weather:
			wet.append(world)
	_expect(wet.is_empty(), "no weather indoors, in space, under water, on sweets or in the deserts (%s)" % ", ".join(wet))
	for world in WEATHER_WORLDS:
		var theme := load("res://game/tracks/themes/%s.tres" % world) as WorldTheme
		var kind := WEATHER_WORLDS[world]
		_expect(theme.weather != null and theme.weather.kind == kind,
			"%s: %s" % [world, "rain" if kind == WeatherDef.Kind.RAIN else "snow"])
		if theme.weather:
			var plays: bool = PLAYS_LOOP.get(world, true)
			_expect(theme.weather.plays_loop(theme) == plays,
				"%s: the weather's loop %s" % [world, "plays" if plays else "stays off"])
	var snow := load(WeatherDef.SNOW_PATH) as WeatherDef
	_expect(snow.road_wetness == 0.0 and snow.verge_snow > 0.0, "snow leaves the road dry and dusts the verges")
	_expect(snow.amount < (load(WeatherDef.RAIN_PATH) as WeatherDef).amount, "fewer flakes than raindrops (plan, F5)")


## The Weather setting: Off clears every world, Always gives each its own
## weather, and Surprise rolls each world once per menu visit, about
## weather_chance of the time.
func _check_modes() -> void:
	print("  [modes]")
	var jungle := load("res://game/tracks/themes/jungle.tres") as WorldTheme
	var space := load("res://game/tracks/themes/space.tres") as WorldTheme
	Settings.set_value(&"game/weather", WeatherDef.Mode.OFF)
	_expect(WeatherDef.for_theme(jungle) == null, "Off: no weather on Jungle")
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)
	_expect(WeatherDef.for_theme(jungle) == jungle.weather, "Always: Jungle's own weather")
	Settings.set_value(&"game/weather", WeatherDef.Mode.SURPRISE)
	_expect(WeatherDef.for_theme(space) == null, "Surprise: never any on Space")
	var hits := 0
	var steady := true
	seed(11)
	for i in ROLLS:
		WeatherDef.reroll()
		var first := WeatherDef.for_theme(jungle)
		steady = steady and WeatherDef.for_theme(jungle) == first and WeatherDef.active(jungle) == first
		if first:
			hits += 1
	var share := float(hits) / ROLLS
	var chance: float = Settings.DEFAULTS.weather_chance
	_expect(absf(share - chance) <= ROLL_SLACK, "Surprise: weather on %.0f%% of visits (about %.0f%%)" % [share * 100.0, chance * 100.0])
	_expect(steady, "Surprise: one roll per visit, the same every time it is asked")
	WeatherDef.reroll()
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)


func _check_fog() -> void:
	print("  [fog]")
	for path in [WeatherDef.RAIN_PATH, WeatherDef.SNOW_PATH]:
		var weather := load(path) as WeatherDef
		var near: Array[String] = []
		for file in DirAccess.get_files_at("res://game/tracks/themes/"):
			if file.get_extension() != "tres":
				continue
			var theme := load("res://game/tracks/themes/" + file) as WorldTheme
			var begin := weather.fog_begin(theme.fog_begin)
			if begin < minf(theme.fog_begin, WeatherDef.MIN_FOG_BEGIN) - 0.001:
				near.append(file)
		_expect(near.is_empty(), "%s never brings fog nearer than %.0f m (too near: %s)"
			% [path.get_file().get_basename(), WeatherDef.MIN_FOG_BEGIN, ", ".join(near)])


func _check_amounts() -> void:
	print("  [amounts]")
	var rain := load(WeatherDef.RAIN_PATH) as WeatherDef
	var snow := load(WeatherDef.SNOW_PATH) as WeatherDef
	Settings.set_value(&"game/calm_screen", false)
	var counts: Array[int] = []
	for level in Quality.LEVELS:
		Quality.forced_level = level
		var expected := roundi(rain.amount * float(Quality.PRESETS[level]["weather"]))
		var got := WeatherFx.amount_for(rain)
		_expect(got == expected, "%s: %d particles per view (%d)" % [level, got, expected])
		counts.append(got)
	_expect(counts[0] < counts[1] and counts[1] < counts[2], "fewer on lower presets")
	Quality.forced_level = "high"
	Settings.set_value(&"game/calm_screen", true)
	_expect(WeatherFx.amount_for(rain) == roundi(rain.amount * 0.5), "Calm screen halves it")
	_expect(WeatherFx.amount_for(snow) == roundi(snow.amount * 0.5), "and the snow")
	Settings.set_value(&"game/calm_screen", false)
	_expect(not Quality.PRESETS["low"]["ripples"] and Quality.PRESETS["high"]["ripples"], "no ripple rings on Low")
	_expect(not Quality.PRESETS["low"]["spray"] and Quality.PRESETS["high"]["spray"], "no tyre spray on Low")
	Quality.forced_level = ""


func _check_split_screen(world: String) -> void:
	print("  [split-screen: %s]" % world)
	var main := await _load(world, Game.Mode.RACE, 2)
	var snowing := WEATHER_WORLDS[world] == WeatherDef.Kind.SNOW
	var cameras: Array = main.cameras
	var fx: Array[WeatherFx] = []
	for node in main.find_children("*", "WeatherFx", true, false):
		fx.append(node as WeatherFx)
	_expect(cameras.size() == 2 and fx.size() == 2, "one emitter per player view (%d cameras, %d emitters)" % [cameras.size(), fx.size()])
	for f in fx:
		var mine := cameras[f.slot] as Camera3D
		var other := cameras[1 - f.slot] as Camera3D
		var layers := f.particles.layers
		_expect(f.camera == mine and layers & mine.cull_mask != 0 and layers & other.cull_mask == 0,
			"player %d's weather shows in their view only" % (f.slot + 1))
		var material := (f.particles.draw_pass_1 as QuadMesh).material
		var near := 0.0
		if material is StandardMaterial3D:
			var mat := material as StandardMaterial3D
			if mat.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
				near = mat.distance_fade_min_distance
		elif material is ShaderMaterial:
			var fade: Variant = (material as ShaderMaterial).get_shader_parameter(&"near_fade")
			near = (fade as Vector2).x if fade is Vector2 else 0.0
		_expect((material is ShaderMaterial) == snowing, "player %d: %s" % [f.slot + 1, "swaying flakes" if snowing else "rain streaks"])
		_expect(near >= WeatherFx.NEAR_FADE.x,
			"player %d: nothing draws within %.1f m of the camera" % [f.slot + 1, WeatherFx.NEAR_FADE.x])
		var to_camera := f.global_position - mine.global_position
		_expect(absf(to_camera.y - WeatherFx.rise_for(f.def)) < 0.5 and Vector2(to_camera.x, to_camera.z).length() <= WeatherFx.MAX_LEAD + 0.5,
			"player %d: the box follows the camera (%.1f m ahead)" % [f.slot + 1, Vector2(to_camera.x, to_camera.z).length()])
		_expect(f.find_children("*", "CollisionObject3D", true, false).is_empty(), "player %d: no collision in the weather" % (f.slot + 1))
	if snowing:
		_expect(_road_wetness(main) < 0.5, "snow leaves the road as it was (%.2f)" % _road_wetness(main))
	else:
		_expect(_road_wetness(main) > 0.5, "the road is wet (%.2f)" % _road_wetness(main))
	_expect(WeatherFx.falling != null and WeatherFx.falling.kind == WEATHER_WORLDS[world], "the cars know the weather")
	await _unload(main)


## Forced snow on a grass world dusts its verges; Arctic's ground, which is
## snow already, has no snow_cover to set.
func _check_snow_ground() -> void:
	print("  [snow ground]")
	DevTools.args["weather"] = "snow"
	var main := await _load("greybox_01", Game.Mode.FREE_DRIVE)
	_expect(_verge_param(main, &"snow_cover") > 0.0, "snow dusts the grass verges (%.2f)" % _verge_param(main, &"snow_cover"))
	await _unload(main)
	DevTools.args.erase("weather")
	main = await _load("arctic", Game.Mode.FREE_DRIVE)
	_expect(_verge_param(main, &"snow_cover") <= 0.0, "snow ground takes no extra dusting")
	await _unload(main)


## Under forced rain, every sample of a bridge over the road below is
## covered by a deck collider, and none of them is a physics body.
func _check_shelter() -> void:
	print("  [bridges]")
	DevTools.args["weather"] = "rain"
	var main := await _load(CROSSING_TRACK, Game.Mode.FREE_DRIVE)
	var track: Track = main.track
	var shelter := track.get_node_or_null("WeatherShelter")
	var boxes: Array[GPUParticlesCollisionBox3D] = []
	if shelter:
		for node in shelter.get_children():
			boxes.append(node as GPUParticlesCollisionBox3D)
	var ground := TrackBarriers.ground_level(track)
	var bridge := 0
	var open := 0
	for i in track.sample_count():
		if not (TrackBarriers.is_bridge(track.wall_bottoms[0][i], ground) or TrackBarriers.is_bridge(track.wall_bottoms[1][i], ground)):
			continue
		bridge += 1
		var covered := false
		for box in boxes:
			var local := box.global_transform.affine_inverse() * track.samples[i]
			var top := box.size.y / 2.0
			if absf(local.x) <= box.size.x / 2.0 and absf(local.z) <= box.size.z / 2.0 and local.y <= top and local.y > top - 0.5:
				covered = true
				break
		if not covered:
			open += 1
	_expect(bridge > 0 and open == 0, "%s: rain stops on the bridge deck (%d bridge samples, %d open, %d boxes)" % [CROSSING_TRACK, bridge, open, boxes.size()])
	_expect(shelter != null and shelter.find_children("*", "CollisionObject3D", true, false).is_empty(), "the deck colliders are not physics")
	# The road under the deck is marked dry of ripples: inside a deck box,
	# never on the deck itself, and the mark reaches the road mesh.
	var marks := track.under_deck()
	var marked := 0
	var outside := 0
	var on_deck := 0
	var first := -1.0
	for i in track.sample_count():
		if marks[i] < 0.5:
			continue
		marked += 1
		if first < 0.0:
			first = track.distances[i]
		if TrackBarriers.is_bridge(track.wall_bottoms[0][i], ground) or TrackBarriers.is_bridge(track.wall_bottoms[1][i], ground):
			on_deck += 1
		var inside := false
		for box in boxes:
			var local := box.global_transform.affine_inverse() * track.samples[i]
			if absf(local.x) <= box.size.x / 2.0 and absf(local.z) <= box.size.z / 2.0 and absf(local.y) <= box.size.y / 2.0:
				inside = true
				break
		if not inside:
			outside += 1
	var road := track.get_node("Road") as MeshInstance3D
	var colours: PackedColorArray = road.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var green := 0
	for c in colours:
		if c.g > 0.5:
			green += 1
	_expect(marked > 0 and outside == 0 and on_deck == 0, "%s: the road under the deck has no ripples (%d samples marked from %.0f m, %d outside a deck box, %d on a deck)" % [CROSSING_TRACK, marked, first, outside, on_deck])
	_expect(green > 0, "the under-deck mark reaches the road mesh (%d vertices)" % green)
	await _unload(main)
	DevTools.args.erase("weather")


## Tyre spray at speed on a wet road (rain on London); white snow puffs on
## Arctic. Read after a straight run at full throttle.
func _check_car_effects() -> void:
	print("  [car effects]")
	Quality.forced_level = "high"
	var main := await _load("london", Game.Mode.FREE_DRIVE)
	var car: Car = main.car
	for i in 150:
		Input.action_press(&"p1_accelerate")
		await get_tree().physics_frame
	Input.action_release(&"p1_accelerate")
	var spray := car.find_child("Spray", true, false) as GPUParticles3D
	var on_road := car.grounded and not car.off_track and absf(car.forward_speed) > CarEffects.SPRAY_SPEED
	_expect(spray != null and (spray.emitting or not on_road),
		"tyre spray behind a car at %.0f m/s on the wet road" % absf(car.forward_speed))
	_expect(on_road, "the run reached spray speed on the road")
	await _unload(main)
	main = await _load("arctic", Game.Mode.FREE_DRIVE)
	var effects := (main.car as Car).find_child("Effects", true, false) as CarEffects
	_expect(effects != null and bool(effects.get("_snowy")), "verge dust turns to snow puffs on Arctic")
	await _unload(main)
	Quality.forced_level = ""


func _check_setting_off() -> void:
	print("  [setting off]")
	Settings.set_value(&"game/weather", WeatherDef.Mode.OFF)
	var main := await _load("london", Game.Mode.FREE_DRIVE)
	_expect(main.find_children("*", "WeatherFx", true, false).is_empty(), "no emitter with Weather off")
	_expect(_road_wetness(main) == 0.0, "a dry road with Weather off (%.2f)" % _road_wetness(main))
	await _unload(main)
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)


## Weather plan, W3: rain or snow falls behind the menu on a weather world,
## never more than the Low share and faded further from the camera than in a
## race; a clear world and the setting off have none, and no car reads it.
func _check_menu_backdrop() -> void:
	print("  [menu backdrop]")
	var backdrop := MenuBackdrop.new()
	backdrop.track_id = "jungle"
	add_child(backdrop)
	await get_tree().process_frame
	var fx := backdrop.weather()
	_expect(fx != null and fx.menu, "rain falls behind the menu on Jungle")
	if fx:
		var low := roundi(fx.def.amount * float(Quality.PRESETS["low"]["weather"]))
		_expect(fx.particles.amount <= low and fx.particles.amount > 0,
			"menu rain at most the Low share (%d of %d)" % [fx.particles.amount, low])
		_expect(WeatherFx.falling == null, "menu weather leaves WeatherFx.falling empty")
		var mat := (fx.particles.draw_pass_1 as QuadMesh).material as StandardMaterial3D
		_expect(mat != null and mat.distance_fade_min_distance >= WeatherFx.MENU_NEAR_FADE.x,
			"menu rain fades out %.0f m from the camera" % WeatherFx.MENU_NEAR_FADE.x)
	var rain_sound := backdrop.sound()
	_expect(rain_sound != null and rain_sound.playing and rain_sound.stream.resource_path == fx.def.loop and rain_sound.bus == &"Effects",
		"the rain loop plays behind the menu on Jungle")
	backdrop.track_id = "arctic"
	await get_tree().process_frame
	fx = backdrop.weather()
	_expect(fx != null and fx.def.kind == WeatherDef.Kind.SNOW, "snow falls behind the menu on Arctic")
	var snow_sound := backdrop.sound()
	_expect(snow_sound != null and snow_sound != rain_sound and snow_sound.playing and snow_sound.stream.resource_path == fx.def.loop,
		"the snow hush plays behind the menu on Arctic, in place of the rain")
	backdrop.track_id = "space"
	await get_tree().process_frame
	_expect(backdrop.weather() == null, "nothing falls behind the menu on a clear world (Space)")
	_expect(backdrop.sound() == null, "no weather sound behind the menu on a clear world")
	backdrop.track_id = "jungle"
	await get_tree().process_frame
	Settings.set_value(&"game/weather", WeatherDef.Mode.OFF)
	await get_tree().process_frame
	_expect(backdrop.weather() == null, "Weather off clears the menu backdrop at once")
	_expect(backdrop.sound() == null, "Weather off fades the menu weather sound out")
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)
	backdrop.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Same throttle, same start, rain and no rain: the car must follow the same
## path. Weather is scenery and never reaches the simulation.
func _check_handling() -> void:
	print("  [handling]")
	var wet := await _drive_path(true)
	var dry := await _drive_path(false)
	var worst := 0.0
	for i in mini(wet.size(), dry.size()):
		worst = maxf(worst, wet[i].distance_to(dry[i]))
	_expect(wet.size() == DRIVE_FRAMES and dry.size() == DRIVE_FRAMES and worst < PATH_TOLERANCE,
		"the car drives the same path with rain and without (%d frames, %.4f m apart at most)" % [mini(wet.size(), dry.size()), worst])
	_expect(wet.size() > 0 and wet[-1].distance_to(wet[0]) > 20.0, "and it moved (%.0f m)" % (wet[-1].distance_to(wet[0]) if wet.size() > 0 else 0.0))


func _drive_path(weather: bool) -> PackedVector3Array:
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS if weather else WeatherDef.Mode.OFF)
	var main := await _load("london", Game.Mode.FREE_DRIVE)
	var car: Car = main.car
	var path := PackedVector3Array()
	for i in DRIVE_FRAMES:
		Input.action_press(&"p1_accelerate")
		await get_tree().physics_frame
		path.append(car.ball.global_position)
	Input.action_release(&"p1_accelerate")
	await _unload(main)
	Settings.set_value(&"game/weather", WeatherDef.Mode.ALWAYS)
	return path


func _verge_param(main: Node, param: StringName) -> float:
	var verge := (main.track as Node).get_node_or_null("VergeLeft") as MeshInstance3D
	if verge == null:
		return -1.0
	var mat := verge.material_override as ShaderMaterial
	if mat == null and verge.mesh:
		mat = verge.mesh.surface_get_material(0) as ShaderMaterial
	var value: Variant = mat.get_shader_parameter(param) if mat else null
	return float(value) if value != null else 0.0


func _road_wetness(main: Node) -> float:
	var road := (main.track as Node).get_node_or_null("Road") as MeshInstance3D
	if road == null:
		return -1.0
	var mat := road.material_override as ShaderMaterial
	if mat == null and road.mesh:
		mat = road.mesh.surface_get_material(0) as ShaderMaterial
	var value: Variant = mat.get_shader_parameter(&"wetness") if mat else null
	return float(value) if value != null else 0.0


func _load(track_id: String, mode: Game.Mode, players := 1) -> Node:
	Game.track_id = track_id
	Game.mode = mode
	Game.player_count = players
	if mode == Game.Mode.RACE:
		Game.ai_count = 0
	var main: Node = load("res://game/race/main.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().physics_frame
	return main


func _unload(main: Node) -> void:
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _expect(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1


func _on_timeout() -> void:
	print("weather_smoke: FAIL (timed out after %.0f s)" % TIMEOUT_SECONDS)
	get_tree().quit(1)
