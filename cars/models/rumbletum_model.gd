class_name RumbletumModel
extends TruckModel
## Rumbletum (racers plan, Part B): a round, bright monster truck by Trailhead
## with a bulging tub, a bubble cab and a smiling nose of plain bars. Even,
## steady and grippy.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	# A round, bulging tub, fattest in the middle.
	_tub(b, [
		Vector4(-1.1, 0.46, 0.002, 0.002),
		Vector4(-1.08, 0.46, 0.36, 0.14),
		Vector4(-0.95, 0.47, 0.55, 0.25),
		Vector4(-0.5, 0.48, 0.66, 0.3),
		Vector4(0.0, 0.48, 0.68, 0.31),
		Vector4(0.5, 0.48, 0.66, 0.3),
		Vector4(0.95, 0.47, 0.55, 0.25),
		Vector4(1.08, 0.46, 0.36, 0.14),
		Vector4(1.1, 0.46, 0.002, 0.002),
	], 2.6, 0.27)
	# A bubble cab, round all over.
	_cabin(b, [
		Vector4(-0.55, 0.74, 0.002, 0.002),
		Vector4(-0.5, 0.74, 0.36, 0.1),
		Vector4(-0.35, 0.75, 0.5, 0.3),
		Vector4(0.0, 0.75, 0.54, 0.38),
		Vector4(0.35, 0.75, 0.5, 0.3),
		Vector4(0.5, 0.74, 0.36, 0.1),
		Vector4(0.55, 0.74, 0.002, 0.002),
	], 1.04)
	# The smile: five plain bars curving up at the ends, under two round lamps.
	for i in 5:
		var u := (i - 2) / 2.0
		var y := 0.42 + 0.06 * u * u
		_slab(b, Vector3(u * 0.3, y, -1.09 + 0.02 * u * u), Vector3.RIGHT, Vector3.UP, 0.05, 0.035, 0.02, 4.0, Part.TRIM, TRIM_COLOR)
	for side: float in [-1.0, 1.0]:
		_dome(b, Vector3(side * 0.3, 0.6, -1.07), Vector3.FORWARD, 0.09, 0.04, Part.HEADLIGHT, Color.WHITE, 12)
	_lamps(b, 1.09, 0.52, 0.4, 0.06, 0.07, Part.TAILLIGHT, Vector3.BACK)
	_bash_bar(b, -1.14, 0.28)
	_bash_bar(b, 1.14, 0.28)
	_shocks(b)
	_exhausts(b)
	return b.commit()
