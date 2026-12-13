extends Node
## Headless checks for the quality presets (roadmap step 14: phase V6). Run:
##   godot --headless --fixed-fps 60 --path . res://tests/quality_smoke.tscn
## Exits 0 on success, 1 on failure.
##
## For High, Medium and Low on a real track: the environment's SSAO, glow and
## fog and the sun's shadows; the share of props placed, and that Medium and
## Low keep a subset of High's props in the same places; grass tufts only on
## High; the particle scale; anti-aliasing; ambient life counts and jet
## contrails. Then: a preset change re-tunes a
## track already built; the renderer override file is written for Low and
## removed otherwise; the benchmark's pick for a few frame costs, and a short
## benchmark run that puts vsync and the frame cap back afterwards; and the
## saved "game/quality" value drives the preset, with "" counting as High.
##
## Arena plan (A3): an arena's crowd is waving figures on High and Medium
## (fewer on Medium) and a flat painted crowd on Low, one draw call.
##
## Settings are pointed at a throwaway file and the override file is put back
## as it was, so the real saved choice is never changed.

const TRACK := "greybox_01"
const SETTINGS_PATH := "user://quality_smoke_settings.cfg"
const TIMEOUT_SECONDS := 120.0

var _failures := 0
var _checks := 0
var _done := false
var _override_backup: Variant = null


