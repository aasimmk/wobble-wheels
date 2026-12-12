class_name MudlarkModel
extends ClosedCarModel
## Mudlark (content plan Part D): a chunky 4x4 from the invented off-road
## maker Trailhead. Tall and square with big round arch guards, a high flat
## roof with a rack, chunky bumpers with a skid plate, round lamps in a
## plain bar nose and a spare wheel on the tail.


func _ready() -> void:
	stripes = 0.0
	super()


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.16, 0.55, 0.002, 0.002),
		Vector4(-1.15, 0.55, 0.52, 0.18),
		Vector4(-1.08, 0.56, 0.60, 0.25),
		Vector4(-0.70, 0.57, 0.62, 0.27),
		Vector4(0.00, 0.57, 0.62, 0.27),
		Vector4(0.70, 0.57, 0.62, 0.27),
		Vector4(1.06, 0.57, 0.60, 0.25),
		Vector4(1.12, 0.57, 0.52, 0.18),
		Vector4(1.13, 0.57, 0.002, 0.002),
	], 5.0, 0.36)
	_cabin(b, [
		Vector4(-0.55, 0.82, 0.002, 0.002),
		Vector4(-0.52, 0.82, 0.52, 0.04),
		Vector4(-0.45, 0.83, 0.55, 0.22),
		Vector4(0.10, 0.83, 0.56, 0.32),
		Vector4(0.80, 0.83, 0.56, 0.32),
		Vector4(1.02, 0.83, 0.54, 0.26),
		Vector4(1.08, 0.83, 0.50, 0.04),
		Vector4(1.09, 0.83, 0.002, 0.002),
	], 1.08)
	# Big round arch guards (wider and thicker than a road car's).
	_arches(b, 0.44, 0.24, 0.1)
	# Roof rack: two rails and three cross bars.
	for x: float in [-0.42, 0.42]:
		var rail := _Loft.new()
		rail.add(Vector3(x, 1.2, -0.35), Vector3.RIGHT, Vector3.UP, 0.025, 0.025)
		rail.add(Vector3(x, 1.2, 0.95), Vector3.RIGHT, Vector3.UP, 0.025, 0.025)
		b.loft(rail, 6, 2.0, Part.TRIM, TRIM_COLOR)
	for z: float in [-0.2, 0.3, 0.8]:
		_slab(b, Vector3(0.0, 1.21, z), Vector3.RIGHT, Vector3.BACK, 0.44, 0.02, 0.02, 3.0, Part.TRIM, TRIM_COLOR)
	# A plain bar nose with round lamps either side.
	_slab(b, Vector3(0.0, 0.62, -1.15), Vector3.RIGHT, Vector3.UP, 0.32, 0.1, 0.02, 5.0, Part.TRIM, TRIM_COLOR)
	for side: float in [-1.0, 1.0]:
		_dome(b, Vector3(side * 0.44, 0.63, -1.155), Vector3.FORWARD, 0.08, 0.03, Part.HEADLIGHT, Color.WHITE, 10)
	_lamps(b, 1.13, 0.62, 0.48, 0.06, 0.09, Part.TAILLIGHT, Vector3.BACK)
	# Chunky bumpers and a skid plate under the nose.
	_bumper(b, -1.2, 0.36, 0.64, 0.08)
	_bumper(b, 1.17, 0.36, 0.64, 0.08)
	_slab(b, Vector3(0.0, 0.24, -1.05), Vector3.RIGHT, Vector3(0.0, 0.4, -1.0).normalized(), 0.4, 0.1, 0.03, 4.0, Part.CHROME, CHROME_COLOR)
	# Spare wheel on the tail: a fat dark drum with a chrome cap.
	var spare := _Loft.new()
	for s: Vector2 in [Vector2(1.14, 0.002), Vector2(1.15, 0.2), Vector2(1.16, 0.25), Vector2(1.3, 0.25), Vector2(1.31, 0.2), Vector2(1.32, 0.002)]:
		spare.add(Vector3(0.0, 0.72, s.x), Vector3.RIGHT, Vector3.UP, s.y, s.y)
	b.loft(spare, 14, 2.0, Part.TRIM, TRIM_COLOR)
	_dome(b, Vector3(0.0, 0.72, 1.32), Vector3.BACK, 0.09, 0.02, Part.CHROME, CHROME_COLOR, 8)
	_emblem(b, Vector3(0.0, 0.62, -1.17), Vector3.FORWARD, 0.045)
	_exhausts(b)
	return b.commit()
