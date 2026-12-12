class_name GumbootModel
extends TruckModel
## Gumboot (arena plan, A6): a Trailhead monster truck shaped like a rain
## boot on its side, a low square toe at the front rising to a tall square
## cab at the back, with a raised air pipe and wide mud flaps. Loves mud: it
## shrugs off more of a mud or sand slowdown than any other truck.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	# The boot: a low toe at the nose, rising toward the tall heel at the tail.
	_tub(b, [
		Vector4(-1.14, 0.42, 0.002, 0.002),
		Vector4(-1.12, 0.42, 0.56, 0.12),
		Vector4(-1.0, 0.43, 0.62, 0.17),
		Vector4(-0.3, 0.45, 0.64, 0.2),
		Vector4(0.3, 0.5, 0.64, 0.26),
		Vector4(1.0, 0.52, 0.62, 0.28),
		Vector4(1.12, 0.52, 0.56, 0.26),
		Vector4(1.14, 0.52, 0.002, 0.002),
	], 7.0, 0.28)
	# The tall square cab over the back half: the boot's shaft.
	_cabin(b, [
		Vector4(-0.1, 0.78, 0.002, 0.002),
		Vector4(-0.08, 0.78, 0.54, 0.05),
		Vector4(0.0, 0.79, 0.57, 0.4),
		Vector4(0.8, 0.79, 0.57, 0.44),
		Vector4(1.0, 0.79, 0.54, 0.4),
		Vector4(1.02, 0.79, 0.002, 0.002),
	], 1.12)
	# A dark sole band across the toe.
	_slab(b, Vector3(0.0, 0.3, -1.13), Vector3.RIGHT, Vector3.UP, 0.5, 0.06, 0.02, 5.0, Part.TRIM, TRIM_COLOR)
	# A raised air pipe up the right-hand side of the cab.
	var pipe := _Loft.new()
	pipe.add(Vector3(0.6, 0.6, -0.05), Vector3.RIGHT, Vector3.BACK, 0.05, 0.05)
	pipe.add(Vector3(0.6, 1.32, -0.05), Vector3.RIGHT, Vector3.BACK, 0.05, 0.05)
	pipe.add(Vector3(0.6, 1.36, -0.12), Vector3.RIGHT, Vector3.UP, 0.06, 0.06)
	b.loft(pipe, 6, 2.0, Part.TRIM, TRIM_COLOR)
	for side: float in [-1.0, 1.0]:
		_dome(b, Vector3(side * 0.42, 0.5, -1.15), Vector3.FORWARD, 0.08, 0.03, Part.HEADLIGHT, Color.WHITE, 10)
		# Wide mud flaps behind the back wheels.
		_slab(b, Vector3(side * TRUCK_WHEEL_X, 0.08, REAR_Z + 0.6), Vector3.RIGHT, Vector3.UP, 0.2, 0.28, 0.03, 6.0, Part.TRIM, TRIM_COLOR)
	_lamps(b, 1.14, 0.56, 0.44, 0.06, 0.07, Part.TAILLIGHT, Vector3.BACK)
	_bash_bar(b, -1.2, 0.28)
	_bash_bar(b, 1.18, 0.3)
	_shocks(b)
	_emblem(b, Vector3(0.0, 0.48, -1.155), Vector3.FORWARD, 0.045)
	_exhausts(b)
	return b.commit()
