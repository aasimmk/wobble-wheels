class_name TumbledownModel
extends TruckModel
## Tumbledown (arena plan, A6): a Trailhead monster truck with a round barrel
## body like a tumble drum lying across the wheels, a little bubble window on
## top and a band of trim round its middle. The lightest truck: it floats
## furthest off a jump and steers quickest, with the least grip.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	# The barrel: round in every section, fattest in the middle.
	_tub(b, [
		Vector4(-1.08, 0.58, 0.002, 0.002),
		Vector4(-1.06, 0.58, 0.3, 0.22),
		Vector4(-0.9, 0.58, 0.5, 0.36),
		Vector4(-0.45, 0.58, 0.62, 0.44),
		Vector4(0.0, 0.58, 0.64, 0.46),
		Vector4(0.45, 0.58, 0.62, 0.44),
		Vector4(0.9, 0.58, 0.5, 0.36),
		Vector4(1.06, 0.58, 0.3, 0.22),
		Vector4(1.08, 0.58, 0.002, 0.002),
	], 2.2, 0.2)
	# A small bubble window on top, toward the front.
	_cabin(b, [
		Vector4(-0.5, 0.92, 0.002, 0.002),
		Vector4(-0.46, 0.92, 0.26, 0.06),
		Vector4(-0.3, 0.93, 0.32, 0.2),
		Vector4(0.05, 0.93, 0.32, 0.22),
		Vector4(0.22, 0.92, 0.26, 0.08),
		Vector4(0.25, 0.92, 0.002, 0.002),
	], 1.12)
	# Two trim hoops round the barrel, like the bands on a drum.
	for z: float in [-0.55, 0.55]:
		var hoop := _Loft.new()
		for k in 13:
			var a := TAU * k / 12.0
			var r := Vector2(0.62 if absf(z) < 0.6 else 0.6, 0.44)
			hoop.add(Vector3(cos(a) * (r.x + 0.02), 0.58 + sin(a) * (r.y + 0.02), z), Vector3.BACK, Vector3(cos(a), sin(a), 0).cross(Vector3.BACK), 0.03, 0.03)
		b.loft(hoop, 6, 2.0, Part.TRIM, TRIM_COLOR)
	for side: float in [-1.0, 1.0]:
		_dome(b, Vector3(side * 0.24, 0.66, -1.06), Vector3.FORWARD, 0.08, 0.04, Part.HEADLIGHT, Color.WHITE, 10)
	_lamps(b, 1.07, 0.62, 0.22, 0.05, 0.06, Part.TAILLIGHT, Vector3.BACK)
	_bash_bar(b, -1.16, 0.3)
	_bash_bar(b, 1.14, 0.3)
	_shocks(b)
	_emblem(b, Vector3(0.0, 0.48, -1.07), Vector3.FORWARD, 0.04)
	_exhausts(b)
	return b.commit()
