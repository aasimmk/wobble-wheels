class_name Lumiere12Model
extends ClosedCarModel
## Lumière 12 (content plan Part D): an ultra-fast hypercar from the invented
## maker Lumière. Very low and wide, with a glass bubble canopy, a dorsal fin,
## side-pod intakes, light-strip lamps and a big rear wing.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.25, 0.33, 0.002, 0.002),
		Vector4(-1.22, 0.33, 0.32, 0.06),
		Vector4(-1.10, 0.34, 0.52, 0.11),
		Vector4(-0.85, 0.36, 0.60, 0.15),
		Vector4(-0.40, 0.39, 0.62, 0.19),
		Vector4(0.10, 0.42, 0.64, 0.22),
		Vector4(0.60, 0.43, 0.64, 0.22),
		Vector4(0.95, 0.43, 0.60, 0.20),
		Vector4(1.12, 0.42, 0.50, 0.15),
		Vector4(1.18, 0.42, 0.34, 0.10),
		Vector4(1.20, 0.42, 0.002, 0.002),
	], 2.4, 0.24)
	_cabin(b, [
		Vector4(-0.55, 0.52, 0.002, 0.002),
		Vector4(-0.50, 0.53, 0.22, 0.06),
		Vector4(-0.30, 0.55, 0.33, 0.17),
		Vector4(0.00, 0.56, 0.36, 0.23),
		Vector4(0.30, 0.56, 0.34, 0.21),
		Vector4(0.55, 0.55, 0.28, 0.13),
		Vector4(0.70, 0.54, 0.18, 0.05),
		Vector4(0.74, 0.54, 0.002, 0.002),
	], 0.77)
	_arches(b, 0.40, 0.18, 0.05)
	# Dorsal fin from the canopy to the tail.
	var fin := _Loft.new()
	for s: Vector4 in [Vector4(0.55, 0.62, 0.02, 0.002), Vector4(0.62, 0.64, 0.025, 0.06), Vector4(1.0, 0.66, 0.025, 0.09),
			Vector4(1.12, 0.64, 0.02, 0.06), Vector4(1.14, 0.64, 0.002, 0.002)]:
		fin.add(Vector3(0.0, s.y, s.x), Vector3.RIGHT, Vector3.UP, s.z, s.w)
	b.loft(fin, 6, 2.0, Part.PAINT, Color.WHITE)
	# Side-pod intakes.
	for side: float in [-1.0, 1.0]:
		_slab(b, Vector3(side * 0.63, 0.42, 0.15), Vector3.BACK, Vector3.UP, 0.22, 0.08, 0.04, 4.0, Part.TRIM, TRIM_COLOR)
	# Rear wing on two struts.
	for x: float in [-0.32, 0.32]:
		var strut := _Loft.new()
		strut.add(Vector3(x, 0.58, 1.04), Vector3.BACK, Vector3.RIGHT, 0.04, 0.02)
		strut.add(Vector3(x, 0.82, 1.06), Vector3.BACK, Vector3.RIGHT, 0.04, 0.02)
		b.loft(strut, 6, 2.0, Part.TRIM, TRIM_COLOR)
	var wing := _Loft.new()
	for s: Vector2 in [Vector2(-0.7, 0.05), Vector2(-0.68, 0.8), Vector2(-0.64, 1.0), Vector2(0.64, 1.0), Vector2(0.68, 0.8), Vector2(0.7, 0.05)]:
		wing.add(Vector3(s.x, 0.86, 1.07), Vector3.UP, Vector3.BACK, 0.03 * s.y, 0.16 * s.y)
	b.loft(wing, 10, 2.4, Part.PAINT, Color.WHITE)
	# Light strips front and back, and a diffuser under the tail.
	_lamps(b, -1.12, 0.42, 0.36, 0.15, 0.025, Part.HEADLIGHT, Vector3.FORWARD)
	_slab(b, Vector3(0.0, 0.5, 1.185), Vector3.RIGHT, Vector3.UP, 0.42, 0.03, 0.04, 4.0, Part.TAILLIGHT, Color.WHITE)
	_slab(b, Vector3(0.0, 0.27, 1.12), Vector3.RIGHT, Vector3(0.0, 0.6, 0.8).normalized(), 0.45, 0.07, 0.03, 4.0, Part.TRIM, TRIM_COLOR)
	_emblem(b, Vector3(0.0, 0.42, -1.235), Vector3.FORWARD, 0.04)
	_exhausts(b)
	return b.commit()
