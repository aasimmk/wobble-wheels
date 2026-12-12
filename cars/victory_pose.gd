class_name VictoryPose
extends RefCounted
## A short victory pose per racer kind for the finish screen (racers plan,
## phase 3). Procedural: a tween on a `stage` node that holds the model, so
## the model's own transform (scale, hover height) is never touched, plus the
## cheer on character models (upright, both arms up in a V). Visual only.
##
## Car: a hop up onto the back wheels, a squash on landing and a spin.
## Truck: two big bounces on its springs, squashing each time.
## Flyer: arms up, a lift and one slow barrel roll.
## Jetpack hero: arms up, the jets on, a lift and one slow turn.
##
## Every move lasts at most MAX_SECONDS and ends exactly at rest; a character
## keeps its arms up afterwards. Under Calm screen nothing spins, rolls or
## squashes: the racer only rises a little and cheers.

const MAX_SECONDS := 2.0
## Calm screen: the highest any racer rises (m).
const CALM_RISE := 0.15


## Play the pose for `kind` on `stage` (the model's parent). The stage's
## position when called is its rest; rolls and turns happen about it, so a
## character's stage sits at its middle. Returns the tween, already running.
static func play(stage: Node3D, model: Node3D, kind: StringName, calm: bool) -> Tween:
	var rest := stage.position.y
	stage.rotation = Vector3.ZERO
	stage.scale = Vector3.ONE
	var tw := stage.create_tween()
	var cheer := func(amount: float) -> void:
		if is_instance_valid(model) and model.has_method("set_cheer"):
			model.call("set_cheer", amount)
	if model and model.has_method("set_cheer"):
		tw.parallel().tween_method(cheer, 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if calm:
		_rise(tw, stage, rest, CALM_RISE, 0.5, 0.5)
		return _finish(tw, stage, rest)
	match kind:
		RacerKind.TRUCK:
			for height: float in [0.55, 0.3]:
				_rise(tw, stage, rest, height, 0.28, 0.24)
				_squash(tw, stage, 0.2 * height / 0.55 + 0.08)
		RacerKind.FLYER:
			tw.tween_property(stage, "position:y", rest + 0.45, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(stage, "rotation:z", TAU, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(stage, "position:y", rest, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		RacerKind.JETPACK:
			var boost := func(on: bool) -> void:
				if is_instance_valid(model) and model.has_method("set_boosting"):
					model.call("set_boosting", on)
			tw.tween_callback(boost.bind(true))
			tw.tween_property(stage, "position:y", rest + 0.6, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(stage, "rotation:y", TAU, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(stage, "position:y", rest, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(boost.bind(false))
		_:
			# A car: up onto its back wheels, down with a squash, then a spin.
			tw.tween_property(stage, "position:y", rest + 0.3, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(stage, "rotation:x", deg_to_rad(20.0), 0.25)
			tw.tween_property(stage, "position:y", rest, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(stage, "rotation:x", 0.0, 0.22)
			_squash(tw, stage, 0.12)
			tw.tween_property(stage, "rotation:y", TAU, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _finish(tw, stage, rest)


## Up `height` metres from `rest` and back down.
static func _rise(tw: Tween, stage: Node3D, rest: float, height: float, up: float, down: float) -> void:
	tw.tween_property(stage, "position:y", rest + height, up).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(stage, "position:y", rest, down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## A landing squash `amount` deep that springs back to exactly one.
static func _squash(tw: Tween, stage: Node3D, amount: float) -> void:
	tw.tween_property(stage, "scale", Vector3(1.0 + amount * 0.6, 1.0 - amount, 1.0 + amount * 0.6), 0.08)
	tw.tween_property(stage, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Snap to rest at the end, so a spin of TAU reads as zero again.
static func _finish(tw: Tween, stage: Node3D, rest: float) -> Tween:
	tw.tween_callback(func() -> void:
		stage.position = Vector3(0.0, rest, 0.0)
		stage.rotation = Vector3.ZERO
		stage.scale = Vector3.ONE)
	return tw
