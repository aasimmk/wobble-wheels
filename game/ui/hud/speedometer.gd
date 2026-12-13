class_name Speedometer
extends Control
## A round speed dial for the race HUD, readable without words: an arc that
## fills from green through yellow to red, a needle, and the speed in km/h
## underneath. Boosting pushes the needle past normal top speed into the red
## end of the dial, and the arc turns orange while the boost lasts.

## Dial end, as a share of the car's top speed (room for boosts).
const DIAL_MAX := 1.4
## The arc spans 240°, open at the bottom.
const START_ANGLE := deg_to_rad(150.0)
const SWEEP := deg_to_rad(240.0)
const SLOW := Color("2a9d8f")
const MID := Color("ffd23f")
const FAST := Color("e63946")
const BOOST := Color("ff9f1c")
const TRACK := Color(1, 1, 1, 0.18)
## How quickly the needle follows the speed (per second).
const NEEDLE_RATE := 10.0

var car: Car
## Size factor (0.72 in split-screen halves).
var scale_k := 1.0
## 0..DIAL_MAX: the speed the needle shows, as a share of top speed.
var shown := 0.0
var _kmh := 0
var _boosting := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(170, 150) * scale_k


func _process(delta: float) -> void:
	if car == null:
		return
	var speed := absf(car.forward_speed)
	var target := clampf(speed / maxf(car.get_max_speed(), 0.1), 0.0, DIAL_MAX)
	shown = lerpf(shown, target, 1.0 - exp(-NEEDLE_RATE * delta))
	var kmh := roundi(speed * 3.6)
	var boosting := car.is_boosting()
	if kmh != _kmh or boosting != _boosting or not is_equal_approx(shown, target):
		_kmh = kmh
		_boosting = boosting
		queue_redraw()


## Show a fixed reading without a car (layout tests and screenshots).
func preview(ratio: float, kmh: int) -> void:
	shown = clampf(ratio, 0.0, DIAL_MAX)
	_kmh = kmh
	queue_redraw()


func _draw() -> void:
	var k := scale_k
	var centre := Vector2(size.x * 0.5, 78.0 * k)
	var radius := 62.0 * k
	var width := 16.0 * k
	var fill := shown / DIAL_MAX
	draw_arc(centre, radius, START_ANGLE, START_ANGLE + SWEEP, 48, TRACK, width, true)
	if fill > 0.005:
		var steps := maxi(ceili(fill * 24.0), 1)
		for i in steps:
			var a0 := float(i) / steps * fill
			var a1 := float(i + 1) / steps * fill
			var colour := BOOST if _boosting else _colour_at((a0 + a1) * 0.5)
			draw_arc(centre, radius, START_ANGLE + SWEEP * a0, START_ANGLE + SWEEP * a1 + 0.01,
				4, colour, width, true)
	var needle_angle := START_ANGLE + SWEEP * fill
	var tip := centre + Vector2.from_angle(needle_angle) * (radius - width * 0.2)
	draw_line(centre, tip, UiTheme.INK, 9.0 * k, true)
	draw_line(centre, tip, Color.WHITE, 5.0 * k, true)
	draw_circle(centre, 10.0 * k, Color.WHITE)
	draw_circle(centre, 6.0 * k, UiTheme.INK)
	var font := UiTheme.display_font()
	var font_size := roundi(40 * k)
	var text := str(_kmh)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2(centre.x - text_size.x * 0.5, centre.y + radius * 0.55 + font_size * 0.6)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
		roundi(10 * k), UiTheme.INK)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


## Green at the slow end, yellow at normal top speed, red into boost range.
func _colour_at(f: float) -> Color:
	var top := 1.0 / DIAL_MAX
	if f < top:
		return SLOW.lerp(MID, f / top)
	return MID.lerp(FAST, clampf((f - top) / (1.0 - top), 0.0, 1.0))