func _ready() -> void:
	get_tree().create_timer(TIMEOUT_SECONDS).timeout.connect(_on_timeout)
	_backup_override()
	var high := await _check_level("high")
	var medium := await _check_level("medium")
	var low := await _check_level("low")
	_check_prop_shares(high, medium, low)
	await _check_life_shares()
	await _check_arena_crowd()
	await _check_live_change()
	_check_override_file()
	_check_benchmark_pick()
	await _check_benchmark_run()
	_check_saved_setting()
	Quality.forced_level = ""
	_restore_override()
	_expect(_checks >= 30, "reached the end after %d checks" % _checks)
	_done = true
	print("quality_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _check_arena_crowd() -> void:
	var counts := {}
	for level in ["high", "medium", "low"]:
		Quality.forced_level = level
		var track := (load("res://game/tracks/arena_ranch.tscn") as PackedScene).instantiate() as Track
		add_child(track)
		await get_tree().process_frame
		var crowd := track.get_node_or_null("Arena/Crowd") as MultiMeshInstance3D
		var painted := track.get_node_or_null("Arena/PaintedCrowd")
		counts[level] = crowd.multimesh.instance_count if crowd else 0
		if level == "low":
			_expect(crowd == null and painted != null, "arena crowd on Low: painted flat, no figures")
		else:
			_expect(crowd != null and painted == null, "arena crowd on %s: %d waving figures" % [level, counts[level]])
		track.queue_free()
		await get_tree().process_frame
	_expect(counts["medium"] < counts["high"], "Medium builds fewer fans than High (%d of %d)" % [counts["medium"], counts["high"]])
	Quality.forced_level = ""


func _on_timeout() -> void:
	if not _done:
		print("FAIL quality_smoke did not finish within %.0f s" % TIMEOUT_SECONDS)
		_restore_override()
		get_tree().quit(1)


## Builds the track at `level`, checks it, and returns {set id: positions}.
func _check_level(level: String) -> Dictionary:
	print("  [%s]" % level)
	Quality.forced_level = level
	Quality.apply(get_tree())
	var p := Quality.preset()
	var track := (load("res://game/tracks/%s.tscn" % TRACK) as PackedScene).instantiate() as Track
	add_child(track)
	await get_tree().process_frame
	var env := (track.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	var sun := track.find_child("Sun", true, false) as DirectionalLight3D
	_expect(env.ssao_enabled == p["ssao"] and env.glow_enabled == p["glow"] and env.fog_enabled == p["fog"],
		"%s: SSAO %s, glow %s, fog %s" % [level, env.ssao_enabled, env.glow_enabled, env.fog_enabled])
	_expect(sun.shadow_enabled == p["sun_shadows"], "%s: sun shadows %s" % [level, sun.shadow_enabled])
	if sun.shadow_enabled:
		_expect(is_equal_approx(sun.directional_shadow_max_distance, p["shadow_distance"]),
			"%s: shadow distance %.0f m" % [level, sun.directional_shadow_max_distance])
	var tufts := track.find_children("Tufts*", "MultiMeshInstance3D", true, false)
	var flowers := track.find_children("Flowers*", "MultiMeshInstance3D", true, false)
	_expect((tufts.size() > 0) == p["tufts"] and flowers.size() > 0,
		"%s: %d tuft and %d flower chunks" % [level, tufts.size(), flowers.size()])
	_expect(is_equal_approx(Feel.effects_scale, p["effects"]), "%s: particle scale %.2f" % [level, Feel.effects_scale])
	_expect(get_tree().root.msaa_3d == p["msaa"], "%s: MSAA %d" % [level, get_tree().root.msaa_3d])
	var scatter := track.get_node("Scenery/Props") as PropScatter
	var positions := {}
	var drawn := 0
	for set in track.scenery.props:
		positions[set.id] = scatter.positions_for(set)
	for mmi in scatter.find_children("*", "MultiMeshInstance3D", false, false):
		drawn += (mmi as MultiMeshInstance3D).multimesh.instance_count
	var listed := 0
	for list: Array in positions.values():
		listed += list.size()
	_expect(drawn == listed and drawn > 0, "%s: %d props drawn" % [level, drawn])
	track.queue_free()
	await get_tree().process_frame
	return positions


## Medium places about half of High's props and Low a quarter, each set's
## list being the start of High's, so a lower preset never moves a prop.
func _check_prop_shares(high: Dictionary, medium: Dictionary, low: Dictionary) -> void:
	var totals: Array[int] = [0, 0, 0]
	var prefix := true
	for id in high:
		var full: Array = high[id]
		for k in 2:
			var part: Array = [medium, low][k][id]
			totals[k + 1] += part.size()
			for i in part.size():
				if i >= full.size() or not (part[i] as Transform3D).is_equal_approx(full[i]):
					prefix = false
		totals[0] += full.size()
	var half: float = float(totals[1]) / maxf(float(totals[0]), 1.0)
	var quarter: float = float(totals[2]) / maxf(float(totals[0]), 1.0)
	_expect(absf(half - 0.5) < 0.08, "Medium keeps %d of %d props (%.0f%%)" % [totals[1], totals[0], half * 100.0])
	_expect(absf(quarter - 0.25) < 0.08, "Low keeps %d of %d props (%.0f%%)" % [totals[2], totals[0], quarter * 100.0])
	_expect(prefix, "Medium's and Low's props are High's first ones, in the same places")


## Ambient life (life plan, A5): Medium builds three quarters of each
## LifeSpec's count and Low half (never fewer than one), and Low drops the
## jet contrails. Paris has a jet.
func _check_life_shares() -> void:
	var counts := {}
	var trails := {}
	for level: String in ["high", "medium", "low"]:
		Quality.forced_level = level
		var track := (load("res://game/tracks/paris.tscn") as PackedScene).instantiate() as Track
		add_child(track)
		await get_tree().process_frame
		var life := track.get_node("Scenery/Life") as Life
		var by_spec := {}
		for rec in life.records:
			by_spec[rec["spec"]] = rec["count"]
		counts[level] = by_spec
		trails[level] = track.find_children("Contrail", "MeshInstance3D", true, false).size()
		track.queue_free()
		await get_tree().process_frame
	var shares := true
	var detail := PackedStringArray()
	for spec: LifeSpec in counts["high"]:
		var h: int = counts["high"][spec]
		var m: int = counts["medium"].get(spec, 0)
		var l: int = counts["low"].get(spec, 0)
		detail.append("%s %d/%d/%d" % [spec.kind, h, m, l])
		if m != Life.count_for(h, 0.75) or l != Life.count_for(h, 0.5):
			shares = false
	_expect(shares and not counts["high"].is_empty(), "life on High/Medium/Low: %s" % ", ".join(detail))
	_expect(trails["high"] > 0 and trails["medium"] > 0 and trails["low"] == 0,
		"jet contrails on High %d, Medium %d, Low %d" % [trails["high"], trails["medium"], trails["low"]])


## Changing the preset re-tunes a track that is already running.
func _check_live_change() -> void:
	Quality.forced_level = "high"
	Quality.apply(get_tree())
	var track := (load("res://game/tracks/%s.tscn" % TRACK) as PackedScene).instantiate() as Track
	add_child(track)
	await get_tree().process_frame
	Quality.forced_level = "low"
	Quality.apply(get_tree())
	var env := (track.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	var sun := track.find_child("Sun", true, false) as DirectionalLight3D
	_expect(not env.ssao_enabled and not env.glow_enabled and not env.fog_enabled and not sun.shadow_enabled,
		"High to Low on a running track turns off SSAO, glow, fog and sun shadows")
	Quality.forced_level = "medium"
	Quality.apply(get_tree())
	_expect(not env.ssao_enabled and env.glow_enabled and env.fog_enabled and sun.shadow_enabled
		and is_equal_approx(sun.directional_shadow_max_distance, 80.0),
		"then to Medium: glow, fog and shadows (80 m) back, SSAO still off")
	track.queue_free()
	await get_tree().process_frame


func _check_override_file() -> void:
	Quality.forced_level = "low"
	Quality.write_renderer_override()
	var file := ConfigFile.new()
	var loaded := file.load(Quality.RENDER_OVERRIDE) == OK
	_expect(loaded and file.get_value("rendering", "renderer/rendering_method", "") == "gl_compatibility",
		"Low writes the Compatibility renderer to the override file")
	_expect(ProjectSettings.get_setting("application/config/project_settings_override") == Quality.RENDER_OVERRIDE,
		"project.godot reads that file at launch")
	for level in ["medium", "high"]:
		Quality.forced_level = level
		Quality.write_renderer_override()
		_expect(not FileAccess.file_exists(Quality.RENDER_OVERRIDE), "%s removes it (Forward+)" % level)
		Quality.forced_level = "low"
		Quality.write_renderer_override()


func _check_benchmark_pick() -> void:
	_expect(QualityBenchmark.level_for(1.6) == "high", "1.6 ms a frame (this Mac) picks High")
	_expect(QualityBenchmark.level_for(9.0) == "medium", "9 ms picks Medium")
	_expect(QualityBenchmark.level_for(16.0) == "low", "16 ms picks Low")
	var samples: Array[float] = [5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 400.0]
	_expect(is_equal_approx(QualityBenchmark.average_ms(samples), 5.0), "one hitch doesn't change the average")


func _check_benchmark_run() -> void:
	var vsync := DisplayServer.window_get_vsync_mode()
	var cap := Engine.max_fps
	var bench := QualityBenchmark.new()
	bench.save = false
	var result := {"level": ""}
	bench.picked.connect(func(level: String) -> void: result["level"] = level)
	add_child(bench)
	await bench.picked
	_expect(result["level"] in Quality.LEVELS, "a benchmark run picks %s" % result["level"])
	_expect(DisplayServer.window_get_vsync_mode() == vsync and Engine.max_fps == cap,
		"vsync and the frame cap are put back after it")


func _check_saved_setting() -> void:
	Quality.forced_level = ""
	var real_path := Settings.path
	Settings.path = SETTINGS_PATH
	Settings.set_value(&"game/quality", "")
	_expect(Quality.level() == "high", "never benchmarked counts as High")
	Settings.set_value(&"game/quality", "medium")
	_expect(Quality.level() == "medium" and is_equal_approx(Feel.effects_scale, 0.5),
		"choosing Medium in settings applies it")
	Settings.set_value(&"game/quality", "ultra")
	_expect(Settings.get_value(&"game/quality") == "medium", "an unknown preset name is refused")
	Settings.path = real_path
	Settings.load_file()
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


func _backup_override() -> void:
	if FileAccess.file_exists(Quality.RENDER_OVERRIDE):
		_override_backup = FileAccess.get_file_as_string(Quality.RENDER_OVERRIDE)


func _restore_override() -> void:
	if _override_backup is String:
		var f := FileAccess.open(Quality.RENDER_OVERRIDE, FileAccess.WRITE)
		f.store_string(_override_backup)
		f.close()
	elif FileAccess.file_exists(Quality.RENDER_OVERRIDE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Quality.RENDER_OVERRIDE))


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	print("    %s %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		_failures += 1
