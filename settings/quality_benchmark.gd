class_name QualityBenchmark
extends Node
## First-launch quality pick (visual polish plan, phase V6). While the title
## screen shows its live track, measures how long the viewport takes to draw
## for three seconds and saves the preset that should hold 60 fps in
## two-player split-screen. The menu adds it when "game/quality" is still ""
## (never chosen); afterwards the settings screen's quality row decides.
##
## The cost of a frame is measured by drawing as fast as possible: vsync and
## the frame cap are off for those few seconds and put back after, so the
## time between frames is the real CPU and GPU work. (Per-viewport GPU timers
## read 0 on Metal, so they can't be used.) Two views at half the pixels each
## cost about SPLIT_FACTOR times one.

signal picked(level: String)

## Seconds measured, after WARMUP seconds of shader compiles are skipped.
const SECONDS := 3.0
const WARMUP := 0.75
const SPLIT_FACTOR := 1.6
## Split-screen frame cost (ms) each preset may need: High up to 11 ms,
## Medium up to 18 ms (it drops SSAO and half the props), Low otherwise.
const HIGH_MS := 11.0
const MEDIUM_MS := 18.0

## False for a dry run (the --benchmark dev switch): measure and print only.
var save := true

var _elapsed := 0.0
var _samples: Array[float] = []
var _done := false
var _vsync := DisplayServer.VSYNC_ENABLED
var _max_fps := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vsync = DisplayServer.window_get_vsync_mode()
	_max_fps = Engine.max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	if _elapsed < WARMUP:
		return
	_samples.append(delta * 1000.0)
	if _elapsed >= WARMUP + SECONDS:
		finish()


## Stop measuring, save the pick and report it.
func finish() -> String:
	_done = true
	DisplayServer.window_set_vsync_mode(_vsync)
	Engine.max_fps = _max_fps
	var level := level_for(average_ms(_samples))
	print("quality benchmark: %.2f ms per frame over %d frames -> %s" % [average_ms(_samples), _samples.size(), level])
	if save:
		Settings.set_value(&"game/quality", level)
		Settings.save()
	picked.emit(level)
	queue_free()
	return level


## The preset for a measured single-view frame cost in ms.
static func level_for(single_view_ms: float) -> String:
	var split := single_view_ms * SPLIT_FACTOR
	if split <= HIGH_MS:
		return "high"
	if split <= MEDIUM_MS:
		return "medium"
	return "low"


## Mean of the middle 80% of the samples, so a hitch or two doesn't decide.
static func average_ms(samples: Array[float]) -> float:
	if samples.is_empty():
		return 0.0
	var sorted := samples.duplicate()
	sorted.sort()
	var cut := int(sorted.size() * 0.1)
	var total := 0.0
	var count := 0
	for i in range(cut, sorted.size() - cut):
		total += sorted[i]
		count += 1
	return total / maxf(float(count), 1.0)
