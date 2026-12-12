class_name Canyonback68Model
extends ClosedCarModel
## Canyonback 68 (content plan Part D): an invented muscle car from the
## invented maker Canyonback. Boxy and tall with square shoulders, a scoop on
## the bonnet, a notchback cabin, a wide flat tail and twin round lamps a
## side in a dark nose panel.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.20, 0.42, 0.002, 0.002),
		Vector4(-1.19, 0.42, 0.50, 0.15),
		Vector4(-1.10, 0.43, 0.60, 0.21),
		Vector4(-0.70, 0.44, 0.62, 0.23),
		Vector4(-0.20, 0.45, 0.62, 0.23),
		Vector4(0.40, 0.46, 0.63, 0.23),
		Vector4(0.90, 0.47, 0.63, 0.23),
		Vector4(1.12, 0.47, 0.60, 0.22),
		Vector4(1.17, 0.47, 0.52, 0.19),
		Vector4(1.18, 0.47, 0.002, 0.002),
	], 4.2, 0.28)
	_cabin(b, [
		Vector4(-0.30, 0.66, 0.002, 0.002),
		Vector4(-0.28, 0.66, 0.44, 0.04),
		Vector4(-0.18, 0.67, 0.48, 0.18),
		Vector4(0.10, 0.68, 0.49, 0.26),
		Vector4(0.45, 0.68, 0.48, 0.25),
		Vector4(0.62, 0.67, 0.45, 0.14),
		Vector4(0.70, 0.67, 0.40, 0.03),
		Vector4(0.72, 0.67, 0.002, 0.002),
	], 0.9)
	_arches(b, 0.42, 0.2, 0.07)
	# The bonnet scoop: a raised box with a dark open mouth.
	_slab(b, Vector3(0.0, 0.715, -0.62), Vector3.RIGHT, Vector3.UP, 0.17, 0.05, 0.24, 4.0, Part.PAINT, Color.WHITE)
	_slab(b, Vector3(0.0, 0.72, -0.865), Vector3.RIGHT, Vector3.UP, 0.13, 0.03, 0.01, 4.0, Part.TRIM, TRIM_COLOR)
	# A dark nose panel with twin round lamps each side.
	_slab(b, Vector3(0.0, 0.46, -1.19), Vector3.RIGHT, Vector3.UP, 0.5, 0.1, 0.02, 5.0, Part.TRIM, TRIM_COLOR)
	for side: float in [-1.0, 1.0]:
		for x: float in [0.28, 0.42]:
			_dome(b, Vector3(side * x, 0.47, -1.205), Vector3.FORWARD, 0.055, 0.02, Part.HEADLIGHT, Color.WHITE, 8)
	# A wide tail with long flat lamps and a little lip.
	_lamps(b, 1.17, 0.54, 0.3, 0.2, 0.04, Part.TAILLIGHT, Vector3.BACK)
	_slab(b, Vector3(0.0, 0.71, 1.12), Vector3.RIGHT, Vector3(0.0, 0.7, -0.7).normalized(), 0.55, 0.04, 0.03, 3.0, Part.PAINT, Color.WHITE)
	_bumper(b, -1.21, 0.31, 0.58, 0.05)
	_bumper(b, 1.19, 0.31, 0.58, 0.05)
	_emblem(b, Vector3(0.0, 0.46, -1.215), Vector3.FORWARD, 0.04)
	_exhausts(b)
	return b.commit()
