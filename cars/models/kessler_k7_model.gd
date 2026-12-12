class_name SteinhauK7Model
extends ClosedCarModel
## Steinhau K7 (content plan Part D): a big executive saloon from the invented
## maker Steinhau. Three boxes, long and level: a squared tub, a tall glass
## cabin with a flat painted roof, a wide slot grille and slim lamps.


func _init() -> void:
	super()
	stripes = 0.0


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.22, 0.42, 0.002, 0.002),
		Vector4(-1.20, 0.42, 0.36, 0.12),
		Vector4(-1.15, 0.43, 0.52, 0.18),
		Vector4(-1.05, 0.44, 0.57, 0.20),
		Vector4(-0.70, 0.45, 0.58, 0.21),
		Vector4(0.00, 0.46, 0.60, 0.22),
		Vector4(0.70, 0.47, 0.60, 0.22),
		Vector4(1.05, 0.48, 0.57, 0.20),
		Vector4(1.15, 0.48, 0.52, 0.17),
		Vector4(1.20, 0.48, 0.36, 0.11),
		Vector4(1.22, 0.48, 0.002, 0.002),
	], 3.6, 0.3)
	_cabin(b, [
		Vector4(-0.52, 0.62, 0.002, 0.002),
		Vector4(-0.50, 0.62, 0.42, 0.05),
		Vector4(-0.40, 0.64, 0.48, 0.20),
		Vector4(-0.18, 0.66, 0.50, 0.33),
		Vector4(0.32, 0.66, 0.50, 0.33),
		Vector4(0.52, 0.65, 0.48, 0.24),
		Vector4(0.64, 0.63, 0.44, 0.06),
		Vector4(0.66, 0.63, 0.002, 0.002),
	], 0.94)
	_arches(b, 0.4, 0.16, 0.05)
	# A wide, low slot grille with one chrome bar: Steinhau's own face.
	_slab(b, Vector3(0.0, 0.42, -1.205), Vector3.RIGHT, Vector3.UP, 0.34, 0.06, 0.03, 4.0, Part.TRIM, TRIM_COLOR)
	_slab(b, Vector3(0.0, 0.42, -1.222), Vector3.RIGHT, Vector3.UP, 0.32, 0.012, 0.02, 4.0, Part.CHROME, CHROME_COLOR)
	_lamps(b, -1.17, 0.52, 0.40, 0.12, 0.045, Part.HEADLIGHT, Vector3.FORWARD)
	_lamps(b, 1.19, 0.56, 0.38, 0.15, 0.05, Part.TAILLIGHT, Vector3.BACK)
	_bumper(b, -1.2, 0.3, 0.5, 0.06)
	_bumper(b, 1.21, 0.32, 0.5, 0.06)
	_emblem(b, Vector3(0.0, 0.55, -1.2), Vector3.FORWARD, 0.05)
	_exhausts(b)
	return b.commit()
