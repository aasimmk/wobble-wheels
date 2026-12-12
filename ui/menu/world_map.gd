class_name WorldMap
extends Control
## A flat cartoon world map for the City Tour pins: rounded sea, soft green
## continents and a few dotted lines of latitude. Coordinates are fractions
## of the map (0..1 across, 0..1 down), the same as WorldTheme.map_position.
## Shapes are loose and friendly, not a geography lesson.

const SEA := Color("8ecae6")
const SEA_LINE := Color("b8e0f0")
const LAND := Color("a7d98c")
const LAND_EDGE := Color("6fae5c")

## Continent outlines in map fractions.
const CONTINENTS: Array = [
	# North America
	[Vector2(0.05, 0.18), Vector2(0.14, 0.1), Vector2(0.27, 0.09), Vector2(0.33, 0.16), Vector2(0.29, 0.26),
		Vector2(0.27, 0.36), Vector2(0.22, 0.44), Vector2(0.2, 0.5), Vector2(0.16, 0.44), Vector2(0.11, 0.36),
		Vector2(0.08, 0.27)],
	# South America
	[Vector2(0.24, 0.53), Vector2(0.31, 0.55), Vector2(0.35, 0.62), Vector2(0.32, 0.74), Vector2(0.28, 0.86),
		Vector2(0.26, 0.9), Vector2(0.24, 0.78), Vector2(0.22, 0.63)],
	# Europe
	[Vector2(0.45, 0.17), Vector2(0.52, 0.12), Vector2(0.58, 0.15), Vector2(0.57, 0.24), Vector2(0.53, 0.3),
		Vector2(0.48, 0.33), Vector2(0.45, 0.29), Vector2(0.47, 0.23)],
	# Africa
	[Vector2(0.45, 0.38), Vector2(0.53, 0.36), Vector2(0.6, 0.42), Vector2(0.62, 0.52), Vector2(0.58, 0.66),
		Vector2(0.54, 0.76), Vector2(0.51, 0.72), Vector2(0.49, 0.58), Vector2(0.44, 0.5)],
	# Asia
	[Vector2(0.58, 0.12), Vector2(0.7, 0.08), Vector2(0.86, 0.11), Vector2(0.94, 0.2), Vector2(0.88, 0.3),
		Vector2(0.82, 0.4), Vector2(0.74, 0.47), Vector2(0.68, 0.44), Vector2(0.64, 0.38), Vector2(0.6, 0.3),
		Vector2(0.58, 0.22)],
	# Australia
	[Vector2(0.8, 0.64), Vector2(0.88, 0.62), Vector2(0.92, 0.7), Vector2(0.88, 0.78), Vector2(0.81, 0.76),
		Vector2(0.78, 0.7)],
]


## City dots (map fractions) with a stem up to their pin tile.
var spots := PackedVector2Array():
	set(value):
		spots = value
		queue_redraw()
## Bottom middle of each dot's pin tile, in pixels: the stem runs from the
## dot to here (straight up unless the tile was moved aside).
var anchors := PackedVector2Array():
	set(value):
		anchors = value
		queue_redraw()
## Height of the stem from each dot up to its tile, in pixels.
var stem := 14.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var sea := StyleBoxFlat.new()
	sea.bg_color = SEA
	sea.set_corner_radius_all(36)
	sea.border_color = SEA.darkened(0.25)
	sea.set_border_width_all(6)
	sea.anti_aliasing = true
	draw_style_box(sea, Rect2(Vector2.ZERO, size))
	for k in 3:
		var y := size.y * (0.3 + 0.2 * k)
		var x := 30.0
		while x < size.x - 30.0:
			draw_line(Vector2(x, y), Vector2(x + 14.0, y), SEA_LINE, 3.0, true)
			x += 30.0
	for outline: Array in CONTINENTS:
		var pts := PackedVector2Array()
		for p: Vector2 in outline:
			pts.append(p * size)
		draw_colored_polygon(pts, LAND)
		var edge := pts.duplicate()
		edge.append(pts[0])
		draw_polyline(edge, LAND_EDGE, 5.0, true)
	for i in spots.size():
		var p := spots[i] * size
		var tip := anchors[i] + Vector2(0, 4.0) if i < anchors.size() else p - Vector2(0, stem + 4.0)
		draw_line(p, tip, UiTheme.INK, 6.0, true)
		draw_circle(p, 10.0, UiTheme.INK)
		draw_circle(p, 6.5, UiTheme.PLAYER_COLORS[0])
