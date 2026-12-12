class_name FalcettaVModel
extends ClosedCarModel
## Falcetta V (content plan Part D): a wedge-shaped supercar from the invented
## maker Falcetta. One long slope from a knife-edge nose to a high square
## tail, a small glass cabin far forward, slatted side intakes, slim lamps
## and a flat spoiler across the tail.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.26, 0.30, 0.002, 0.002),
		Vector4(-1.24, 0.30, 0.40, 0.05),
		Vector4(-1.05, 0.32, 0.56, 0.09),
		Vector4(-0.70, 0.35, 0.60, 0.13),
		Vector4(-0.25, 0.39, 0.62, 0.17),
		Vector4(0.25, 0.43, 0.63, 0.21),
		Vector4(0.75, 0.46, 0.63, 0.23),
		Vector4(1.08, 0.47, 0.60, 0.23),
		Vector4(1.16, 0.47, 0.52, 0.21),
		Vector4(1.18, 0.47, 0.002, 0.002),
	], 3.4, 0.25)
	_cabin(b, [
		Vector4(-0.62, 0.50, 0.002, 0.002),
		Vector4(-0.58, 0.51, 0.30, 0.04),
		Vector4(-0.40, 0.54, 0.38, 0.14),
		Vector4(-0.10, 0.58, 0.40, 0.20),
		Vector4(0.25, 0.62, 0.38, 0.18),
		Vector4(0.50, 0.64, 0.32, 0.10),
		Vector4(0.62, 0.65, 0.20, 0.03),
		Vector4(0.64, 0.65, 0.002, 0.002),
	], 0.76)
	_arches(b, 0.39, 0.17, 0.05)
	# Slatted intakes behind the doors, three slats a side.
	for side: float in [-1.0, 1.0]:
		for k in 3:
			_slab(b, Vector3(side * 0.635, 0.40 + k * 0.05, 0.42), Vector3.BACK, Vector3.UP, 0.2, 0.012, 0.03, 4.0, Part.TRIM, TRIM_COLOR)
	# A flat spoiler across the tail on two short fins.
	for x: float in [-0.45, 0.45]:
		_slab(b, Vector3(x, 0.74, 1.05), Vector3.BACK, Vector3.UP, 0.08, 0.06, 0.025, 3.0, Part.PAINT, Color.WHITE)
	_slab(b, Vector3(0.0, 0.81, 1.07), Vector3.RIGHT, Vector3(0.0, 0.2, 1.0).normalized(), 0.62, 0.1, 0.03, 4.0, Part.PAINT, Color.WHITE)
	# Slim lamps: a thin strip each side at the nose, a full-width tail bar.
	_lamps(b, -1.12, 0.34, 0.38, 0.14, 0.022, Part.HEADLIGHT, Vector3.FORWARD)
	_slab(b, Vector3(0.0, 0.56, 1.185), Vector3.RIGHT, Vector3.UP, 0.5, 0.035, 0.04, 4.0, Part.TAILLIGHT, Color.WHITE)
	_slab(b, Vector3(0.0, 0.3, 1.15), Vector3.RIGHT, Vector3.UP, 0.5, 0.06, 0.03, 4.0, Part.TRIM, TRIM_COLOR)
	_emblem(b, Vector3(0.0, 0.34, -1.2), Vector3(0.0, 0.25, -1.0).normalized(), 0.04)
	_exhausts(b)
	return b.commit()
