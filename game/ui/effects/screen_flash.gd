class_name ScreenFlash
extends CanvasLayer
## A soft full-window flash, e.g. at GO. Never a white-out: at most MAX_ALPHA
## of a pale colour, fading out over FADE_SECONDS. Every flash asks
## Feel.request_flash() first, so the three-per-second rule (and the Calm
## screen halving) holds however often flash() is called.

const MAX_ALPHA := 0.35
const FADE_SECONDS := 0.45

## Flashes actually shown (for tests).
var shown := 0

var _rect: ColorRect
var _tween: Tween


func _ready() -> void:
	layer = 4  # above the views and HUDs, below the countdown numbers
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color(1, 1, 1, 0)
	_rect.visible = false
	add_child(_rect)


## Flash `color` at `strength` (0..1). Returns false when the rate limit
## held it back.
func flash(color: Color, strength := 1.0) -> bool:
	var allowed := Feel.request_flash(strength)
	if allowed <= 0.0:
		return false
	shown += 1
	if _tween:
		_tween.kill()
	_rect.visible = true
	_rect.color = Color(color, MAX_ALPHA * allowed)
	_tween = create_tween()
	_tween.tween_property(_rect, "color:a", 0.0, FADE_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_callback(func() -> void: _rect.visible = false)
	return true


## Current flash opacity (for tests).
func get_alpha() -> float:
	return _rect.color.a if _rect.visible else 0.0
