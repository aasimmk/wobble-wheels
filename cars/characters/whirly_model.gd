class_name WhirlyModel
extends CharacterModel
## Whirly (racers plan, Part B): a flying kid with a propeller backpack, a
## round two-blade rotor turning on a mast overhead. Goggles and a helmet.
## Quick to turn. The rotor turns at most about 1.5 times a second, so it
## never strobes.


func _init() -> void:
	lean_degrees = 14.0
	head_lift = 0.6
	arm_rest = Vector3(-12.0, 0.0, 10.0)
	leg_rest = 12.0
	rotor_spin = 9.0
	default_skin = 0
	super()


func _build_core() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_torso(b)
	# A round backpack with the motor, and the mast up to the rotor.
	_blob(b, Vector3(0.0, 0.24, 0.24), Vector3(0.18, 0.2, 0.1), Part.ACCENT, WHITE, 12, 7,
		func(c: Vector3) -> int: return Part.TRIM if c.y < 0.12 else Part.ACCENT)
	_capsule(b, Vector3(0.0, 0.4, 0.27), Vector3(0.0, 1.0, 0.27), 0.03, 0.03, Part.METAL, METAL_COLOR, 6)
	for side: float in [-1.0, 1.0]:
		_capsule(b, Vector3(side * 0.12, 0.38, 0.17), Vector3(side * 0.12, 0.44, 0.0), 0.026, 0.026, Part.TRIM, TRIM_COLOR, 6)
		_capsule(b, Vector3(side * 0.12, 0.44, 0.0), Vector3(side * 0.12, 0.3, -0.17), 0.026, 0.026, Part.TRIM, TRIM_COLOR, 6)
	return b.commit()


func _build_head() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_helmet(b, Part.SUIT)
	_goggles(b, 0.29, 0.07)
	return b.commit()


func _rig_origin() -> Vector3:
	return Vector3(0.0, 1.02, 0.27)


## The rotor: a charcoal hub and two broad suit-coloured blades.
func _build_rig() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_blob(b, Vector3.ZERO, Vector3(0.07, 0.05, 0.07), Part.TRIM, TRIM_COLOR, 10, 5)
	for side: float in [-1.0, 1.0]:
		var loft := ToyCarModel._Loft.new()
		for s: Vector2 in [Vector2(0.04, 0.05), Vector2(0.3, 0.09), Vector2(0.7, 0.07), Vector2(0.76, 0.002)]:
			loft.add(Vector3(side * s.x, 0.0, 0.0), Vector3.BACK, Vector3.DOWN * side, s.y, 0.014)
		b.loft(loft, 8, 3.0, Part.SUIT, Color.WHITE)
	return b.commit()
