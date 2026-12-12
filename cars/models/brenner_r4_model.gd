class_name BrennerR4Model
extends ClosedCarModel
## Brenner R4 (content plan Part D): a compact sports coupe from the invented
## maker Brenner. Short and rounded, with muscular wheel arches, a fastback
## glass cabin, a little ducktail lip and a mouth-like intake.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.15, 0.38, 0.002, 0.002),
		Vector4(-1.13, 0.38, 0.30, 0.10),
		Vector4(-1.06, 0.39, 0.50, 0.16),
		Vector4(-0.85, 0.40, 0.56, 0.19),
		Vector4(-0.40, 0.42, 0.57, 0.21),
		Vector4(0.20, 0.43, 0.60, 0.22),
		Vector4(0.70, 0.44, 0.60, 0.22),
		Vector4(1.00, 0.45, 0.56, 0.20),
		Vector4(1.10, 0.46, 0.46, 0.16),
		Vector4(1.15, 0.46, 0.30, 0.10),
		Vector4(1.17, 0.46, 0.002, 0.002),
	], 2.6, 0.27)
	_cabin(b, [
		Vector4(-0.42, 0.60, 0.002, 0.002),
		Vector4(-0.40, 0.60, 0.38, 0.04),
		Vector4(-0.30, 0.61, 0.44, 0.16),
		Vector4(-0.05, 0.62, 0.46, 0.27),
		Vector4(0.25, 0.62, 0.45, 0.26),
		Vector4(0.55, 0.60, 0.42, 0.17),
		Vector4(0.85, 0.56, 0.36, 0.06),
		Vector4(0.88, 0.56, 0.002, 0.002),
	], 0.85)
	_arches(b, 0.41, 0.19, 0.07)
	# Ducktail lip across the tail.
	var lip_up := Vector3(0.0, 0.8, -0.6).normalized()
	_slab(b, Vector3(0.0, 0.67, 1.06), Vector3.RIGHT, lip_up, 0.46, 0.06, 0.04, 3.0, Part.PAINT, Color.WHITE)
	# A wide rounded intake under the nose.
	_slab(b, Vector3(0.0, 0.33, -1.1), Vector3.RIGHT, Vector3.UP, 0.27, 0.055, 0.03, 3.0, Part.TRIM, TRIM_COLOR)
	_lamps(b, -1.09, 0.47, 0.36, 0.12, 0.045, Part.HEADLIGHT, Vector3.FORWARD)
	_lamps(b, 1.14, 0.54, 0.34, 0.13, 0.045, Part.TAILLIGHT, Vector3.BACK)
	_bumper(b, 1.16, 0.3, 0.44, 0.055)
	_emblem(b, Vector3(0.0, 0.5, -1.115), Vector3.FORWARD, 0.045)
	_exhausts(b)
	return b.commit()
