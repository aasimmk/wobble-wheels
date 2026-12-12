class_name Icon
extends Control
## A vector icon drawn in code, so it stays crisp at any size and needs no
## image files. Every shape gets a thick dark outline underneath, so an icon
## reads on any background. Pick the picture with `kind` (see `KINDS`);
## `color` is the main fill.
##
## Drawing happens in a 100 x 100 box that is scaled to the control (square
## fit, centred). Each kind has its own small `_draw_<kind>` function.

## Every kind this control can draw. The gallery and tests iterate this.
const KINDS: Array[StringName] = [
	&"play", &"pause", &"retry", &"reset", &"home", &"gear", &"car", &"car_normal",
	&"flag", &"star", &"trophy", &"medal", &"music", &"speaker", &"speaker_off",
	&"back", &"arrow_left", &"arrow_right", &"arrow_up", &"arrow_down", &"check", &"cross",
	&"lock", &"lock_open", &"gamepad", &"keyboard", &"snail", &"rocket", &"sun",
	&"one_player", &"two_players", &"person", &"split_horizontal", &"split_vertical",
	&"laps", &"quality_low", &"quality_medium", &"quality_high", &"window",
	&"fullscreen", &"monitor", &"update", &"hold", &"steering", &"auto_go",
	&"rumble", &"rumble_off", &"rumble_strong", &"trash", &"plus", &"minus", &"wrong_way", &"robot", &"ai_count",
	&"palm", &"tower", &"nature", &"city", &"pin", &"saloon", &"coupe", &"hypercar", &"grip", &"bolt",
	&"parrot", &"planet", &"penguin", &"clock_tower", &"torch", &"wedge", &"grand_tourer", &"muscle",
	&"cactus", &"volcano", &"lollipop", &"toy_blocks", &"torii", &"shell_hall", &"arena", &"pyramid",
	&"tuner", &"electric", &"four_by_four", &"rally", &"truck", &"wings", &"jetpack",
	&"dinosaur", &"fish", &"needle_tower", &"dome", &"gateway", &"cable_car", &"red_bridge",
	&"outfit", &"outfit_alt", &"catch_up", &"stadium", &"moon", &"raindrop", &"snowflake",
	&"road", &"cloud", &"weather", &"weather_surprise",
]

const _BOX := 100.0
const _WHEEL := Color("2b2f3a")
const _SKIN := Color("ffcf9f")

static var _warned: Dictionary = {}

@export var kind: StringName = &"play":
	set(value):
		kind = value
		queue_redraw()
## Main fill colour.
@export var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Colour of the outline under every shape and of small details.
@export var outline: Color = UiTheme.INK:
	set(value):
		outline = value
		queue_redraw()

## Outline thickness in box units (about 7% of the icon, half of it visible).
var _ow: float = 7.0
## Local transform used by the helpers so one drawing can be reused small.
var _o := Vector2.ZERO
var _s: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(64, 64)


## Convenience constructor: a square icon of `size` pixels.
static func make(icon_kind: StringName, size: float, icon_color := Color.WHITE) -> Icon:
	var icon := Icon.new()
	icon.kind = icon_kind
	icon.color = icon_color
	icon.custom_minimum_size = Vector2(size, size)
	return icon


func _draw() -> void:
	var side := minf(size.x, size.y)
	if side <= 0.0:
		return
	draw_set_transform((size - Vector2(side, side)) / 2.0, 0.0, Vector2.ONE * (side / _BOX))
	_o = Vector2.ZERO
	_s = 1.0
	match kind:
		&"play": _draw_play()
		&"pause": _draw_pause()
		&"retry": _draw_retry(false)
		&"reset": _draw_retry(true)
		&"home": _draw_home()
		&"gear": _draw_gear()
		&"car", &"car_normal": _car(Vector2.ZERO, 1.0)
		&"flag": _draw_flag()
		&"star": _draw_star()
		&"trophy": _draw_trophy()
		&"medal": _draw_medal()
		&"music": _draw_music()
		&"speaker": _draw_speaker(false)
		&"speaker_off": _draw_speaker(true)
		&"back": _draw_back()
		&"arrow_left": _draw_arrow(0.0)
		&"arrow_right": _draw_arrow(180.0)
		&"arrow_up": _draw_arrow(90.0)
		&"arrow_down": _draw_arrow(270.0)
		&"check": _draw_check()
		&"cross": _draw_cross()
		&"lock": _draw_lock()
		&"lock_open": _draw_lock_open()
		&"gamepad": _gamepad(Vector2.ZERO, 1.0)
		&"keyboard": _draw_keyboard()
		&"snail": _draw_snail()
		&"rocket": _draw_rocket()
		&"sun": _draw_sun()
		&"one_player": _draw_one_player()
		&"two_players": _draw_two_players()
		&"person": _draw_person()
		&"split_horizontal": _draw_split(true)
		&"split_vertical": _draw_split(false)
		&"laps": _draw_laps()
		&"quality_low": _draw_quality(1)
		&"quality_medium": _draw_quality(2)
		&"quality_high": _draw_quality(3)
		&"window": _draw_window()
		&"fullscreen": _draw_fullscreen()
		&"monitor": _draw_monitor()
		&"update": _draw_update()
		&"hold": _draw_hold()
		&"steering": _draw_steering()
		&"auto_go": _draw_auto_go()
		&"rumble": _draw_rumble()
		&"rumble_off": _draw_rumble_off()
		&"rumble_strong": _draw_rumble_strong()
		&"trash": _draw_trash()
		&"plus": _draw_plus()
		&"minus": _draw_minus()
		&"wrong_way": _draw_wrong_way()
		&"robot": _draw_robot()
		&"ai_count": _draw_ai_count()
		&"catch_up": _draw_catch_up()
		&"palm": _draw_palm()
		&"tower": _draw_tower()
		&"nature": _draw_nature()
		&"city": _draw_city()
		&"pin": _draw_pin()
		&"saloon": _draw_car_shape(0)
		&"coupe": _draw_car_shape(1)
		&"hypercar": _draw_car_shape(2)
		&"wedge": _draw_car_shape(3)
		&"grand_tourer": _draw_car_shape(4)
		&"muscle": _draw_car_shape(5)
		&"tuner": _draw_car_shape(6)
		&"electric": _draw_car_shape(7)
		&"four_by_four": _draw_car_shape(8)
		&"rally": _draw_car_shape(9)
		&"truck": _draw_truck()
		&"wings": _draw_wings()
		&"road": _draw_road()
		&"cloud": _draw_cloud()
		&"weather": _draw_weather()
		&"weather_surprise": _draw_weather_surprise()
		&"jetpack": _draw_jetpack()
		&"dinosaur": _draw_dinosaur()
		&"fish": _draw_fish()
		&"needle_tower": _draw_needle_tower()
		&"dome": _draw_dome()
		&"gateway": _draw_gateway()
		&"cable_car": _draw_cable_car()
		&"red_bridge": _draw_red_bridge()
		&"cactus": _draw_cactus()
		&"volcano": _draw_volcano()
		&"lollipop": _draw_lollipop()
		&"toy_blocks": _draw_toy_blocks()
		&"torii": _draw_torii()
		&"shell_hall": _draw_shell_hall()
		&"arena": _draw_arena()
		&"stadium": _draw_stadium()
		&"moon": _draw_moon()
		&"raindrop": _draw_raindrop()
		&"snowflake": _draw_snowflake()
		&"pyramid": _draw_pyramid()
		&"parrot": _draw_parrot()
		&"planet": _draw_planet()
		&"penguin": _draw_penguin()
		&"clock_tower": _draw_clock_tower()
		&"torch": _draw_torch()
		&"grip": _draw_grip()
		&"bolt": _draw_bolt()
		&"outfit": _draw_outfit(false)
		&"outfit_alt": _draw_outfit(true)
		_: _draw_unknown()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- helpers ---------------------------------------------------------------

