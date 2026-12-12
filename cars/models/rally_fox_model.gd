class_name RallyFoxModel
extends ClosedCarModel
## Rally Fox (content plan Part D): a rally hatchback from the invented
## off-road maker Trailhead. A short two-box hatch sitting a little high,
## with flared arches, a roof scoop, a bar of four round spot lamps on the
## nose, a small roof wing over the hatch and mud flaps behind each wheel.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.14, 0.46, 0.002, 0.002),
		Vector4(-1.13, 0.46, 0.40, 0.13),
		Vector4(-1.06, 0.47, 0.54, 0.19),
		Vector4(-0.80, 0.48, 0.59, 0.22),
		Vector4(-0.20, 0.49, 0.60, 0.23),
		Vector4(0.50, 0.50, 0.60, 0.23),
		Vector4(0.95, 0.51, 0.58, 0.22),
		Vector4(1.08, 0.51, 0.50, 0.18),
		Vector4(1.10, 0.51, 0.002, 0.002),
	], 3.5, 0.32)
	_cabin(b, [
		Vector4(-0.48, 0.70, 0.002, 0.002),
		Vector4(-0.46, 0.70, 0.46, 0.04),
		Vector4(-0.36, 0.71, 0.50, 0.20),
		Vector4(0.10, 0.72, 0.52, 0.30),
		Vector4(0.80, 0.72, 0.51, 0.29),
		Vector4(1.02, 0.72, 0.49, 0.22),
		Vector4(1.06, 0.72, 0.46, 0.04),
		Vector4(1.07, 0.72, 0.002, 0.002),
	], 1.0)
	# Flared arches, a touch wider than a road car's.
	_arches(b, 0.43, 0.22, 0.09)
	# Roof scoop just behind the windscreen.
	_slab(b, Vector3(0.0, 1.05, -0.08), Vector3.RIGHT, Vector3.UP, 0.12, 0.05, 0.14, 3.0, Part.TRIM, TRIM_COLOR)
	# Roof wing over the hatch.
	var wing_up := Vector3(0.0, 1.0, 0.25).normalized()
	_slab(b, Vector3(0.0, 1.03, 1.02), Vector3.RIGHT, wing_up, 0.48, 0.02, 0.1, 3.0, Part.PAINT, Color.WHITE)
	# A bar of four round spot lamps on the nose.
	_slab(b, Vector3(0.0, 0.64, -1.16), Vector3.RIGHT, Vector3.UP, 0.42, 0.015, 0.02, 3.0, Part.TRIM, TRIM_COLOR)
	for x: float in [-0.33, -0.11, 0.11, 0.33]:
		_dome(b, Vector3(x, 0.64, -1.18), Vector3.FORWARD, 0.07, 0.03, Part.HEADLIGHT, Color.WHITE, 10)
	_lamps(b, -1.1, 0.5, 0.4, 0.1, 0.045, Part.HEADLIGHT, Vector3.FORWARD)
	_lamps(b, 1.09, 0.6, 0.44, 0.08, 0.07, Part.TAILLIGHT, Vector3.BACK)
	# Mud flaps behind each wheel.
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.42, 1.0]:
			_slab(b, Vector3(side * 0.5, 0.2, z), Vector3.RIGHT, Vector3.UP, 0.1, 0.1, 0.01, 3.0, Part.TRIM, TRIM_COLOR)
	_bumper(b, -1.17, 0.32, 0.56, 0.065)
	_bumper(b, 1.12, 0.32, 0.56, 0.065)
	_emblem(b, Vector3(0.0, 0.52, -1.15), Vector3.FORWARD, 0.045)
	_exhausts(b)
	return b.commit()
