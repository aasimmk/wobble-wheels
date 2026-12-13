class_name ScreenWipe
extends CanvasLayer
## A screen transition in the game's colours (visual polish V5): slanted bands
## of red, yellow and blue sweep across and an ink band closes behind them;
## uncovering, they sweep on out the far side. No white, no flash: the
## colours are the menu's own and the whole pass is short.
##
## Two uses:
##   ScreenWipe.change_scene(tree, action)  cover, run `action` (which changes
##       or reloads the scene), uncover in the new scene. The wipe lives on
##       the tree root, so it survives the scene change, and frees itself.
##   wipe.play(midpoint, direction)  a page change inside one scene: cover,
##       call `midpoint` (swap the pages), uncover. Menu uses this.

## Seconds to cover and to uncover a scene change (each at most 0.35 s).
const SCENE_TIME := 0.3
## Seconds for each half of a page change.
const PAGE_TIME := 0.16
const COLORS: Array[Color] = [Color("e63946"), Color("ffd23f"), Color("2f6fde"), Color("1d3557")]
## Each band starts this fraction of the time after the one before it.
const STAGGER := 0.12

## Sweep direction: 1 left to right, -1 right to left.
var direction := 1.0
## True while covering or uncovering.
var busy := false

static var _scene_wipe: ScreenWipe

var _canvas: Control
## 0..1 covering, 1..2 uncovering.
var _phase := 0.0
var _tween: Tween
var _pending: Callable


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.name = "Bands"
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_bands)
	_canvas.visible = false
	add_child(_canvas)


## Cover the screen, run `action` (a scene change), and uncover the new scene.
## A second call while one runs is ignored, so a double press can't change
## the scene twice.
static func change_scene(tree: SceneTree, action: Callable) -> void:
	if is_instance_valid(_scene_wipe):
		return
	var wipe := ScreenWipe.new()
	wipe.name = "ScreenWipe"
	_scene_wipe = wipe
	tree.root.add_child(wipe)
	# While covered, swallow clicks so nothing under it is pressed twice.
	wipe._canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	await wipe.cover(SCENE_TIME)
	action.call()
	# change_scene_to_file swaps the scene at the end of the frame.
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(wipe):
		return
	wipe._canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await wipe.uncover(SCENE_TIME)
	if is_instance_valid(wipe):
		wipe.queue_free()


## True while a scene-change wipe is on screen.
static func is_changing_scene() -> bool:
	return is_instance_valid(_scene_wipe)


## Bands sweep in until the screen is covered.
func cover(time: float = SCENE_TIME) -> void:
	await _run(0.0, 1.0, time)


## Bands sweep on out, revealing what's underneath.
func uncover(time: float = PAGE_TIME) -> void:
	await _run(1.0, 2.0, time)
	_canvas.visible = false


## A page change: cover, call `midpoint`, uncover. Starting a new one while
## one runs calls the old midpoint at once, so no page swap is lost.
func play(midpoint: Callable, p_direction: float = 1.0, time: float = PAGE_TIME) -> void:
	_flush()
	direction = p_direction
	_pending = midpoint
	await cover(time)
	if _pending != midpoint:
		return  # a newer play took over
	_flush()
	await uncover(time)


## Covered fraction for tests: 0 clear, 1 covered, back to 0 when uncovered.
func coverage() -> float:
	return _phase if _phase <= 1.0 else 2.0 - _phase


func _flush() -> void:
	if _pending.is_valid():
		var call := _pending
		_pending = Callable()
		call.call()


func _run(from: float, to: float, time: float) -> void:
	if _tween:
		_tween.kill()
	busy = true
	_phase = from
	_canvas.visible = true
	_canvas.queue_redraw()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.tween_method(_set_phase, from, to, time)
	var mine := _tween
	# Poll rather than await `finished`: a killed tween never emits it.
	while _tween == mine and mine.is_valid() and mine.is_running():
		await get_tree().process_frame
	if _tween == mine:
		busy = false


func _set_phase(value: float) -> void:
	_phase = value
	_canvas.queue_redraw()


func _draw_bands() -> void:
	var size := _canvas.size
	var slant := size.y * 0.35
	var n := COLORS.size()
	var span := 1.0 - STAGGER * (n - 1)
	for i in n:
		var front := 0.0
		var rear := 0.0
		if _phase <= 1.0:
			front = _ease(clampf((_phase - STAGGER * i) / span, 0.0, 1.0))
		else:
			front = 1.0
			# Uncovering: the last band leaves first, the first band last.
			rear = _ease(clampf((_phase - 1.0 - STAGGER * (n - 1 - i)) / span, 0.0, 1.0))
		if front <= rear:
			continue
		# Positions along the sweep, from fully off one side to the other.
		var travel := size.x + slant * 2.0
		var x_front := -slant + travel * front
		var x_rear := -slant + travel * rear - slant
		var pts := PackedVector2Array([
			Vector2(x_rear + slant, 0), Vector2(x_front + slant, 0),
			Vector2(x_front, size.y), Vector2(x_rear, size.y)])
		if direction < 0.0:
			for j in pts.size():
				pts[j].x = size.x - pts[j].x
		_canvas.draw_colored_polygon(pts, COLORS[i])


static func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)
