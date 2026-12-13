class_name TsumujiRModel
extends ClosedCarModel
## Tsumuji R (content plan Part D): a small rear-drive tuner from the invented
## maker Tsumuji. Short and low with a long glass hatch, flared rear arches,
## a ducktail lip on a tall rear wing, slim slanted lamps and a wide air dam.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.14, 0.38, 0.002, 0.002),
		Vector4(-1.12, 0.38, 0.44, 0.10),
		Vector4(-1.02, 0.39, 0.56, 0.15),
		Vector4(-0.70, 0.40, 0.58, 0.18),
		Vector4(-0.20, 0.42, 0.59, 0.20),
		Vector4(0.40, 0.43, 0.63, 0.21),
		Vector4(0.85, 0.44, 0.64, 0.21),
		Vector4(1.06, 0.45, 0.58, 0.18),
		Vector4(1.12, 0.45, 0.46, 0.14),
		Vector4(1.13, 0.45, 0.002, 0.002),
	], 3.0, 0.26)
	_cabin(b, [
		Vector4(-0.36, 0.60, 0.002, 0.002),
		Vector4(-0.33, 0.60, 0.40, 0.04),
		Vector4(-0.18, 0.61, 0.45, 0.17),
		Vector4(0.10, 0.62, 0.46, 0.24),
		Vector4(0.45, 0.62, 0.44, 0.20),
		Vector4(0.80, 0.62, 0.40, 0.09),
		Vector4(0.95, 0.62, 0.34, 0.02),
		Vector4(0.97, 0.62, 0.002, 0.002),
	], 0.82)
	_arches(b, 0.41, 0.2, 0.07)
	# Wide air dam under the nose.
	_slab(b, Vector3(0.0, 0.25, -1.1), Vector3.RIGHT, Vector3(0.0, 0.3, -1.0).normalized(), 0.55, 0.06, 0.05, 4.0, Part.TRIM, TRIM_COLOR)
	# Tall rear wing on two swan-neck struts.
	for x: float in [-0.34, 0.34]:
		var strut := _Loft.new()
		strut.add(Vector3(x, 0.6, 0.98), Vector3.BACK, Vector3.RIGHT, 0.035, 0.02)
		strut.add(Vector3(x, 0.9, 1.04), Vector3.BACK, Vector3.RIGHT, 0.035, 0.02)
		b.loft(strut, 6, 2.0, Part.TRIM, TRIM_COLOR)
	var wing := _Loft.new()
	for s: Vector2 in [Vector2(-0.66, 0.05), Vector2(-0.64, 0.8), Vector2(-0.6, 1.0), Vector2(0.6, 1.0), Vector2(0.64, 0.8), Vector2(0.66, 0.05)]:
		wing.add(Vector3(s.x, 0.93, 1.05), Vector3.UP, Vector3.BACK, 0.03 * s.y, 0.14 * s.y)
	b.loft(wing, 10, 2.4, Part.PAINT, Color.WHITE)
	# Wing end plates.
	for side: float in [-1.0, 1.0]:
		_slab(b, Vector3(side * 0.66, 0.9, 1.05), Vector3.BACK, Vector3.UP, 0.12, 0.08, 0.02, 4.0, Part.TRIM, TRIM_COLOR)
	# Slim slanted head lamps, round twin tail lamps.
	_lamps(b, -1.07, 0.47, 0.36, 0.16, 0.03, Part.HEADLIGHT, Vector3.FORWARD)
	for side: float in [-1.0, 1.0]:
		for x: float in [0.3, 0.46]:
			_dome(b, Vector3(side * x, 0.52, 1.13), Vector3.BACK, 0.06, 0.02, Part.TAILLIGHT, Color.WHITE, 8)
	_bumper(b, 1.15, 0.3, 0.56, 0.05)
	_emblem(b, Vector3(0.0, 0.45, -1.15), Vector3.FORWARD, 0.04)
	_exhausts(b)
	return b.commit()
