class_name BoulderModel
extends TruckModel
## Boulder (racers plan, Part B): a stone-grey monster truck by Trailhead with
## a short square pickup body, a roll cage over the cab and a bash bar at
## each end. Slow at the top, quick off the line, big jumps.


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	# A short, square pickup tub: flat sides, a blunt nose.
	_tub(b, [
		Vector4(-1.12, 0.46, 0.002, 0.002),
		Vector4(-1.1, 0.46, 0.5, 0.17),
		Vector4(-1.02, 0.47, 0.6, 0.24),
		Vector4(-0.5, 0.47, 0.62, 0.25),
		Vector4(0.5, 0.47, 0.62, 0.25),
		Vector4(1.02, 0.47, 0.6, 0.24),
		Vector4(1.1, 0.47, 0.5, 0.17),
		Vector4(1.12, 0.47, 0.002, 0.002),
	], 6.0, 0.3)
	# Cab over the front half, glass all round, painted roof.
	_cabin(b, [
		Vector4(-0.62, 0.7, 0.002, 0.002),
		Vector4(-0.6, 0.7, 0.5, 0.04),
		Vector4(-0.5, 0.71, 0.54, 0.26),
		Vector4(0.1, 0.71, 0.55, 0.32),
		Vector4(0.3, 0.71, 0.54, 0.3),
		Vector4(0.34, 0.71, 0.5, 0.04),
		Vector4(0.35, 0.71, 0.002, 0.002),
	], 0.98)
	_cage(b, -0.45, 0.25, 1.0, 1.22, 0.5)
	# Plain bar nose with round lamps, and a bar of roof lamps on the cage.
	_slab(b, Vector3(0.0, 0.5, -1.12), Vector3.RIGHT, Vector3.UP, 0.36, 0.1, 0.02, 5.0, Part.TRIM, TRIM_COLOR)
	for side: float in [-1.0, 1.0]:
		_dome(b, Vector3(side * 0.46, 0.52, -1.125), Vector3.FORWARD, 0.08, 0.03, Part.HEADLIGHT, Color.WHITE, 10)
	for x: float in [-0.3, -0.1, 0.1, 0.3]:
		_dome(b, Vector3(x, 1.24, -0.47), Vector3.FORWARD, 0.05, 0.02, Part.HEADLIGHT, Color.WHITE, 8)
	_lamps(b, 1.12, 0.52, 0.48, 0.06, 0.08, Part.TAILLIGHT, Vector3.BACK)
	_bash_bar(b, -1.18, 0.3)
	_bash_bar(b, 1.16, 0.3)
	_shocks(b)
	_emblem(b, Vector3(0.0, 0.52, -1.14), Vector3.FORWARD, 0.045)
	_exhausts(b)
	return b.commit()