## Points from a flat [x, y, x, y, ...] list, through the local transform.
func _pp(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(_o + Vector2(float(flat[i]), float(flat[i + 1])) * _s)
	return out


func _circle_pts(cx: float, cy: float, r: float, n: int = 40) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(_o + (Vector2(cx, cy) + Vector2(cos(a), sin(a)) * r) * _s)
	return out


## Rounded rectangle polygon.
func _rr(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	r = minf(r, minf(w, h) / 2.0)
	var corners := [
		[x + w - r, y + r, -90.0], [x + w - r, y + h - r, 0.0],
		[x + r, y + h - r, 90.0], [x + r, y + r, 180.0],
	]
	for c in corners:
		for k in 7:
			var a := deg_to_rad(float(c[2]) + 90.0 * float(k) / 6.0)
			out.append(_o + Vector2(float(c[0]) + cos(a) * r, float(c[1]) + sin(a) * r) * _s)
	return out


## Points along an arc (degrees, clockwise on screen, 0 = right).
func _arc_pts(cx: float, cy: float, r: float, from_deg: float, to_deg: float, n: int = 28) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(from_deg, to_deg, float(i) / float(n)))
		out.append(_o + (Vector2(cx, cy) + Vector2(cos(a), sin(a)) * r) * _s)
	return out


## Rotates box-unit points around (50, 50).
func _rotated(flat: Array, deg: float) -> Array:
	var out: Array = []
	var a := deg_to_rad(deg)
	for i in range(0, flat.size() - 1, 2):
		var v := (Vector2(float(flat[i]), float(flat[i + 1])) - Vector2(50, 50)).rotated(a) + Vector2(50, 50)
		out.append(v.x)
		out.append(v.y)
	return out


func _fill(poly: PackedVector2Array, col: Color) -> void:
	if poly.size() < 3:
		return
	draw_colored_polygon(poly, col)
	var edge := poly.duplicate()
	edge.append(poly[0])
	draw_polyline(edge, col, 1.0, true)


## Filled polygons sharing one outline pass, so overlaps do not show seams.
func _shape(polys: Array, col: Color, outlined: bool = true) -> void:
	if outlined:
		for p: PackedVector2Array in polys:
			var grown := Geometry2D.offset_polygon(p, _ow * 0.5 * _s, Geometry2D.JOIN_ROUND)
			if grown.is_empty():
				var flipped := p.duplicate()
				flipped.reverse()
				grown = Geometry2D.offset_polygon(flipped, _ow * 0.5 * _s, Geometry2D.JOIN_ROUND)
			for g: PackedVector2Array in grown:
				_fill(g, outline)
	for p: PackedVector2Array in polys:
		_fill(p, col)


## Thick round-capped lines (each entry of `lines` is a PackedVector2Array).
func _strokes(lines: Array, col: Color, w: float, closed: bool = false) -> void:
	var wide := (w + _ow) * _s
	var thin := w * _s
	for pass_i in 2:
		var width := wide if pass_i == 0 else thin
		var c := outline if pass_i == 0 else col
		for pts: PackedVector2Array in lines:
			var line := pts.duplicate()
			if closed:
				line.append(pts[0])
			draw_polyline(line, c, width, true)
			var caps: Array = []
			if closed:
				caps = []
			elif pts.size() <= 8:
				caps = Array(pts)
			else:
				caps = [pts[0], pts[pts.size() - 1]]
			for p: Vector2 in caps:
				_fill(_disc(p, width / 2.0), c)


func _disc(p: Vector2, r: float, n: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(p + Vector2(cos(a), sin(a)) * r)
	return out


## Arrow head polygon: tip, pointing along `dir`.
func _head(tip: Vector2, dir: Vector2, length: float, width: float) -> Array:
	var d := dir.normalized()
	var n := Vector2(-d.y, d.x)
	var base := tip - d * length
	return [tip.x, tip.y, base.x + n.x * width, base.y + n.y * width, base.x - n.x * width, base.y - n.y * width]


# --- kinds -----------------------------------------------------------------

func _draw_unknown() -> void:
	if not _warned.has(kind):
		_warned[kind] = true
		push_warning("Icon: unknown kind '%s'" % kind)
	_shape([_circle_pts(50, 50, 34)], color)


func _draw_play() -> void:
	_shape([_pp([28, 14, 28, 86, 88, 50])], color)


func _draw_pause() -> void:
	_shape([_rr(22, 16, 22, 68, 6), _rr(56, 16, 22, 68, 6)], color)


func _draw_retry(with_dot: bool) -> void:
	var arc := _arc_pts(50, 50, 30, 20, 290)
	_strokes([arc], color, 14)
	var end := Vector2(50, 50) + Vector2(cos(deg_to_rad(290.0)), sin(deg_to_rad(290.0))) * 30.0
	var tangent := Vector2(-sin(deg_to_rad(290.0)), cos(deg_to_rad(290.0)))
	_shape([_pp(_head(end + tangent * 16.0, tangent, 30.0, 19.0))], color)
	if with_dot:
		_shape([_circle_pts(50, 50, 9)], color)


func _draw_home() -> void:
	_shape([_pp([22, 46, 78, 46, 78, 88, 22, 88])], color)
	_shape([_pp([68, 14, 80, 14, 80, 40, 68, 30])], color.darkened(0.25))
	_shape([_pp([6, 54, 50, 12, 94, 54])], UiTheme.PLAYER_COLORS[0])
	_fill(_rr(42, 60, 16, 28, 4), outline)
	_fill(_rr(28, 54, 10, 10, 2), UiTheme.SKY)
	_fill(_rr(62, 54, 10, 10, 2), UiTheme.SKY)


func _draw_gear() -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var base := float(i) * 45.0
		for step: Array in [[-11.0, 33.0], [-7.0, 45.0], [7.0, 45.0], [11.0, 33.0]]:
			var a := deg_to_rad(base + float(step[0]))
			pts.append(_o + (Vector2(50, 50) + Vector2(cos(a), sin(a)) * float(step[1])) * _s)
	_shape([pts], color)
	_fill(_circle_pts(50, 50, 15), outline)


## Side-view cartoon car. Body uses `color`; `o`/`s` place and shrink it.
func _car(o: Vector2, s: float) -> void:
	var prev_o := _o
	var prev_s := _s
	_o = prev_o + o * prev_s
	_s = prev_s * s
	_shape([_pp([22, 48, 33, 24, 67, 24, 80, 48]), _rr(5, 42, 90, 32, 11)], color)
	_fill(_pp([30, 46, 37, 29, 48, 29, 48, 46]), UiTheme.SKY)
	_fill(_pp([53, 46, 53, 29, 63, 29, 71, 46]), UiTheme.SKY)
	_fill(_circle_pts(88, 55, 5), UiTheme.ACCENT)
	_fill(_rr(6, 52, 8, 8, 3), UiTheme.PLAYER_COLORS[0])
	for x in [28.0, 72.0]:
		_shape([_circle_pts(x, 74, 14)], _WHEEL)
		_fill(_circle_pts(x, 74, 5.5), UiTheme.PAPER)
	_o = prev_o
	_s = prev_s


func _draw_flag() -> void:
	_shape([_rr(18, 8, 8, 86, 3)], color)
	_shape([_circle_pts(22, 10, 7)], UiTheme.ACCENT)
	var x0 := 26.0
	var y0 := 14.0
	_shape([_pp([x0, y0, x0 + 64, y0, x0 + 64, y0 + 44, x0, y0 + 44])], color)
	for row in 3:
		for col_i in 4:
			if (row + col_i) % 2 == 1:
				var cx := x0 + 16.0 * float(col_i)
				var cy := y0 + 44.0 / 3.0 * float(row)
				_fill(_pp([cx, cy, cx + 16, cy, cx + 16, cy + 44.0 / 3.0, cx, cy + 44.0 / 3.0]), outline)


func _star_pts(cx: float, cy: float, outer: float, inner: float) -> PackedVector2Array:
	var pts: Array = []
	for i in 10:
		var r := outer if i % 2 == 0 else inner
		var a := deg_to_rad(-90.0 + 36.0 * float(i))
		pts.append(cx + cos(a) * r)
		pts.append(cy + sin(a) * r)
	return _pp(pts)


func _draw_star() -> void:
	_shape([_star_pts(50, 54, 46, 20)], color)


func _draw_trophy() -> void:
	_strokes([_arc_pts(27, 32, 13, 90, 270)], color, 7)
	_strokes([_arc_pts(73, 32, 13, -90, 90)], color, 7)
	_shape([_pp([26, 12, 74, 12, 72, 40, 62, 58, 38, 58, 28, 40]), _rr(43, 54, 14, 20, 3)], color)
	_shape([_rr(28, 72, 44, 14, 5)], color.darkened(0.2))
	_fill(_star_pts(50, 34, 12, 5), UiTheme.ACCENT)


func _draw_medal() -> void:
	_shape([_pp([26, 6, 46, 6, 60, 44, 40, 44])], UiTheme.PLAYER_COLORS[0])
	_shape([_pp([74, 6, 54, 6, 40, 44, 60, 44])], UiTheme.PLAYER_COLORS[1])
	_shape([_circle_pts(50, 64, 29)], color)
	_fill(_circle_pts(50, 64, 21), color.darkened(0.15))
	_fill(_star_pts(50, 65, 15, 6.5), color.lightened(0.45))


func _draw_music() -> void:
	_shape([_pp([34, 18, 80, 8, 80, 30, 34, 40]), _rr(32, 20, 7, 56, 2), _rr(74, 12, 7, 54, 2)], color)
	_shape([_circle_pts(26, 76, 11), _circle_pts(68, 68, 11)], color)


func _draw_speaker(muted: bool) -> void:
	var dx := -8.0 if muted else 0.0
	_shape([_pp([12 + dx, 38, 30 + dx, 38, 50 + dx, 20, 50 + dx, 80, 30 + dx, 62, 12 + dx, 62])], color)
	if muted:
		var red: Color = UiTheme.PLAYER_COLORS[0]
		_strokes([_pp([64, 36, 90, 64]), _pp([90, 36, 64, 64])], red, 11)
	else:
		_strokes([_arc_pts(48, 50, 18, -48, 48)], color, 8)
		_strokes([_arc_pts(48, 50, 34, -48, 48)], color, 8)


func _draw_back() -> void:
	_shape([_circle_pts(50, 50, 44)], color)
	_fill(_pp([22, 50, 46, 26, 46, 40, 78, 40, 78, 60, 46, 60, 46, 74]), outline)


func _draw_arrow(deg: float) -> void:
	_shape([_pp(_rotated([10, 50, 46, 16, 46, 36, 90, 36, 90, 64, 46, 64, 46, 84], deg))], color)


func _draw_check() -> void:
	_strokes([_pp([18, 54, 40, 76, 82, 26])], color, 17)


func _draw_cross() -> void:
	_strokes([_pp([24, 24, 76, 76]), _pp([76, 24, 24, 76])], color, 17)


func _draw_lock() -> void:
	_strokes([_arc_pts(50, 40, 19, 180, 360), _pp([31, 40, 31, 52]), _pp([69, 40, 69, 52])], UiTheme.PAPER.darkened(0.15), 10)
	_shape([_rr(20, 46, 60, 44, 10)], color)
	_fill(_circle_pts(50, 64, 7), outline)
	_fill(_pp([47, 64, 53, 64, 55, 78, 45, 78]), outline)


## The lock with its shackle lifted and swung free on the left: open.
func _draw_lock_open() -> void:
	_strokes([_arc_pts(50, 24, 19, 180, 360), _pp([31, 24, 31, 32]), _pp([69, 24, 69, 52])], UiTheme.PAPER.darkened(0.15), 10)
	_shape([_rr(20, 46, 60, 44, 10)], color)
	_fill(_circle_pts(50, 64, 7), outline)
	_fill(_pp([47, 64, 53, 64, 55, 78, 45, 78]), outline)


func _gamepad(o: Vector2, s: float) -> void:
	var prev_o := _o
	var prev_s := _s
	_o = prev_o + o * prev_s
	_s = prev_s * s
	_shape([_rr(12, 30, 76, 38, 17), _circle_pts(26, 64, 17), _circle_pts(74, 64, 17)], color)
	_fill(_pp([22, 44, 30, 44, 30, 52, 38, 52, 38, 60, 30, 60, 30, 68, 22, 68, 22, 60, 14, 60, 14, 52, 22, 52]), outline)
	_fill(_circle_pts(66, 46, 5.5), UiTheme.PLAYER_COLORS[0])
	_fill(_circle_pts(78, 56, 5.5), UiTheme.ACCENT)
	_fill(_circle_pts(54, 56, 5.5), UiTheme.GOOD)
	_o = prev_o
	_s = prev_s


func _draw_keyboard() -> void:
	_shape([_rr(6, 24, 88, 56, 9)], color)
	for row in 3:
		var n := 6 if row < 2 else 0
		for k in n:
			_fill(_rr(13.0 + 13.0 * float(k) + 5.0 * float(row), 32.0 + 14.0 * float(row), 9, 9, 2), outline)
	_fill(_rr(26, 62, 48, 9, 2), outline)
	_fill(_rr(13, 62, 10, 9, 2), outline)
	_fill(_rr(77, 62, 10, 9, 2), outline)


func _draw_snail() -> void:
	var body := Color("f6bd60")
	_shape([_rr(6, 66, 88, 18, 9), _rr(76, 40, 14, 40, 7)], body)
	_strokes([_pp([80, 44, 76, 22]), _pp([88, 46, 94, 24])], body, 4)
	_shape([_circle_pts(76, 20, 5), _circle_pts(94, 22, 5)], UiTheme.PAPER)
	_shape([_circle_pts(42, 46, 33)], color)
	var spiral := PackedVector2Array()
	for i in 41:
		var t := float(i) / 40.0
		var a := t * TAU * 2.2
		var r := 4.0 + t * 20.0
		spiral.append(_o + (Vector2(42, 46) + Vector2(cos(a), sin(a)) * r) * _s)
	draw_polyline(spiral, outline, 4.0 * _s, true)


func _draw_rocket() -> void:
	_shape([_pp([40, 70, 50, 96, 60, 70])], UiTheme.ACCENT)
	_shape([_pp([34, 48, 14, 76, 34, 72]), _pp([66, 48, 86, 76, 66, 72])], UiTheme.PLAYER_COLORS[0])
	_shape([_pp([50, 6, 60, 18, 66, 40, 66, 72, 34, 72, 34, 40, 40, 18])], color)
	_shape([_circle_pts(50, 40, 10)], UiTheme.SKY)


func _draw_sun() -> void:
	var rays: Array = []
	for i in 8:
		var a := deg_to_rad(45.0 * float(i))
		rays.append(_pp([50 + cos(a) * 33, 50 + sin(a) * 33, 50 + cos(a) * 45, 50 + sin(a) * 45]))
	_strokes(rays, color, 8)
	_shape([_circle_pts(50, 50, 24)], color)
	_fill(_circle_pts(42, 46, 3.2), outline)
	_fill(_circle_pts(58, 46, 3.2), outline)
	draw_polyline(_arc_pts(50, 52, 10, 20, 160, 10), outline, 3.0 * _s, true)


func _person(cx: float, cy: float, k: float) -> Array:
	var body: Array = []
	for i in 15:
		var a := deg_to_rad(180.0 + 180.0 * float(i) / 14.0)
		body.append(cx + cos(a) * 28.0 * k)
		body.append(cy + 32.0 * k + sin(a) * 32.0 * k)
	return [_circle_pts(cx, cy - 20.0 * k, 15.0 * k), _pp(body)]


func _draw_person() -> void:
	_shape(_person(50, 52, 1.2), color)


## A racer's head and shoulders in their suit (racers plan, phase 3): `color`
## is the suit. The plain outfit has a suit-coloured helmet and charcoal
## goggles; the alternate a white helmet with a suit stripe down the middle
## and a white yoke over the shoulders, as CharacterModel builds them.
func _draw_outfit(alt: bool) -> void:
	var white := Color("f4f4f0")
	var shoulders: Array = []
	for i in 15:
		var a := deg_to_rad(180.0 + 180.0 * float(i) / 14.0)
		shoulders.append(50.0 + cos(a) * 36.0)
		shoulders.append(98.0 + sin(a) * 32.0)
	_shape([_pp(shoulders)], color)
	if alt:
		for yoke in Geometry2D.intersect_polygons(_pp(shoulders), _pp([0, 66, 100, 66, 100, 80, 0, 80])):
			_fill(yoke, white)
	_shape([_circle_pts(50, 44, 26)], _SKIN)
	var shell := _arc_pts(50, 44, 29, 180, 360, 24)
	shell.append(_o + Vector2(79, 48) * _s)
	shell.append(_o + Vector2(21, 48) * _s)
	_shape([shell], white if alt else color)
	if alt:
		_fill(_pp([44, 15, 56, 15, 56, 47, 44, 47]), color)
	_fill(_rr(26, 47, 48, 13, 6), outline)
	_fill(_circle_pts(38, 53, 4.5), UiTheme.SKY)
	_fill(_circle_pts(62, 53, 4.5), UiTheme.SKY)
	draw_polyline(_arc_pts(50, 62, 8, 20, 160, 10), outline, 3.0 * _s, true)


func _draw_one_player() -> void:
	_shape([_circle_pts(50, 20, 14), _rr(30, 38, 40, 30, 12), _rr(34, 62, 14, 30, 6), _rr(52, 62, 14, 30, 6)], color)


func _draw_two_players() -> void:
	_shape(_person(32, 50, 0.95), color.darkened(0.25))
	_shape(_person(66, 56, 1.05), color)


func _draw_split(horizontal: bool) -> void:
	if horizontal:
		_shape([_rr(8, 14, 84, 33, 7), _rr(8, 53, 84, 33, 7)], color)
	else:
		_shape([_rr(8, 14, 39, 72, 7), _rr(53, 14, 39, 72, 7)], color)


func _draw_laps() -> void:
	var loop := PackedVector2Array()
	for i in 48:
		var a := TAU * float(i) / 48.0
		loop.append(_o + Vector2(50.0 + cos(a) * 38.0, 58.0 + sin(a) * 26.0) * _s)
	_strokes([loop], color, 14, true)
	_strokes([_pp([34, 18, 34, 56])], UiTheme.PAPER, 5)
	_shape([_pp([36, 18, 62, 27, 36, 38])], UiTheme.PLAYER_COLORS[0])


func _draw_quality(bars: int) -> void:
	for i in 3:
		var h := 28.0 + 24.0 * float(i)
		var col := color if i < bars else Color(color, 0.28)
		_shape([_rr(10.0 + 28.0 * float(i), 86.0 - h, 24, h, 6)], col)


func _draw_window() -> void:
	_shape([_rr(8, 16, 84, 68, 9)], color)
	_fill(_pp([8, 34, 92, 34, 92, 30, 8, 30]), outline)
	_fill(_rr(8, 16, 84, 18, 9), outline)
	_fill(_circle_pts(20, 25, 3.5), UiTheme.PLAYER_COLORS[0])
	_fill(_circle_pts(31, 25, 3.5), UiTheme.ACCENT)
	_fill(_circle_pts(42, 25, 3.5), UiTheme.GOOD)
	_fill(_rr(15, 40, 70, 38, 4), UiTheme.SKY)


func _draw_fullscreen() -> void:
	var lines: Array = []
	for corner: Array in [[1.0, 1.0], [-1.0, 1.0], [1.0, -1.0], [-1.0, -1.0]]:
		var sx := float(corner[0])
		var sy := float(corner[1])
		var cx := 50.0 - 36.0 * sx
		var cy := 50.0 - 36.0 * sy
		lines.append(_pp([cx + 24.0 * sx, cy, cx, cy, cx, cy + 24.0 * sy]))
	_strokes(lines, color, 12)


func _draw_monitor() -> void:
	_shape([_rr(40, 66, 20, 16, 2), _rr(26, 80, 48, 10, 5)], color.darkened(0.2))
	_shape([_rr(8, 12, 84, 58, 9)], color)
	_fill(_rr(15, 19, 70, 44, 4), UiTheme.SKY)


func _draw_update() -> void:
	_shape([_circle_pts(32, 46, 17), _circle_pts(52, 34, 22), _circle_pts(74, 46, 15), _rr(16, 44, 72, 20, 10)], color)
	_shape([_pp([42, 44, 58, 44, 58, 64, 72, 64, 50, 92, 28, 64, 42, 64])], UiTheme.ACCENT)


func _draw_hold() -> void:
	_shape([_rr(18, 74, 64, 16, 6)], color.darkened(0.45))
	_shape([_rr(24, 62, 52, 16, 7)], color)
	_strokes([_pp([14, 50, 22, 56]), _pp([86, 50, 78, 56]), _pp([8, 36, 18, 42]), _pp([92, 36, 82, 42])], UiTheme.ACCENT, 5)
	_shape([_rr(26, 4, 48, 32, 14), _rr(41, 16, 18, 46, 9)], _SKIN)


func _draw_steering() -> void:
	_strokes([_pp([50, 50, 14, 54]), _pp([50, 50, 86, 54]), _pp([50, 50, 50, 88])], color, 11)
	_strokes([_arc_pts(50, 50, 38, 0, 360, 40)], color, 13, true)
	_shape([_circle_pts(50, 50, 14)], UiTheme.ACCENT)


func _draw_auto_go() -> void:
	_strokes([_pp([4, 38, 26, 38]), _pp([2, 52, 22, 52]), _pp([6, 66, 26, 66])], UiTheme.ACCENT, 6)
	_car(Vector2(18, 0), 0.82)
	_shape([_pp([66, 8, 90, 20, 66, 32])], UiTheme.GOOD)


func _draw_rumble() -> void:
	_gamepad(Vector2(15, 14), 0.7)
	var left := _pp([12, 34, 5, 44, 12, 54, 5, 64, 12, 74])
	var right := _pp([88, 34, 95, 44, 88, 54, 95, 64, 88, 74])
	_strokes([left, right], UiTheme.ACCENT, 5)


## A still pad: no shake lines, and a small red cross.
func _draw_rumble_off() -> void:
	_gamepad(Vector2(15, 14), 0.7)
	_strokes([_pp([70, 66, 92, 88]), _pp([92, 66, 70, 88])], UiTheme.PLAYER_COLORS[0], 8)


## Two rows of thick shake lines each side.
func _draw_rumble_strong() -> void:
	_gamepad(Vector2(15, 14), 0.7)
	var lines: Array = []
	for dx in [0.0, 10.0]:
		lines.append(_pp([12.0 - dx, 30, 4.0 - dx, 41, 12.0 - dx, 52, 4.0 - dx, 63, 12.0 - dx, 74]))
		lines.append(_pp([88.0 + dx, 30, 96.0 + dx, 41, 88.0 + dx, 52, 96.0 + dx, 63, 88.0 + dx, 74]))
	_strokes(lines, UiTheme.ACCENT, 6)


func _draw_trash() -> void:
	_shape([_pp([24, 32, 76, 32, 70, 90, 30, 90])], color)
	_shape([_rr(16, 20, 68, 11, 5), _rr(38, 10, 24, 12, 4)], color.darkened(0.2))
	for x in [40.0, 50.0, 60.0]:
		_fill(_rr(x - 2.0, 42.0, 4.0, 38.0, 2.0), outline)


func _draw_plus() -> void:
	_shape([_pp([38, 12, 62, 12, 62, 38, 88, 38, 88, 62, 62, 62, 62, 88, 38, 88, 38, 62, 12, 62, 12, 38, 38, 38])], color)


func _draw_minus() -> void:
	_shape([_rr(12, 36, 76, 28, 8)], color)


func _draw_wrong_way() -> void:
	var path := PackedVector2Array()
	path.append_array(_pp([28, 90, 28, 44]))
	path.append_array(_arc_pts(50, 44, 22, 180, 360, 16))
	path.append_array(_pp([72, 44, 72, 62]))
	_strokes([path], color, 15)
	_shape([_pp(_head(Vector2(72, 94), Vector2(0, 1), 32.0, 22.0))], color)


func _draw_robot() -> void:
	_strokes([_pp([50, 30, 50, 14])], color, 5)
	_shape([_circle_pts(50, 12, 7)], UiTheme.ACCENT)
	_shape([_rr(8, 46, 14, 22, 4), _rr(78, 46, 14, 22, 4)], color.darkened(0.3))
	_shape([_rr(18, 28, 64, 56, 13)], color)
	_shape([_circle_pts(36, 50, 10), _circle_pts(64, 50, 10)], UiTheme.SKY)
	_fill(_circle_pts(37, 51, 4.5), outline)
	_fill(_circle_pts(65, 51, 4.5), outline)
	_fill(_rr(34, 68, 32, 8, 3), outline)


func _draw_ai_count() -> void:
	_car(Vector2(0, -2), 0.66)
	_car(Vector2(30, 36), 0.66)


## Split-screen catch-up (Grown-ups): a car out in front, and a second car
## behind it in player 2's colour with speed lines and a plus.
func _draw_catch_up() -> void:
	var paint := color
	color = UiTheme.PAPER.darkened(0.2)
	_car(Vector2(40, 2), 0.6)
	color = UiTheme.PLAYER_COLORS[1]
	_car(Vector2(12, 42), 0.64)
	color = paint
	_strokes([_pp([0, 68, 12, 68]), _pp([2, 82, 14, 82])], color, 8)
	_shape([_pp([16, 6, 28, 6, 28, 18, 40, 18, 40, 30, 28, 30, 28, 42, 16, 42, 16, 30, 4, 30, 4, 18, 16, 18])], UiTheme.ACCENT)


# --- worlds, cities and the car carousel (content plan A7) -------------------

## Beach world: a leaning palm on a little island.
func _draw_palm() -> void:
	_shape([_pp([8, 88, 92, 88, 80, 76, 20, 76])], Color("f4d58d"))
	_strokes([_pp([46, 80, 48, 64, 52, 48, 58, 34, 62, 24])], Color("a47a52"), 9)
	var top := Vector2(62, 24)
	var leaves: Array = []
	for a: float in [200.0, 245.0, 290.0, 335.0, 20.0]:
		var d := Vector2.from_angle(deg_to_rad(a))
		var n := Vector2(-d.y, d.x)
		var tip := top + d * 32.0 + Vector2(0, 10)
		var mid := top + d * 18.0
		leaves.append(_pp([top.x, top.y, mid.x + n.x * 8, mid.y + n.y * 8 - 4, tip.x, tip.y, mid.x - n.x * 8, mid.y - n.y * 8 - 4]))
	_shape(leaves, color if color != Color.WHITE else Color("4fa64a"))
	_fill(_circle_pts(60, 29, 4), Color("6b4a2e"))
	_fill(_circle_pts(67, 30, 4), Color("6b4a2e"))


## Paris: a tall lattice tower, drawn as its outline with a deck and an arch.
## Jungle: a parrot on a branch.
func _draw_parrot() -> void:
	_strokes([_pp([10, 82, 90, 74])], Color("8a5a35"), 8)
	var body := color if color != Color.WHITE else Color("e8453c")
	_shape([_pp([44, 78, 36, 60, 38, 40, 48, 24, 62, 20, 72, 28, 70, 44, 62, 62, 58, 92, 50, 92])], body)
	_shape([_pp([42, 48, 26, 62, 30, 72, 50, 64])], Color("2f7fd1"))
	_shape([_pp([44, 56, 34, 66, 46, 66])], Color("f6d55c"), false)
	_shape([_pp([70, 28, 84, 32, 78, 42, 70, 38])], Color("f4d58d"))
	_fill(_circle_pts(62, 30, 4.5), Color.WHITE)
	_fill(_circle_pts(63, 30, 2.5), outline)


## Space: a ringed planet with a little moon. The ring is a flat ellipse,
## its back half drawn behind the planet and its front half over it.
func _draw_planet() -> void:
	var body := color if color != Color.WHITE else Color("8c7ae6")
	var ring := Color("f6d55c")
	_strokes([_ellipse_pts(50, 54, 46, 13, 180, 360)], ring, 7)
	_shape([_circle_pts(50, 52, 27)], body)
	_fill(_pp([28, 44, 46, 38, 68, 42, 74, 50, 54, 48, 30, 52]), body.lightened(0.25))
	_strokes([_ellipse_pts(50, 54, 46, 13, 0, 180)], ring, 7)
	_shape([_circle_pts(86, 16, 8)], Color("d9d9d9"))


func _ellipse_pts(cx: float, cy: float, rx: float, ry: float, from_deg: float, to_deg: float, n: int = 20) -> PackedVector2Array:
	var flat: Array = []
	for k in n + 1:
		var a := deg_to_rad(lerpf(from_deg, to_deg, float(k) / n))
		flat.append_array([cx + cos(a) * rx, cy + sin(a) * ry])
	return _pp(flat)


## Arctic: a penguin.
func _draw_penguin() -> void:
	_shape([_pp([50, 8, 70, 22, 76, 56, 70, 86, 30, 86, 24, 56, 30, 22])], Color("2b2f3a"))
	_fill(_pp([50, 30, 64, 40, 66, 70, 58, 82, 42, 82, 34, 70, 36, 40]), Color.WHITE)
	_fill(_circle_pts(44, 26, 4), Color.WHITE)
	_fill(_circle_pts(56, 26, 4), Color.WHITE)
	_fill(_circle_pts(44, 26, 2), outline)
	_fill(_circle_pts(56, 26, 2), outline)
	_shape([_pp([44, 33, 56, 33, 50, 41])], Color("f29a3f"))
	_shape([_pp([30, 86, 44, 86, 40, 94, 26, 94]), _pp([56, 86, 70, 86, 74, 94, 60, 94])], Color("f29a3f"))


## Desert Canyon: a saguaro cactus in front of a mesa.
func _draw_cactus() -> void:
	_shape([_pp([4, 92, 14, 52, 46, 48, 56, 92])], Color("d0703f"))
	var col := color if color != Color.WHITE else Color("4f9a4a")
	_shape([_rr(56, 14, 16, 80, 8), _rr(36, 36, 12, 26, 6), _rr(36, 54, 26, 10, 5), _rr(80, 26, 12, 24, 6), _rr(66, 44, 26, 10, 5)], col)
	_fill(_rr(61, 22, 3, 60, 1), col.darkened(0.25))


## Volcano: a cone with a glowing top and a puff of smoke.
func _draw_volcano() -> void:
	_shape([_circle_pts(58, 14, 10), _circle_pts(46, 20, 8), _circle_pts(68, 22, 7)], Color("c9c4c0"))
	var col := color if color != Color.WHITE else Color("5b4b49")
	_shape([_pp([4, 94, 38, 34, 62, 34, 96, 94])], col)
	_fill(_pp([38, 34, 62, 34, 58, 44, 54, 40, 50, 52, 46, 40, 42, 46]), Color("ff7a1f"))
	_fill(_pp([50, 52, 54, 62, 48, 74, 52, 86, 46, 86, 44, 72, 48, 62]), Color("ff9a3c"))


## Candy Land: a swirly lollipop.
func _draw_lollipop() -> void:
	_shape([_rr(46, 50, 8, 46, 3)], Color("f6efe0"))
	var col := color if color != Color.WHITE else Color("f25f9a")
	_shape([_circle_pts(50, 36, 30)], col)
	_strokes([_arc_pts(50, 36, 20, 0, 300, 24)], Color.WHITE, 6)
	_strokes([_arc_pts(50, 36, 10, 120, 400, 18)], Color.WHITE, 6)


## Toy Room: three stacked wooden blocks.
func _draw_toy_blocks() -> void:
	_shape([_rr(8, 58, 38, 36, 4)], Color("4fa3e0"))
	_shape([_rr(54, 58, 38, 36, 4)], Color("f6d55c"))
	var col := color if color != Color.WHITE else Color("ef5b5b")
	_shape([_rr(30, 18, 40, 38, 4)], col)
	_fill(_pp([42, 46, 50, 28, 58, 46, 54, 46, 50, 38, 46, 46]), Color.WHITE)
	_fill(_rr(20, 68, 14, 16, 2), Color.WHITE)
	_fill(_circle_pts(73, 76, 8), Color.WHITE)


## Tokyo: a gate with two posts and a curved top beam.
func _draw_torii() -> void:
	var col := color if color != Color.WHITE else Color("e2533a")
	_shape([_pp([4, 18, 50, 24, 96, 18, 92, 30, 50, 34, 8, 30]), _rr(14, 40, 72, 9, 2), _rr(22, 30, 10, 66, 2), _rr(68, 30, 10, 66, 2)], col)
	_fill(_rr(46, 33, 8, 8, 1), outline)


## Sydney: a harbour with an arch bridge and a small hall of fanned shells.
func _draw_shell_hall() -> void:
	_shape([_rr(0, 74, 100, 24, 4)], Color("4fa3e0"))
	_strokes([_arc_pts(50, 60, 40, 180, 360, 16)], Color("7d8590"), 5)
	_shape([_rr(6, 56, 88, 6, 2)], Color("7d8590"))
	_shape([_rr(56, 76, 38, 8, 2)], Color("d9c8a8"))
	var col := color if color != Color.WHITE else Color.WHITE
	_shape([_pp([58, 76, 64, 58, 72, 76])], col.darkened(0.1))
	_shape([_pp([66, 76, 80, 46, 86, 76])], col)
	_shape([_pp([80, 76, 90, 62, 92, 76])], col.darkened(0.05))


## Rome: a round arena with rows of arches.
func _draw_arena() -> void:
	var col := color if color != Color.WHITE else Color("e2b27a")
	_shape([_pp([6, 90, 6, 30, 30, 20, 70, 20, 94, 30, 94, 90]), _pp([60, 20, 94, 12, 94, 30])], col)
	for row in 3:
		var y := 34.0 + row * 19.0
		for k in 5:
			_fill(_rr(12.0 + k * 17.0, y, 9, 13, 4), outline)


## Monster truck arenas (arena plan, A2): a monster truck seen from the
## front, big wheels either side, in front of two tiers of stands full of
## crowd. Not Rome's `arena`, which is a ruined amphitheatre.
func _draw_stadium() -> void:
	var stand := Color("e9e5dc")
	_shape([_pp([2, 50, 10, 16, 90, 16, 98, 50]), _pp([0, 62, 4, 46, 96, 46, 100, 62])], stand)
	var shirts := [Color("f4a261"), Color("8ecae6"), Color("a7c957"), Color("f5a6c8"), Color("f6d55c")]
	for k in 8:
		_fill(_disc(_o + Vector2(17.0 + k * 9.5, 26.0) * _s, 3.6 * _s), shirts[k % shirts.size()])
		_fill(_disc(_o + Vector2(10.0 + k * 11.4, 39.0) * _s, 3.8 * _s), shirts[(k + 2) % shirts.size()])
	var col := color if color != Color.WHITE else Color("f4a261")
	for x in [18.0, 82.0]:
		_shape([_rr(x - 15.0, 62, 30, 36, 10)], _WHEEL)
		for k in 4:
			_fill(_rr(x - 13.0, 66.0 + k * 8.0, 26, 3, 1), _WHEEL.lightened(0.25))
	_shape([_rr(34, 52, 32, 14, 5), _rr(24, 62, 52, 20, 6)], col)
	_fill(_rr(37, 55, 26, 9, 3), UiTheme.SKY)
	_fill(_disc(_o + Vector2(33, 72) * _s, 4.0 * _s), Color("fff6dc"))
	_fill(_disc(_o + Vector2(67, 72) * _s, 4.0 * _s), Color("fff6dc"))
	for k in 3:
		_fill(_rr(43.0 + k * 6.0, 69, 3, 9, 1), outline)


## A crescent moon with two little stars: a night-time arena.
func _draw_moon() -> void:
	var col := color if color != Color.WHITE else Color("ffe08a")
	var crescent := Geometry2D.clip_polygons(_circle_pts(46, 52, 38), _circle_pts(66, 40, 30))
	_shape(crescent, col)
	_fill(_disc(_o + Vector2(82, 74) * _s, 5.0 * _s), col)
	_fill(_disc(_o + Vector2(88, 22) * _s, 4.0 * _s), col)


## A raindrop over a puddle: a rainy, muddy arena.
func _draw_raindrop() -> void:
	var col := color if color != Color.WHITE else Color("6fb6e8")
	_shape([_rr(10, 80, 80, 14, 7)], Color("8a6a4a"))
	var pts := _arc_pts(50, 56, 24, -20, 200, 24)
	pts.append(_o + Vector2(50, 6) * _s)
	_shape([pts], col)
	_fill(_disc(_o + Vector2(42, 56) * _s, 6.0 * _s), Color("cfe9ff"))


## A six-armed snowflake: a snowy arena.
func _draw_snowflake() -> void:
	var col := color if color != Color.WHITE else Color("dff3ff")
	var lines: Array = []
	for k in 6:
		var a := TAU * k / 6.0 + PI / 2.0
		var tip := Vector2(50, 50) + Vector2(cos(a), sin(a)) * 42.0
		lines.append(PackedVector2Array([_o + Vector2(50, 50) * _s, _o + tip * _s]))
		var mid := Vector2(50, 50) + Vector2(cos(a), sin(a)) * 26.0
		for side: float in [-1.0, 1.0]:
			var b := a + side * 0.7
			lines.append(PackedVector2Array([_o + mid * _s, _o + (mid + Vector2(cos(b), sin(b)) * 13.0) * _s]))
	_strokes(lines, col, 8)


## Cairo: three pyramids in the sand.
func _draw_pyramid() -> void:
	_shape([_rr(0, 82, 100, 16, 4)], Color("f0c97a"))
	var col := color if color != Color.WHITE else Color("e0b062")
	_shape([_pp([2, 84, 30, 44, 56, 84])], col.darkened(0.1))
	_shape([_pp([28, 84, 60, 20, 92, 84])], col)
	_fill(_pp([60, 20, 92, 84, 74, 84]), col.darkened(0.2))
	_shape([_pp([70, 84, 86, 58, 100, 84])], col.darkened(0.05))


## London: a clock tower with a pointed roof.
func _draw_clock_tower() -> void:
	var col := color if color != Color.WHITE else Color("d9c79a")
	_shape([_rr(36, 34, 28, 62, 2), _pp([34, 34, 50, 4, 66, 34])], col)
	_fill(_pp([38, 34, 50, 10, 62, 34]), Color("5f6b73"))
	_fill(_circle_pts(50, 48, 10), Color.WHITE)
	_strokes([_pp([50, 48, 50, 41]), _pp([50, 48, 55, 51])], outline, 3)
	_fill(_rr(44, 66, 4, 22, 2), col.darkened(0.25))
	_fill(_rr(52, 66, 4, 22, 2), col.darkened(0.25))


## New York: a hand holding up a torch with a flame.
func _draw_torch() -> void:
	var col := color if color != Color.WHITE else Color("7fb8a3")
	_shape([_pp([40, 96, 42, 64, 50, 58, 58, 64, 60, 96])], col)
	_shape([_pp([34, 40, 66, 40, 58, 58, 42, 58])], Color("e0b84f"))
	_shape([_pp([50, 4, 64, 22, 60, 38, 40, 38, 36, 22])], Color("ffb347"))
	_fill(_pp([50, 16, 56, 26, 54, 36, 46, 36, 44, 26]), Color("ffe08a"))


func _draw_tower() -> void:
	var col := color if color != Color.WHITE else Color("c46a3c")
	_shape([_pp([50, 4, 56, 30, 64, 56, 82, 94, 66, 94, 58, 72, 42, 72, 34, 94, 18, 94, 36, 56, 44, 30])], col)
	_fill(_rr(36, 52, 28, 6, 2), outline)
	_fill(_rr(42, 28, 16, 4, 2), outline)
	_fill(_arc_pts(50, 94, 10, 180, 360, 12), outline)


## Nature worlds: a hill with a tree and the sun.
func _draw_nature() -> void:
	_shape([_circle_pts(74, 26, 14)], UiTheme.ACCENT)
	_shape([_arc_pts(50, 100, 50, 180, 360, 24)], Color("7cc46b"))
	_shape([_rr(31, 46, 8, 30, 3)], Color("a47a52"))
	_shape([_circle_pts(35, 40, 18)], Color("3f9b4a"))


## City tour: a row of buildings with windows.
func _draw_city() -> void:
	var blocks := [[8, 44, 24, 48, Color("8ecae6")], [30, 20, 24, 72, Color("f6d55c")], [52, 36, 20, 56, Color("f5a6c8")], [70, 52, 24, 40, Color("8fd3b6")]]
	for blk: Array in blocks:
		_shape([_rr(blk[0], blk[1], blk[2], blk[3], 3)], blk[4])
	for blk: Array in blocks:
		var y: float = blk[1] + 8.0
		while y < float(blk[1]) + float(blk[3]) - 10.0:
			_fill(_rr(float(blk[0]) + 5.0, y, 5, 6, 1), outline)
			_fill(_rr(float(blk[0]) + float(blk[2]) - 10.0, y, 5, 6, 1), outline)
			y += 13.0


## A map pin.
func _draw_pin() -> void:
	var col := color if color != Color.WHITE else UiTheme.PLAYER_COLORS[0]
	var pts := _arc_pts(50, 38, 28, 150, 390, 24)
	pts.append(_o + Vector2(50, 94) * _s)
	_shape([pts], col)
	_fill(_circle_pts(50, 38, 11), UiTheme.PAPER)


## Car silhouettes for the carousel's class tiles: 0 saloon, 1 coupe,
## 2 hypercar. Side view, nose to the right, like `car`.
func _draw_car_shape(shape: int) -> void:
	match shape:
		0:
			_shape([_pp([24, 44, 34, 20, 70, 20, 80, 44]), _rr(3, 40, 94, 32, 9)], color)
			_fill(_pp([31, 42, 38, 25, 50, 25, 50, 42]), UiTheme.SKY)
			_fill(_pp([55, 42, 55, 25, 67, 25, 74, 42]), UiTheme.SKY)
			_fill(_rr(84, 48, 12, 7, 3), UiTheme.ACCENT)
		1:
			_shape([_pp([22, 48, 40, 24, 62, 24, 84, 46]), _rr(6, 44, 88, 28, 13)], color)
			_fill(_pp([34, 46, 44, 29, 60, 29, 74, 46]), UiTheme.SKY)
			_fill(_rr(84, 52, 9, 6, 3), UiTheme.ACCENT)
		2:
			_shape([_pp([4, 62, 8, 48, 34, 42, 46, 30, 64, 30, 96, 56, 96, 66, 4, 70]), _rr(6, 6, 6, 40, 2), _rr(2, 26, 22, 8, 3)], color)
			_fill(_pp([46, 42, 50, 34, 62, 34, 74, 46]), UiTheme.SKY)
			_fill(_pp([84, 56, 95, 59, 95, 62, 84, 60]), UiTheme.ACCENT)
		3:
			# Wedge: one sharp slope from tail to nose, small glass bubble.
			_shape([_pp([4, 46, 30, 40, 50, 28, 64, 28, 98, 56, 98, 64, 4, 68])], color)
			_fill(_pp([50, 40, 54, 32, 63, 32, 74, 42]), UiTheme.SKY)
			_fill(_pp([86, 54, 96, 58, 96, 61, 86, 58]), UiTheme.ACCENT)
		4:
			# Grand tourer: long bonnet, cabin set well back.
			_shape([_pp([14, 46, 24, 24, 46, 24, 58, 42]), _rr(3, 42, 94, 28, 11)], color)
			_fill(_pp([22, 44, 29, 28, 41, 28, 50, 44]), UiTheme.SKY)
			_fill(_rr(86, 47, 10, 6, 3), UiTheme.ACCENT)
		6:
			# Tuner: small and low with a tall rear wing.
			_shape([_pp([26, 46, 36, 28, 60, 28, 76, 46]), _rr(6, 44, 88, 26, 10), _rr(4, 22, 18, 6, 2), _rr(9, 26, 4, 20, 1)], color)
			_fill(_pp([35, 45, 41, 32, 58, 32, 68, 45]), UiTheme.SKY)
			_fill(_pp([84, 50, 95, 52, 95, 56, 84, 55]), UiTheme.ACCENT)
		7:
			# Electric saloon: one smooth curve, a light bar on the nose.
			_shape([_pp([4, 60, 6, 48, 24, 40, 38, 24, 66, 24, 84, 40, 96, 50, 96, 66, 4, 70])], color)
			_fill(_pp([36, 40, 42, 29, 63, 29, 76, 40]), UiTheme.SKY)
			_fill(_rr(84, 50, 12, 4, 2), UiTheme.ACCENT)
		8:
			# 4x4: tall and square, a roof rack and a spare wheel.
			_shape([_rr(6, 14, 70, 6, 2), _pp([14, 40, 18, 20, 70, 20, 74, 40]), _rr(4, 36, 92, 30, 4)], color)
			_fill(_pp([22, 38, 25, 25, 42, 25, 42, 38]), UiTheme.SKY)
			_fill(_pp([48, 38, 48, 25, 66, 25, 68, 38]), UiTheme.SKY)
			_shape([_rr(0, 38, 7, 22, 3)], _WHEEL)
			_fill(_rr(88, 42, 8, 8, 4), UiTheme.ACCENT)
		9:
			# Rally car: a short hatch on raised springs, mud flaps and a roof scoop.
			_shape([_pp([20, 40, 30, 18, 66, 18, 80, 40]), _rr(4, 36, 92, 28, 8), _rr(40, 12, 14, 7, 2)], color)
			_fill(_pp([28, 38, 35, 23, 50, 23, 50, 38]), UiTheme.SKY)
			_fill(_pp([55, 38, 55, 23, 64, 23, 72, 38]), UiTheme.SKY)
			_fill(_rr(10, 46, 80, 6, 2), Color.WHITE)
			_fill(_rr(86, 42, 10, 6, 3), UiTheme.ACCENT)
		_:
			# Muscle car: boxy, tall, with a scoop on the bonnet.
			_shape([_pp([24, 42, 32, 20, 62, 20, 70, 42]), _rr(3, 38, 94, 32, 5), _rr(74, 31, 14, 9, 2)], color)
			_fill(_pp([31, 40, 37, 25, 48, 25, 48, 40]), UiTheme.SKY)
			_fill(_pp([53, 40, 53, 25, 60, 25, 65, 40]), UiTheme.SKY)
			_fill(_rr(86, 44, 10, 7, 2), UiTheme.ACCENT)
	for x in [26.0, 74.0]:
		_shape([_circle_pts(x, 74, 13)], _WHEEL)
		_fill(_circle_pts(x, 74, 5), UiTheme.PAPER)


## Grip: a chunky tyre with tread blocks.
func _draw_grip() -> void:
	_shape([_circle_pts(50, 50, 40)], _WHEEL)
	for k in 10:
		var a := TAU * float(k) / 10.0
		var c := Vector2(50, 50) + Vector2(cos(a), sin(a)) * 34.0
		_fill(_disc(_o + c * _s, 5.0 * _s), color.darkened(0.55))
	_fill(_circle_pts(50, 50, 22), color)
	_fill(_circle_pts(50, 50, 8), outline)


## Acceleration: a lightning bolt.
func _draw_bolt() -> void:
	var col := color if color != Color.WHITE else UiTheme.ACCENT
	_shape([_pp([58, 4, 20, 56, 46, 56, 36, 96, 82, 38, 54, 38, 70, 4])], col)


## Dino Valley: a friendly long-neck dinosaur.
func _draw_dinosaur() -> void:
	var col := color if color != Color.WHITE else Color("6fbf5a")
	_shape([_pp([10, 72, 24, 52, 46, 46, 62, 50, 70, 36, 72, 14, 80, 8, 92, 12, 90, 20, 82, 20, 80, 40, 76, 58, 80, 72, 70, 72, 66, 64, 34, 64, 30, 72, 20, 72, 22, 64])], col)
	_shape([_rr(24, 64, 10, 28, 4), _rr(62, 64, 10, 28, 4)], col.darkened(0.1))
	_fill(_circle_pts(85, 13, 2.5), outline)
	_fill(_pp([40, 50, 46, 42, 52, 50]), col.darkened(0.25))
	_fill(_pp([52, 50, 58, 42, 64, 52]), col.darkened(0.25))


## Underwater: a round fish with a bubble.
func _draw_fish() -> void:
	var col := color if color != Color.WHITE else Color("f29a3f")
	_shape([_ellipse_pts(46, 54, 32, 22, 0, 360, 32), _pp([74, 54, 96, 34, 96, 74])], col)
	_fill(_pp([36, 34, 50, 22, 56, 36]), col.darkened(0.15))
	_fill(_circle_pts(30, 48, 5), Color.WHITE)
	_fill(_circle_pts(29, 48, 2.5), outline)
	_strokes([_arc_pts(52, 54, 12, 100, 260, 10)], col.darkened(0.25), 3)
	_strokes([_circle_pts(20, 18, 6, 16)], Color("8ecae6"), 3, true)


## Dubai: a tall square tower narrowing in even steps.
func _draw_needle_tower() -> void:
	var col := color if color != Color.WHITE else Color("8fb8d8")
	_shape([_rr(28, 70, 44, 26, 1), _rr(32, 48, 36, 24, 1), _rr(36, 28, 28, 22, 1), _rr(40, 12, 20, 18, 1), _rr(47, 2, 6, 12, 1)], col)
	_fill(_rr(28, 69, 44, 3, 1), col.lightened(0.35))
	_fill(_rr(32, 47, 36, 3, 1), col.lightened(0.35))
	_fill(_rr(36, 27, 28, 3, 1), col.lightened(0.35))
	_fill(_rr(0, 92, 100, 6, 2), Color("f0c97a"))


## Agra: a white onion dome with two slim towers.
func _draw_dome() -> void:
	var col := color if color != Color.WHITE else Color("f6f1e6")
	_shape([_rr(8, 30, 8, 64, 3), _rr(84, 30, 8, 64, 3)], col.darkened(0.05))
	_shape([_rr(22, 56, 56, 38, 2), _pp([50, 6, 54, 14, 70, 30, 72, 44, 64, 56, 36, 56, 28, 44, 30, 30, 46, 14])], col)
	_fill(_rr(44, 70, 12, 24, 6), Color("8ecae6"))
	_fill(_rr(0, 92, 100, 6, 2), Color("4fa3e0"))


## Mumbai: a big gateway arch with turrets.
func _draw_gateway() -> void:
	var col := color if color != Color.WHITE else Color("e0c08a")
	_shape([_rr(6, 30, 88, 64, 3), _rr(4, 18, 16, 14, 2), _rr(80, 18, 16, 14, 2), _rr(42, 14, 16, 18, 2)], col)
	var arch := _arc_pts(50, 54, 16, 180, 360, 16)
	arch.append(_o + Vector2(66, 94) * _s)
	arch.append(_o + Vector2(34, 94) * _s)
	_fill(arch, outline)
	_fill(_rr(14, 44, 10, 16, 4), col.darkened(0.25))
	_fill(_rr(76, 44, 10, 16, 4), col.darkened(0.25))


## Rio de Janeiro: a tall rounded granite peak by the sea, a green hill
## beside it and a cable car on the line between their tops.
func _draw_cable_car() -> void:
	_shape([_rr(0, 86, 100, 12, 4)], Color("4fa3e0"))
	_shape([_pp([2, 88, 10, 64, 22, 56, 34, 64, 42, 88])], Color("4f9a4a"))
	var col := color if color != Color.WHITE else Color("b3a596")
	_shape([_pp([44, 88, 46, 52, 52, 26, 62, 14, 74, 14, 84, 26, 90, 52, 92, 88])], col)
	_strokes([_pp([22, 52, 66, 12])], outline, 2)
	_shape([_rr(38, 34, 12, 10, 2)], Color("e8574a"))


## San Francisco: an amber suspension bridge over water, round-topped towers.
func _draw_red_bridge() -> void:
	_shape([_rr(0, 80, 100, 18, 4)], Color("4fa3e0"))
	var col := color if color != Color.WHITE else Color("e3863a")
	_shape([_rr(22, 14, 9, 72, 4), _rr(69, 14, 9, 72, 4), _rr(0, 62, 100, 7, 2), _circle_pts(26.5, 12, 6), _circle_pts(73.5, 12, 6)], col)
	_strokes([_arc_pts(50, 12, 23, 0, 180, 14), _pp([0, 50, 26, 12]), _pp([100, 50, 74, 12])], col, 3)
	_fill(_rr(22, 36, 9, 4, 1), col.darkened(0.3))
	_fill(_rr(69, 36, 9, 4, 1), col.darkened(0.3))


## Monster truck (racers plan, A5): a small high body on two huge wheels.
func _draw_truck() -> void:
	_shape([_pp([30, 34, 36, 16, 62, 16, 70, 34]), _rr(10, 30, 80, 22, 6), _rr(12, 52, 76, 6, 2)], color)
	_fill(_pp([37, 32, 41, 21, 50, 21, 50, 32]), UiTheme.SKY)
	_fill(_pp([55, 32, 55, 21, 60, 21, 64, 32]), UiTheme.SKY)
	_fill(_rr(82, 36, 8, 6, 3), UiTheme.ACCENT)
	for x in [26.0, 74.0]:
		_shape([_circle_pts(x, 72, 21)], _WHEEL)
		for k in 8:
			var a := TAU * float(k) / 8.0
			_fill(_disc(_o + (Vector2(x, 72) + Vector2(cos(a), sin(a)) * 19.0) * _s, 4.0 * _s), _WHEEL.lightened(0.25))
		_fill(_circle_pts(x, 72, 8), UiTheme.PAPER)


## Flying kid: a round helmeted head and a small body under wide glider
## wings, seen from behind.
func _draw_wings() -> void:
	var wing := Color("fff6dc")
	_shape([_pp([50, 44, 4, 38, 2, 46, 50, 58]), _pp([50, 44, 96, 38, 98, 46, 50, 58])], wing)
	_fill(_pp([2, 46, 4, 38, 14, 39, 13, 47]), color)
	_fill(_pp([98, 46, 96, 38, 86, 39, 87, 47]), color)
	_shape([_rr(38, 50, 24, 30, 10), _rr(39, 76, 9, 16, 4), _rr(52, 76, 9, 16, 4)], color)
	_shape([_circle_pts(50, 34, 15)], color)
	_fill(_rr(36, 33, 28, 6, 3), outline)


## Jetpack hero from behind: a helmet, a suit, two silver tanks and two soft
## flames below them.
func _draw_jetpack() -> void:
	var flame := Color("ffb347")
	_shape([_pp([30, 74, 37, 98, 44, 74]), _pp([56, 74, 63, 98, 70, 74])], flame)
	_fill(_pp([33, 74, 37, 88, 41, 74]), Color("fff1c4"))
	_fill(_pp([59, 74, 63, 88, 67, 74]), Color("fff1c4"))
	_shape([_rr(20, 40, 12, 26, 6), _rr(68, 40, 12, 26, 6)], color)
	_shape([_rr(28, 34, 18, 42, 8), _rr(54, 34, 18, 42, 8)], Color("c9ced6"))
	_shape([_circle_pts(50, 20, 16)], color)
	_fill(_rr(42, 38, 16, 30, 3), outline)


## Drive (racers plan, A5): a road running away from the viewer, with a
## dashed white centre line.
func _draw_road() -> void:
	_shape([_pp([34, 10, 66, 10, 98, 94, 2, 94])], Color("5c6170"))
	_fill(_pp([48.6, 16, 51.4, 16, 52, 28, 48, 28]), Color.WHITE)
	_fill(_pp([47.6, 38, 52.4, 38, 53.4, 56, 46.6, 56]), Color.WHITE)
	_fill(_pp([46, 68, 54, 68, 55.6, 90, 44.4, 90]), Color.WHITE)


## The Grown-ups Weather setting: a sun behind a cloud with rain falling
## from it.
func _draw_weather() -> void:
	_shape([_circle_pts(72, 24, 13)], Color("ffd166"))
	var col := color if color != Color.WHITE else Color("e8eef4")
	_shape([_circle_pts(30, 48, 15), _circle_pts(50, 38, 20), _circle_pts(70, 50, 14), _rr(16, 44, 66, 20, 10)], col)
	var drops: Array = []
	for x: float in [30.0, 50.0, 70.0]:
		drops.append(_pp([x, 74, x - 5, 92]))
	_strokes(drops, Color("6fb6e8"), 7)


## Weather on Surprise: a die with a small rain cloud peeking over it, so
## some races rain and some don't.
func _draw_weather_surprise() -> void:
	var cloud := Color("e8eef4")
	_shape([_circle_pts(58, 22, 11), _circle_pts(72, 16, 14), _circle_pts(86, 24, 10), _rr(52, 20, 40, 14, 7)], cloud)
	_strokes([_pp([62, 40, 59, 50]), _pp([76, 40, 73, 50])], Color("6fb6e8"), 6)
	var face := color if color != Color.WHITE else Color("fdfdfd")
	_shape([_rr(10, 40, 54, 54, 12)], face)
	for p: Vector2 in [Vector2(23, 53), Vector2(51, 53), Vector2(37, 67), Vector2(23, 81), Vector2(51, 81)]:
		_fill(_disc(_o + p * _s, 5.5 * _s), outline)


## Fly (racers plan, A5): a puffy white cloud in front of a small sun.
func _draw_cloud() -> void:
	_shape([_circle_pts(74, 28, 14)], Color("ffd166"))
	var col := color
	_shape([_circle_pts(30, 62, 18), _circle_pts(52, 48, 24), _circle_pts(74, 62, 17), _rr(14, 58, 76, 24, 12)], col)
