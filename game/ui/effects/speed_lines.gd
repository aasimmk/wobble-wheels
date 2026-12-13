class_name SpeedLines
extends CanvasLayer
## Speed lines at the edges of one player's view (visual polish plan V4):
## they fade in above START_RATIO of top speed and grow stronger while
## boosting. One per player, drawn in that player's region of the window, so
## split-screen halves each get their own. Hidden (no cost) when not shown.
## Scaled by Feel.effects_scale and halved by Calm screen.

const SHADER := preload("res://game/ui/effects/speed_lines.gdshader")
## Lines start at this fraction of top speed.
const START_RATIO := 0.6
## Strength at top speed, and extra while boosting.
const SPEED_STRENGTH := 0.7
const BOOST_STRENGTH := 0.45
## How quickly the lines fade in and out (per second).
const FADE_RATE := 5.0

## Whose speed drives the lines.
var car: Car
## Part of the window this covers (anchors, 0..1), like RaceHud.region.
var region := Rect2(0, 0, 1, 1)
## Current strength, 0..1.
var intensity := 0.0

var _rect: ColorRect
var _material: ShaderMaterial


func _ready() -> void:
	layer = 1  # above the 3D views, below the HUD
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.anchor_left = region.position.x
	_rect.anchor_top = region.position.y
	_rect.anchor_right = region.end.x
	_rect.anchor_bottom = region.end.y
	_rect.visible = false
	add_child(_rect)


func _process(delta: float) -> void:
	var target := 0.0
	if is_instance_valid(car):
		target = clampf((car.get_speed_ratio() - START_RATIO) / (1.0 - START_RATIO), 0.0, 1.0) * SPEED_STRENGTH
		if car.is_boosting():
			target += BOOST_STRENGTH
		target = minf(target, 1.0)
		target *= Feel.effects_scale * Feel.calm_factor()
	intensity = move_toward(intensity, target, FADE_RATE * delta)
	_rect.visible = intensity > 0.001
	if _rect.visible:
		_material.set_shader_parameter(&"intensity", intensity)
		if _rect.size.y > 0.0:
			_material.set_shader_parameter(&"aspect", _rect.size.x / _rect.size.y)
