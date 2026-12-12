class_name DotDashModel
extends JetpackHeroModel
## Dot Dash (racers plan, Part B): orange suit, round goggles on a white
## helmet and a backpack-style jetpack. Steady and forgiving.


func _init() -> void:
	default_skin = 3
	super()


func _build_core() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_torso(b)
	# A rounded backpack with a white flap and two short nozzles below it.
	_blob(b, Vector3(0.0, 0.24, 0.25), Vector3(0.2, 0.22, 0.11), Part.TRIM, TRIM_COLOR, 10, 6,
		func(c: Vector3) -> int: return Part.ACCENT if c.y > 0.3 and c.z > 0.27 else Part.TRIM)
	for side: float in [-1.0, 1.0]:
		_capsule(b, Vector3(side * 0.1, 0.0, 0.25), Vector3(side * 0.1, 0.08, 0.25), 0.06, 0.06, Part.METAL, METAL_COLOR, 10)
		_dome(b, Vector3(side * 0.1, -0.02, 0.25), Vector3.DOWN, 0.05, 0.01, Part.GLOW, Color.WHITE, 10)
	_straps(b)
	return b.commit()


func _build_head() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_helmet(b, Part.ACCENT, WHITE)
	_goggles(b, 0.29, 0.07)
	return b.commit()
