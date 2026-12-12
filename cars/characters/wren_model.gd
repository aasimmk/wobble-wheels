class_name WrenModel
extends CharacterModel
## Wren (racers plan, Part B): a flying kid with big glider wings strapped
## to the back, lying along the wings with arms out to the handles. Goggles
## and a round helmet. Best glide, slower to get going.


func _init() -> void:
	lean_degrees = 66.0
	head_lift = 0.85
	arm_rest = Vector3(0.0, 0.0, 78.0)
	leg_rest = -4.0
	wing_flex = 8.0
	default_skin = 2
	effect_anchor = Vector3(0.0, 0.08, 0.1)
	super()


func _build_core() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_torso(b)
	# A harness: a charcoal plate on the back with the wing mount on it.
	_blob(b, Vector3(0.0, 0.26, 0.17), Vector3(0.16, 0.2, 0.05), Part.TRIM, TRIM_COLOR, 10, 6)
	_capsule(b, Vector3(0.0, 0.3, 0.2), Vector3(0.0, 0.3, 0.27), 0.04, 0.04, Part.METAL, METAL_COLOR, 6)
	return b.commit()


func _build_head() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_helmet(b, Part.SUIT)
	_goggles(b, 0.29, 0.068)
	return b.commit()


func _rig_origin() -> Vector3:
	return Vector3(0.0, 0.3, 0.28)


## Wide cream glider wings with suit-coloured tips and a charcoal grip bar
## under each hand.
func _build_rig() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_wing(b, Vector3.ZERO, 1.05, 0.27, 0.035, 0.1, Part.ACCENT, Color("fff6dc"))
	for side: float in [-1.0, 1.0]:
		_capsule(b, Vector3(side * 0.66, -0.05, -0.02), Vector3(side * 0.66, 0.08, -0.02), 0.022, 0.022, Part.TRIM, TRIM_COLOR, 6)
	return b.commit()
