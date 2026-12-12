extends Node
## Background music (audio and settings plan, part M). One theme plays at a
## time on the Music bus: menu, race or results, crossfading over FADE
## seconds and surviving scene changes. Each racing theme (race and one per
## world or city) has a second layer, sample-locked to it, that fades in on
## the final lap. The countdown ducks the music by DUCK_DB so the beeps stand
## out; pause lowers it by half instead of stopping it.

const FADE := 1.0
const DUCK_DB := -6.0
## Pause plays the music at half volume.
const PAUSE_DB := -6.0
const THEMES := {
	&"menu": "res://assets/audio/music/music_menu.wav",
	&"race": "res://assets/audio/music/music_race.wav",
	&"results": "res://assets/audio/music/music_results.wav",
	&"beach": "res://assets/audio/music/music_beach.wav",
	&"paris": "res://assets/audio/music/music_paris.wav",
	&"jungle": "res://assets/audio/music/music_jungle.wav",
	&"space": "res://assets/audio/music/music_space.wav",
	&"arctic": "res://assets/audio/music/music_arctic.wav",
	&"london": "res://assets/audio/music/music_london.wav",
	&"new_york": "res://assets/audio/music/music_new_york.wav",
	&"desert_canyon": "res://assets/audio/music/music_desert_canyon.wav",
	&"volcano": "res://assets/audio/music/music_volcano.wav",
	&"candy_land": "res://assets/audio/music/music_candy_land.wav",
	&"toy_room": "res://assets/audio/music/music_toy_room.wav",
	&"tokyo": "res://assets/audio/music/music_tokyo.wav",
	&"sydney": "res://assets/audio/music/music_sydney.wav",
	&"rome": "res://assets/audio/music/music_rome.wav",
	&"cairo": "res://assets/audio/music/music_cairo.wav",
	&"dino_valley": "res://assets/audio/music/music_dino_valley.wav",
	&"underwater": "res://assets/audio/music/music_underwater.wav",
	&"dubai": "res://assets/audio/music/music_dubai.wav",
	&"agra": "res://assets/audio/music/music_agra.wav",
	&"mumbai": "res://assets/audio/music/music_mumbai.wav",
	&"rio": "res://assets/audio/music/music_rio.wav",
	&"san_francisco": "res://assets/audio/music/music_san_francisco.wav",
	&"arena": "res://assets/audio/music/music_arena.wav",
}
## Final-lap layers, one per racing theme, the same length as their theme.
const LAYERS := {
	&"race": "res://assets/audio/music/music_race_layer.wav",
	&"beach": "res://assets/audio/music/music_beach_layer.wav",
	&"paris": "res://assets/audio/music/music_paris_layer.wav",
	&"jungle": "res://assets/audio/music/music_jungle_layer.wav",
	&"space": "res://assets/audio/music/music_space_layer.wav",
	&"arctic": "res://assets/audio/music/music_arctic_layer.wav",
	&"london": "res://assets/audio/music/music_london_layer.wav",
	&"new_york": "res://assets/audio/music/music_new_york_layer.wav",
	&"desert_canyon": "res://assets/audio/music/music_desert_canyon_layer.wav",
	&"volcano": "res://assets/audio/music/music_volcano_layer.wav",
	&"candy_land": "res://assets/audio/music/music_candy_land_layer.wav",
	&"toy_room": "res://assets/audio/music/music_toy_room_layer.wav",
	&"tokyo": "res://assets/audio/music/music_tokyo_layer.wav",
	&"sydney": "res://assets/audio/music/music_sydney_layer.wav",
	&"rome": "res://assets/audio/music/music_rome_layer.wav",
	&"cairo": "res://assets/audio/music/music_cairo_layer.wav",
	&"dino_valley": "res://assets/audio/music/music_dino_valley_layer.wav",
	&"underwater": "res://assets/audio/music/music_underwater_layer.wav",
	&"dubai": "res://assets/audio/music/music_dubai_layer.wav",
	&"agra": "res://assets/audio/music/music_agra_layer.wav",
	&"mumbai": "res://assets/audio/music/music_mumbai_layer.wav",
	&"rio": "res://assets/audio/music/music_rio_layer.wav",
	&"san_francisco": "res://assets/audio/music/music_san_francisco_layer.wav",
	&"arena": "res://assets/audio/music/music_arena_layer.wav",
}

