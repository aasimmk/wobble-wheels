extends SceneTree
## Writes res://game/audio/bus_layout.tres (audio and settings plan, A1):
## Master (limiter) <- Music, Effects (compressor) <- Engines, Tunnel (reverb);
## UI -> Master. Run: godot --headless --path . --script res://tools/make_bus_layout.gd


func _initialize() -> void:
	while AudioServer.bus_count > 1:
		AudioServer.remove_bus(1)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	_bus(&"Music", &"Master")
	var effects := _bus(&"Effects", &"Master")
	var comp := AudioEffectCompressor.new()
	comp.threshold = -12.0
	comp.ratio = 3.0
	comp.attack_us = 5000.0
	comp.release_ms = 150.0
	AudioServer.add_bus_effect(effects, comp)
	_bus(&"Engines", &"Effects")
	_bus(&"UI", &"Master")
	var tunnel := _bus(&"Tunnel", &"Effects")
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.55
	reverb.damping = 0.6
	reverb.wet = 0.35
	reverb.dry = 0.8
	AudioServer.add_bus_effect(tunnel, reverb)
	var err := ResourceSaver.save(AudioServer.generate_bus_layout(), "res://game/audio/bus_layout.tres")
	print("bus layout: ", error_string(err))
	quit(0 if err == OK else 1)


func _bus(name: StringName, send: StringName) -> int:
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, name)
	AudioServer.set_bus_send(index, send)
	return index
