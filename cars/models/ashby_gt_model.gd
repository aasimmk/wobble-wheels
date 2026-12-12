class_name AshbyGTModel
extends ClosedCarModel
## Ashby GT (content plan Part D): a long-bonnet grand tourer from the
## invented maker Ashby. A long rounded bonnet, the cabin set well back with
## a sloping fastback, round lamps in the nose, a chrome strip along each
## side and a soft lip at the tail.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.24, 0.40, 0.002, 0.002),
		Vector4(-1.22, 0.40, 0.34, 0.10),
		Vector4(-1.12, 0.41, 0.50, 0.16),
		Vector4(-0.85, 0.43, 0.56, 0.20),
		Vector4(-0.35, 0.44, 0.57, 0.21),
		Vector4(0.20, 0.44, 0.58, 0.21),
		Vector4(0.70, 0.45, 0.59, 0.21),
		Vector4(1.02, 0.45, 0.55, 0.19),
		Vector4(1.14, 0.44, 0.44, 0.15),
		Vector4(1.18, 0.44, 0.002, 0.002),
	], 2.6, 0.29)
	_cabin(b, [
		Vector4(-0.12, 0.62, 0.002, 0.002),
		Vector4(-0.10, 0.62, 0.36, 0.04),
		Vector4(0.02, 0.63, 0.42, 0.17),
		Vector4(0.28, 0.64, 0.43, 0.25),
		Vector4(0.55, 0.63, 0.41, 0.22),
		Vector4(0.82, 0.60, 0.36, 0.12),
		Vector4(1.02, 0.56, 0.28, 0.03),
		Vector4(1.04, 0.56, 0.002, 0.002),
	], 0.84)
	_arches(b, 0.40, 0.18, 0.06)
	# A power bulge down the middle of the long bonnet.
	_slab(b, Vector3(0.0, 0.645, -0.6), Vector3.RIGHT, Vector3(0.0, 0.97, 0.25).normalized(), 0.2, 0.42, 0.03, 3.0, Part.PAINT, Color.WHITE)
	# A chrome strip along each side.
	for side: float in [-1.0, 1.0]:
		_slab(b, Vector3(side * 0.585, 0.45, 0.0), Vector3.BACK, Vector3.UP, 0.85, 0.012, 0.02, 4.0, Part.CHROME, CHROME_COLOR)
	# Round lamps in the nose, wide flat tail lamps, a soft lip at the tail.
	for side: float in [-1.0, 1.0]:
		_dome(b, Vector3(side * 0.34, 0.47, -1.13), Vector3(side * 0.25, 0.0, -1.0).normalized(), 0.085, 0.03, Part.HEADLIGHT, Color.WHITE, 10)
	_lamps(b, 1.155, 0.5, 0.34, 0.14, 0.035, Part.TAILLIGHT, Vector3.BACK)
	_slab(b, Vector3(0.0, 0.62, 1.1), Vector3.RIGHT, Vector3(0.0, 0.85, -0.5).normalized(), 0.42, 0.05, 0.03, 3.0, Part.PAINT, Color.WHITE)
	# A wide oval mouth under the nose.
	_slab(b, Vector3(0.0, 0.34, -1.2), Vector3.RIGHT, Vector3.UP, 0.24, 0.05, 0.03, 3.0, Part.TRIM, TRIM_COLOR)
	_bumper(b, 1.17, 0.3, 0.44, 0.05)
	_emblem(b, Vector3(0.0, 0.5, -1.215), Vector3.FORWARD, 0.045)
	_exhausts(b)
	return b.commit()