var _players: Array[AudioStreamPlayer] = []
var _gains: Array[float] = [0.0, 0.0]
var _targets: Array[float] = [0.0, 0.0]
var _themes: Array[StringName] = [&"", &""]
var _current := 0
var _layer: AudioStreamPlayer
var _layer_gain := 0.0
var _layer_target := 0.0
var _ducked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		add_child(player)
		_players.append(player)
	_layer = AudioStreamPlayer.new()
	_layer.bus = &"Music"
	add_child(_layer)


## Crossfade to a theme. Asking for the one already playing does nothing.
func play_theme(theme: StringName) -> void:
	if not THEMES.has(theme):
		return
	set_final_lap(false)
	if _themes[_current] == theme and _targets[_current] > 0.0:
		return
	_targets[_current] = 0.0
	_current = 1 - _current
	var player := _players[_current]
	player.stream = load(THEMES[theme])
	_themes[_current] = theme
	_gains[_current] = 0.0
	_targets[_current] = 1.0
	player.play()
	if LAYERS.has(theme):
		_layer.stop()
		_layer_gain = 0.0
		_layer.stream = load(LAYERS[theme])
		_layer.play()
	_apply()


func stop_all() -> void:
	_targets = [0.0, 0.0]
	_layer_target = 0.0


func current_theme() -> StringName:
	return _themes[_current] if _targets[_current] > 0.0 else &""


## Themes audible now (more than one only during a crossfade).
func playing_count() -> int:
	var count := 0
	for i in 2:
		count += 1 if _players[i].playing and _gains[i] > 0.01 else 0
	return count


## The racing theme's extra final-lap layer on or off.
func set_final_lap(on: bool) -> void:
	_layer_target = 1.0 if on and LAYERS.has(_themes[_current]) else 0.0


func layer_level() -> float:
	return _layer_gain


func set_duck(on: bool) -> void:
	_ducked = on


func is_ducked() -> bool:
	return _ducked



## Let go of every stream at exit so none is reported as leaked.
func _exit_tree() -> void:
	silence()


## Stop at once (no fade) and drop the streams; play_theme() reloads them.
func silence() -> void:
	stop_all()
	for player in find_children("*", "AudioStreamPlayer", true, false):
		(player as AudioStreamPlayer).stop()
		(player as AudioStreamPlayer).stream = null


func _process(delta: float) -> void:
	var step := delta / FADE
	for i in 2:
		_gains[i] = move_toward(_gains[i], _targets[i], step)
		if _gains[i] <= 0.0 and _targets[i] <= 0.0 and _players[i].playing:
			_players[i].stop()
	_layer_gain = move_toward(_layer_gain, _layer_target, step)
	if not LAYERS.has(_themes[_current]) and _layer.playing and _layer_gain <= 0.0:
		_layer.stop()
	# Keep the layer locked to the theme it belongs to.
	var race := _themes.find(_layer_theme())
	if race >= 0 and _layer.playing and _players[race].playing:
		var drift := absf(_layer.get_playback_position() - _players[race].get_playback_position())
		if drift > 0.05 and drift < 1.0:
			_layer.seek(_players[race].get_playback_position())
	_apply()


## The racing theme whose layer is loaded, or &"" if none.
func _layer_theme() -> StringName:
	if _layer.stream == null:
		return &""
	for theme: StringName in LAYERS:
		if _layer.stream.resource_path == LAYERS[theme]:
			return theme
	return &""


func _apply() -> void:
	var offset := (DUCK_DB if _ducked else 0.0) + (PAUSE_DB if get_tree().paused else 0.0)
	for i in 2:
		_players[i].volume_db = _db(_gains[i]) + offset
	_layer.volume_db = _db(_layer_gain) + offset


static func _db(gain: float) -> float:
	return linear_to_db(gain) if gain > 0.001 else -80.0
