extends SceneTree
## Writes res://game/audio/sound_bank.tres from the sound effects in
## assets/audio/manifest.json, with each sound's bus, voices and rate limit.
## Run: godot --headless --path . --script res://tools/make_sound_bank.gd

# id: [bus, volume_db, pitch_jitter, max_voices, cooldown]
const RULES := {
	&"engine_loop": [&"Engines", -4.0, 0.0, 4, 0.0],
	&"skid_loop": [&"Effects", -6.0, 0.0, 2, 0.0],
	&"countdown_beep": [&"Effects", 0.0, 0.0, 1, 0.0],
	&"go": [&"Effects", 0.0, 0.0, 1, 0.0],
	&"lap": [&"Effects", 0.0, 0.0, 2, 0.5],
	&"final_lap": [&"Effects", 0.0, 0.0, 1, 1.0],
	&"finish_jingle": [&"Effects", 0.0, 0.0, 1, 2.0],
	&"wrong_way": [&"Effects", -2.0, 0.0, 1, 1.5],
	&"wall_bump": [&"Effects", -2.0, 0.08, 3, 0.12],
	&"car_bump": [&"Effects", -2.0, 0.08, 3, 0.12],
	&"reset_poof": [&"Effects", 0.0, 0.05, 2, 0.3],
	&"boost": [&"Effects", 0.0, 0.03, 2, 0.2],
	&"star": [&"Effects", -1.0, 0.06, 3, 0.06],
	&"bonus_star": [&"Effects", 0.0, 0.0, 1, 0.5],
	&"splash": [&"Effects", 0.0, 0.08, 2, 0.3],
	&"boing": [&"Effects", 0.0, 0.08, 2, 0.15],
	&"whoosh": [&"Effects", -2.0, 0.06, 2, 0.3],
	&"land": [&"Effects", -1.0, 0.06, 2, 0.2],
	&"ui_move": [&"UI", -4.0, 0.03, 2, 0.04],
	&"ui_select": [&"UI", -2.0, 0.0, 2, 0.05],
	&"ui_back": [&"UI", -2.0, 0.0, 2, 0.05],
	&"ui_join": [&"UI", 0.0, 0.0, 2, 0.05],
	&"ui_toggle": [&"UI", -2.0, 0.0, 2, 0.05],
	&"slider_tick": [&"UI", -4.0, 0.0, 1, 0.05],
	&"pause": [&"UI", -2.0, 0.0, 1, 0.1],
	&"unpause": [&"UI", -2.0, 0.0, 1, 0.1],
	# Racer kinds (racers plan, A7): engine voices and per-kind boost and landing.
	&"wind_loop": [&"Effects", -6.0, 0.0, 2, 0.0],
	&"big_engine_loop": [&"Engines", -4.0, 0.0, 1, 0.0],
	&"jet_loop": [&"Engines", -6.0, 0.0, 1, 0.0],
	&"boost_truck": [&"Effects", 0.0, 0.03, 2, 0.2],
	&"boost_flyer": [&"Effects", 0.0, 0.03, 2, 0.2],
	&"boost_jet": [&"Effects", 0.0, 0.03, 2, 0.2],
	&"land_truck": [&"Effects", -1.0, 0.06, 2, 0.2],
	&"land_flyer": [&"Effects", -2.0, 0.06, 2, 0.2],
	&"land_jet": [&"Effects", -1.0, 0.06, 2, 0.2],
	# Ambient life (ambient life plan, A6): one voice each, well under the racers.
	&"life_plane": [&"Effects", -10.0, 0.05, 1, 4.0],
	&"life_splash": [&"Effects", -10.0, 0.08, 1, 2.0],
	&"life_gull": [&"Effects", -10.0, 0.08, 1, 6.0],
	# Monster truck arenas (arena plan, A4 and A8).
	&"crush": [&"Effects", -1.0, 0.08, 3, 0.08],
	&"air_horn": [&"Effects", -2.0, 0.0, 1, 1.0],
	&"cheer": [&"Effects", -3.0, 0.0, 1, 1.5],
}


func _initialize() -> void:
	var bank := SoundBank.new()
	for id: StringName in RULES:
		var stream := load("res://assets/audio/sfx/%s.wav" % id) as AudioStream
		if stream == null:
			push_error("missing sound %s" % id)
			quit(1)
			return
		var rule: Array = RULES[id]
		var def := SoundDef.new()
		def.id = id
		def.streams = [stream]
		def.bus = rule[0]
		def.volume_db = rule[1]
		def.pitch_jitter = rule[2]
		def.max_voices = rule[3]
		def.cooldown = rule[4]
		bank.sounds.append(def)
	var err := ResourceSaver.save(bank, "res://game/audio/sound_bank.tres")
	print("sound bank: %d sounds, %s" % [bank.sounds.size(), error_string(err)])
	quit(0 if err == OK else 1)
