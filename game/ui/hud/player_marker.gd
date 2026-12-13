class_name PlayerMarker
extends Node3D
## A floating "P1" / "P2" badge with a down arrow above a player's car, in the
## player's colour, so each player can find the other car in their view and
## their own car when it is far away (finish orbit, a long reset). It is a
## billboard of fixed screen size drawn without depth test, so it shows
## through hills and walls. Purely visual: it follows the car's visual body.
##
## Two copies on separate render layers, sorted per view by camera cull masks
## (view_mask()): the "others" copy shows in every view except the player's
## own; the "own" copy shows only in the player's own view, and only beyond
## OWN_NEAR metres, so it never covers the car in its own chase view.

## Metres above the car body for the arrow tip.
const HEIGHT := 1.6
## The own copy hides closer than this (the chase camera sits 5.5 to 8 m
## back, the finish orbit 7 m)...
const OWN_NEAR := 16.0
## ...fading in over this many metres.
const FADE := 3.0
## Screen size: fraction of the view height per texture pixel.
const PIXEL_SIZE := 0.0009
## Render layers (1-based, as in the editor): others copy of player i on
## OTHERS_LAYER + i, own copy on OWN_LAYER + i. Nothing else uses 17 to 20.
const OTHERS_LAYER := 19
const OWN_LAYER := 17
const MAX_PLAYERS := 2

var car: Car
var slot := 0


## A marker for player `p_slot` following `p_car`; add it anywhere in the
## car's world (main.gd adds it under the car).
static func make(p_car: Car, p_slot: int) -> PlayerMarker:
	var m := PlayerMarker.new()
	m.name = "PlayerMarker"
	m.car = p_car
	m.slot = p_slot
	return m


## The cull mask for player `p_slot`'s camera: everything in `base` except
## their own "others" copy and the other players' "own" copies.
static func view_mask(p_slot: int, base: int) -> int:
	var mask := base
	for i in MAX_PLAYERS:
		if i == p_slot:
			mask &= ~(1 << (OTHERS_LAYER - 1 + i))
		else:
			mask &= ~(1 << (OWN_LAYER - 1 + i))
	return mask


func _ready() -> void:
	top_level = true
	var color := UiTheme.PLAYER_COLORS[clampi(slot, 0, UiTheme.PLAYER_COLORS.size() - 1)]
	var texture := _badge_texture(color)
	_add_copy("Others", texture, OTHERS_LAYER + slot, 0.0)
	_add_copy("Own", texture, OWN_LAYER + slot, OWN_NEAR)
	_follow()


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if car == null or not is_instance_valid(car) or car.body == null:
		visible = false
		return
	visible = true
	global_position = car.body.global_position + Vector3.UP * HEIGHT


## One badge and label on render layer `layer`, hidden nearer than `near`.
func _add_copy(copy_name: String, texture: Texture2D, layer: int, near: float) -> void:
	var badge := Sprite3D.new()
	badge.name = copy_name + "Badge"
	badge.texture = texture
	_setup(badge, layer, near)
	badge.render_priority = 10
	# Tip of the arrow at the node's origin.
	badge.offset = Vector2(0, texture.get_height() / 2.0)
	add_child(badge)

	var label := Label3D.new()
	label.name = copy_name + "Label"
	label.text = "P%d" % (slot + 1)
	label.font = UiTheme.display_font()
	label.font_size = 72
	label.outline_size = 18
	label.modulate = Color.WHITE
	label.outline_modulate = UiTheme.INK
	_setup(label, layer, near)
	label.render_priority = 12
	label.outline_render_priority = 11
	label.offset = Vector2(0, texture.get_height() - BADGE_H / 2.0 + 2.0)
	add_child(label)


func _setup(v: GeometryInstance3D, layer: int, near: float) -> void:
	v.layers = 1 << (layer - 1)
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if near > 0.0:
		v.visibility_range_begin = near
		v.visibility_range_begin_margin = FADE
		v.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	v.set(&"billboard", BaseMaterial3D.BILLBOARD_ENABLED)
	v.set(&"no_depth_test", true)
	v.set(&"fixed_size", true)
	v.set(&"pixel_size", PIXEL_SIZE)
	v.set(&"shaded", false)
	v.set(&"double_sided", true)


const BADGE_W := 150
const BADGE_H := 104
const ARROW_H := 40
const EDGE := 7


## A rounded badge in `color` with a white rim, and a down arrow under it.
static func _badge_texture(color: Color) -> ImageTexture:
	var w := BADGE_W
	var h := BADGE_H + ARROW_H
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var radius := 30.0
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float
			if y < BADGE_H:
				# Signed distance to the rounded rectangle.
				var q := Vector2(absf(p.x - w / 2.0) - (w / 2.0 - radius), absf(p.y - BADGE_H / 2.0) - (BADGE_H / 2.0 - radius))
				d = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius
			else:
				d = 1e9
			# Arrow: a triangle under the badge, tip at the bottom centre.
			var t := (p.y - (BADGE_H - EDGE)) / float(ARROW_H + EDGE)
			if t >= 0.0 and t <= 1.0:
				var half := (1.0 - t) * 34.0
				d = minf(d, absf(p.x - w / 2.0) - half)
			if d <= -EDGE:
				image.set_pixel(x, y, color)
			elif d <= -EDGE + 1.0:
				image.set_pixel(x, y, color.lerp(Color.WHITE, d + EDGE))
			elif d <= 0.0:
				image.set_pixel(x, y, Color.WHITE)
			elif d <= 1.0:
				image.set_pixel(x, y, Color(1, 1, 1, 1.0 - d))
	return ImageTexture.create_from_image(image)
