class_name TrophyBadge
extends Control
## A small trophy on a dark disc ringed in the medal's colour (gold, silver or
## bronze), sitting in the top-right corner of a track tile, world tile or
## city pin to show the best finish kept by Trophies (review G5). Draws
## nothing for place 0, so a tile with no trophy yet looks as before.

## Badge side as a share of the tile's shorter side.
const SHARE := 0.32
const MIN_SIDE := 36.0
const MAX_SIDE := 64.0
## Gap between the badge and the tile's corner, as a share of the badge.
const INSET := 0.12

## 1 gold, 2 silver, 3 bronze; 0 hides the badge.
var place := 0:
	set(value):
		place = clampi(value, 0, UiTheme.MEDALS.size())
		visible = place > 0
		if _icon:
			_icon.color = color()
		queue_redraw()

var _icon: Icon


## Put a badge for `place` in the top-right corner of `tile` and return it.
static func attach(tile: Control, badge_place: int) -> TrophyBadge:
	var badge := TrophyBadge.new()
	badge.name = "TrophyBadge"
	badge.place = badge_place
	var side := clampf(minf(tile.custom_minimum_size.x, tile.custom_minimum_size.y) * SHARE, MIN_SIDE, MAX_SIDE)
	var inset := side * INSET
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.offset_left = -side - inset
	badge.offset_right = -inset
	badge.offset_top = inset
	badge.offset_bottom = side + inset
	# BigButton builds its picture in _ready, after this is added: draw above it.
	badge.z_index = 1
	tile.add_child(badge)
	return badge


## The medal colour for this place (white when there is none).
func color() -> Color:
	return UiTheme.MEDALS[place - 1] if place > 0 else Color.WHITE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = Icon.make(&"trophy", 8.0, color())
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_icon)
	resized.connect(_fit_icon)
	_fit_icon()


func _fit_icon() -> void:
	var pad := minf(size.x, size.y) * 0.2
	_icon.offset_left = pad
	_icon.offset_top = pad
	_icon.offset_right = -pad
	_icon.offset_bottom = -pad
	queue_redraw()


func _draw() -> void:
	if place <= 0:
		return
	var r := minf(size.x, size.y) / 2.0
	var c := size / 2.0
	draw_circle(c + Vector2(0, r * 0.08), r, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_circle(c, r, color(), true, -1.0, true)
	draw_circle(c, r * 0.84, UiTheme.INK, true, -1.0, true)
