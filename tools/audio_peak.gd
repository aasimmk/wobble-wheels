extends Node
## Windowed loudness check (audio plan part A, done-when): runs a 6-car race
## on autopilot and prints the loudest Master peak. Needs a real audio
## driver, so run it with a window:
##   godot --path . res://tools/audio_peak.tscn -- --seconds=40 [--track=jungle]

var _peak := -200.0
var _frames := 0
var _seconds := 40.0


func _ready() -> void:
	_seconds = float(DevTools.args.get("seconds", "40"))
	Game.mode = Game.Mode.RACE
	Game.player_count = 1
	Game.ai_count = 5
	Game.laps = 2
	Game.track_id = DevTools.args.get("track", "greybox_04")
	DevTools.args["autopilot"] = "1"
	await get_tree().process_frame
	add_child(load(Game.RACE_SCENE).instantiate())
	print("audio driver: ", AudioServer.get_driver_name() if AudioServer.has_method("get_driver_name") else ProjectSettings.get_setting("audio/driver/driver"))


func _process(delta: float) -> void:
	_frames += 1
	var peak := maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0))
	_peak = maxf(_peak, peak)
	_seconds -= delta
	if _seconds <= 0.0:
		print("master peak: %.1f dBFS over %d frames" % [_peak, _frames])
		get_tree().quit(0 if _peak < 0.0 else 1)
		set_process(false)
