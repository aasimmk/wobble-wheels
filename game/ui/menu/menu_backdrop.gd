class_name MenuBackdrop
extends Node3D
## The live 3D view behind the menus: the chosen track, empty of cars, with a
## camera circling slowly high above it (phase V5). Swapping `track_id` loads
## another track, so the background follows the track tile in focus. A world
## where it rains or snows does so here too, lighter than in a race
## (weather and laps plan, W3), with its rain or snow loop quietly under the
## menu music.

## Seconds for one full circle.
const ORBIT_SECONDS := 70.0
## The weather loop plays this much quieter than in a race, so the menu
## music stays on top.
const SOUND_DB := -6.0
## Seconds the weather loop takes to fade in, and to fade out when the world
## in focus changes to one with other weather or none.
const SOUND_FADE := Vector2(1.2, 0.6)
## Fades start and end here, decibels.
const SILENT_DB := -60.0

var track_id := "":
	set(value):
		if value == track_id:
			return
		track_id = value
		if is_inside_tree():
			_load_track()

var _track: Track
var _weather: WeatherFx
var _sound: AudioStreamPlayer
var _camera: Camera3D
var _angle := 0.0
var _centre := Vector3.ZERO
var _radius := 120.0


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.name = "MenuCamera"
	_camera.fov = 55.0
	_camera.far = 1500.0
	# Moved every rendered frame in _process, so physics interpolation has
	# nothing to smooth and only warns; turn it off for this camera.
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	if track_id == "":
		track_id = Game.track_id if Game.track_id != "" else Game.TRACKS[0]
	else:
		_load_track()
	# A new quality preset changes how many props and tufts a track builds.
	Settings.changed.connect(func(key: StringName) -> void:
		# Weather on or off changes the sky and the road as well as the rain.
		if (key == &"game/quality" or key == &"game/weather") and _track:
			_load_track())


func _process(delta: float) -> void:
	_angle = fmod(_angle + TAU * delta / ORBIT_SECONDS, TAU)
	_place_camera()


func _load_track() -> void:
	if _track:
		_track.queue_free()
	if _weather:
		_weather.queue_free()
		_weather = null
	var packed := load("res://game/tracks/%s.tscn" % track_id) as PackedScene
	if packed == null:
		return
	_track = packed.instantiate() as Track
	add_child(_track)
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for p in _track.samples:
		lo = Vector3(minf(lo.x, p.x), 0, minf(lo.z, p.z))
		hi = Vector3(maxf(hi.x, p.x), 0, maxf(hi.z, p.z))
	_centre = (lo + hi) / 2.0
	_radius = maxf(hi.x - lo.x, hi.z - lo.z) * 0.62 + 30.0
	_place_camera()
	var weather := WeatherDef.active(_track.theme)
	if weather:
		_weather = WeatherFx.make(weather, _camera, 0)
		_weather.menu = true
		add_child(_weather)
	_set_sound(weather)


## The rain or snow falling behind the menu now, or null.
func weather() -> WeatherFx:
	return _weather


## The weather loop playing behind the menu now, or null.
func sound() -> AudioStreamPlayer:
	return _sound


## Plays `weather`'s loop on the Effects bus, SOUND_DB under its race level,
## whatever the world's own ambience (the menu plays none). The same loop
## carries on across a change of world; another fades in.
func _set_sound(weather: WeatherDef) -> void:
	var path := weather.loop if weather else ""
	if _sound and _sound.stream and _sound.stream.resource_path == path:
		return
	if _sound:
		var old := _sound
		_sound = null
		var out := old.create_tween()
		out.tween_property(old, "volume_db", SILENT_DB, SOUND_FADE.y)
		out.tween_callback(old.queue_free)
	if path == "":
		return
	_sound = AudioStreamPlayer.new()
	_sound.name = "WeatherLoop"
	_sound.bus = &"Effects"
	_sound.stream = load(path)
	_sound.volume_db = SILENT_DB
	add_child(_sound)
	_sound.play()
	_sound.create_tween().tween_property(_sound, "volume_db", weather.loop_volume_db + SOUND_DB, SOUND_FADE.x)


func _place_camera() -> void:
	if _camera == null:
		return
	var pos := _centre + Vector3(sin(_angle), 0.0, cos(_angle)) * _radius + Vector3.UP * _radius * 0.42
	_camera.look_at_from_position(pos, _centre + Vector3.UP * 2.0)
