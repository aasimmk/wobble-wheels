class_name HudPop
extends RefCounted
## Pop, hop and wiggle for HUD and menu values (game-feel: overshoot for pops).
## All three animate a Control's offset transform (Godot 4.7), which draws the
## control moved, scaled or turned without touching its layout, so a pop
## inside a container never shoves its neighbours. Each kind keeps one tween
## per control: a new pop kills the old one first, and every tween ends by
## setting the exact rest value.

const _META := &"hud_pop_tweens"


## Grow by `amount` (0.5 = 150 %) quickly, then spring back over `time`.
static func pop(c: Control, amount: float = 0.35, time: float = 0.3) -> void:
	var tw := _start(c, &"scale")
	if tw == null:
		return
	c.offset_transform_scale = Vector2.ONE
	tw.tween_property(c, "offset_transform_scale", Vector2(1.0 + amount, 1.0 + amount * 0.8), 0.07) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "offset_transform_scale", Vector2.ONE, time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: c.offset_transform_scale = Vector2.ONE)


## Jump up by `height` pixels and bounce back down.
static func hop(c: Control, height: float = 16.0) -> void:
	var tw := _start(c, &"position")
	if tw == null:
		return
	c.offset_transform_position = Vector2.ZERO
	tw.tween_property(c, "offset_transform_position", Vector2(0, -height), 0.1) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.35) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: c.offset_transform_position = Vector2.ZERO)


## A quick left-right turn of `angle` radians that settles back to straight.
static func wiggle(c: Control, angle: float = 0.12) -> void:
	var tw := _start(c, &"rotation")
	if tw == null:
		return
	c.offset_transform_rotation = 0.0
	for a: float in [angle, -angle * 0.7, angle * 0.35]:
		tw.tween_property(c, "offset_transform_rotation", a, 0.07).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "offset_transform_rotation", 0.0, 0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: c.offset_transform_rotation = 0.0)


## Kill this control's running tween of `kind` and start a fresh one bound
## to the control (so it dies with it). Null when the control is not in the tree.
static func _start(c: Control, kind: StringName) -> Tween:
	if c == null or not c.is_inside_tree():
		return null
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var tweens: Dictionary = c.get_meta(_META, {})
	var old: Tween = tweens.get(kind)
	if old and old.is_valid():
		old.kill()
	var tw := c.create_tween()
	tweens[kind] = tw
	c.set_meta(_META, tweens)
	return tw
