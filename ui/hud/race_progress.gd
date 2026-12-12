class_name RaceProgress
extends Control
## How far through the race each car is, as a picture: a rounded strip from
## the start (left) to a chequered flag (right), cut into one section per lap
## by small ticks. The player's own car is a car icon in their colour riding
## the strip (wheels on the line), with the line filled behind it; every other
## racer is a dot on the line in its car's colour (the other player's dot is
## bigger, with a white ring). Dots draw in front of the car, so a car right
## beside the player still shows. Finished cars sit on the flag. No words or
## numbers.
##
## RaceHud feeds it fractions of the whole race (0 at the start line, 1 at
## the finish) every frame; markers glide toward them, so a jump in the
## measured distance (a shortcut, an auto-reset) never makes a dot blink.

## How quickly markers follow their racer (per second).
const FOLLOW_RATE := 8.0
## Strip height at full size; split-screen halves scale it by `k`.
const HEIGHT := 56.0
## The line runs this far down the strip.
const LINE_Y := 0.76
const TRACK_COLOR := Color(1, 1, 1, 0.25)
const TICK_COLOR := Color(1, 1, 1, 0.7)

## Size factor (0.72 in split-screen halves).
var k := 1.0:
	set(value):
		k = value
		_resize_children()
## Laps in the race: the strip shows laps - 1 ticks between them.
var laps := 3:
	set(value):
		laps = maxi(value, 1)
		queue_redraw()
## Panel colour behind the strip.
var tint := UiTheme.PANEL:
	set(value):
		tint = value
		_style = null
		queue_redraw()

var _flag: Icon
var _car: Icon
var _dots: Control
## Marker colours and target and shown fractions, one per racer.
var _colors: PackedColorArray = []
var _targets: PackedFloat32Array = []
var _shown: PackedFloat32Array = []
## Which marker is the watching player's own (drawn as the car), and which
## are other humans (bigger dots).
var _own := -1
var _humans: PackedInt32Array = []
var _style: StyleBoxFlat


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "Progress"
	_flag = Icon.make(&"flag", 10.0)
	_flag.name = "Flag"
	add_child(_flag)
	_car = Icon.make(&"car", 10.0)
	_car.name = "OwnCar"
	_car.visible = false
	add_child(_car)
	_dots = Control.new()
	_dots.name = "Dots"
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	_resize_children()
	resized.connect(_place_children)


## Every racer's progress: `fractions` 0..1 of the whole race, in marker
## `colors`; `own` is the index of the watching player's racer (-1 for none),
## `humans` the indices of the other players. A change in the number of
## racers snaps the markers instead of gliding.
func set_racers(fractions: PackedFloat32Array, colors: PackedColorArray, own: int,
		humans: PackedInt32Array = PackedInt32Array()) -> void:
	var snap := fractions.size() != _shown.size()
	_targets = fractions.duplicate()
	for i in _targets.size():
		_targets[i] = clampf(_targets[i], 0.0, 1.0)
	if snap:
		_shown = _targets.duplicate()
	_colors = colors
	_humans = humans
	if own != _own:
		_own = own
		_car.visible = own >= 0
	if own >= 0 and own < _colors.size():
		_car.color = _colors[own]
	_place_children()
	queue_redraw()
	_dots.queue_redraw()


## Shown fraction of marker `index` (tests).
func shown_fraction(index: int) -> float:
	return _shown[index] if index < _shown.size() else 0.0


## Screen x of fraction `f` along the strip, in local pixels.
func x_at(f: float) -> float:
	var left := _pad() + _car_width() / 2.0
	var right := _flag.position.x - 4.0 * k
	return lerpf(left, right, clampf(f, 0.0, 1.0))


func _process(delta: float) -> void:
	var moved := false
	var t := 1.0 - exp(-FOLLOW_RATE * delta)
	for i in _shown.size():
		var before := _shown[i]
		_shown[i] = lerpf(before, _targets[i], t)
		if absf(_shown[i] - _targets[i]) < 0.0005:
			_shown[i] = _targets[i]
		moved = moved or _shown[i] != before
	if moved:
		_place_children()
		queue_redraw()
		_dots.queue_redraw()


func _draw() -> void:
	if _style == null:
		_style = UiTheme.panel_style(tint, roundi(size.y / 2.0), 0)
	draw_style_box(_style, Rect2(Vector2.ZERO, size))
	var mid := size.y * LINE_Y
	var line_w := 8.0 * k
	var x0 := x_at(0.0)
	var x1 := x_at(1.0)
	draw_line(Vector2(x0, mid), Vector2(x1, mid), TRACK_COLOR, line_w)
	draw_circle(Vector2(x0, mid), line_w / 2.0, TRACK_COLOR)
	draw_circle(Vector2(x1, mid), line_w / 2.0, TRACK_COLOR)
	# Filled behind the player's own car, in their colour.
	if _own >= 0 and _own < _shown.size():
		var fill := _colors[_own].lightened(0.25)
		var xo := x_at(_shown[_own])
		draw_line(Vector2(x0, mid), Vector2(xo, mid), fill, line_w)
		draw_circle(Vector2(x0, mid), line_w / 2.0, fill)
		draw_circle(Vector2(xo, mid), line_w / 2.0, fill)
	# One tick between each pair of laps.
	for lap in range(1, laps):
		var x := x_at(float(lap) / float(laps))
		draw_line(Vector2(x, mid - 9.0 * k), Vector2(x, mid + 9.0 * k), TICK_COLOR, 3.0 * k)


## Computer cars first, then other players on top, all over the own car.
func _draw_dots() -> void:
	var mid := size.y * LINE_Y
	for pass_humans: bool in [false, true]:
		for i in _shown.size():
			if i == _own or _humans.has(i) != pass_humans:
				continue
			var p := Vector2(x_at(_shown[i]), mid)
			var r := (10.0 if pass_humans else 7.5) * k
			_dots.draw_circle(p, r + 3.0 * k, Color.WHITE if pass_humans else UiTheme.INK)
			_dots.draw_circle(p, r, _colors[i])


func _pad() -> float:
	return 10.0 * k


func _car_width() -> float:
	return 46.0 * k


func _resize_children() -> void:
	custom_minimum_size = Vector2(240.0, HEIGHT) * k
	# The icons are sized directly, not through their minimum size, so a
	# smaller split-screen strip shrinks them at once.
	_flag.custom_minimum_size = Vector2.ZERO
	_flag.size = Vector2.ONE * 40.0 * k
	_car.custom_minimum_size = Vector2.ZERO
	_car.size = Vector2.ONE * _car_width()
	_style = null
	_place_children()


func _place_children() -> void:
	_flag.position = Vector2(size.x - _pad() - _flag.size.x, (size.y - _flag.size.y) / 2.0)
	if _own >= 0 and _own < _shown.size():
		# The car's wheels (88% down its icon box) rest on the line.
		_car.position = Vector2(x_at(_shown[_own]) - _car.size.x / 2.0, size.y * LINE_Y - _car.size.y * 0.88)
