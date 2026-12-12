class_name SparkwellOneModel
extends ClosedCarModel
## Sparkwell One (content plan Part D): a smooth electric saloon from the invented
## maker Sparkwell. One long soft curve from nose to tail, a glass roof, no grille
## at all (a smooth closed nose), full-width light bars front and back and
## flush covered wheels. No exhausts: it makes no smoke.


func _ready() -> void:
	stripes = 0.0
	super()


func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	_tub(b, [
		Vector4(-1.22, 0.37, 0.002, 0.002),
		Vector4(-1.20, 0.37, 0.42, 0.12),
		Vector4(-1.08, 0.39, 0.57, 0.18),
		Vector4(-0.70, 0.42, 0.61, 0.22),
		Vector4(-0.10, 0.44, 0.62, 0.23),
		Vector4(0.50, 0.45, 0.62, 0.23),
		Vector4(0.95, 0.46, 0.59, 0.21),
		Vector4(1.15, 0.47, 0.50, 0.17),
		Vector4(1.21, 0.47, 0.30, 0.10),
		Vector4(1.22, 0.47, 0.002, 0.002),
	], 2.2, 0.27)
	_cabin(b, [
		Vector4(-0.55, 0.63, 0.002, 0.002),
		Vector4(-0.50, 0.63, 0.42, 0.04),
		Vector4(-0.25, 0.64, 0.49, 0.18),
		Vector4(0.15, 0.65, 0.50, 0.26),
		Vector4(0.55, 0.65, 0.48, 0.22),
		Vector4(0.88, 0.64, 0.42, 0.11),
		Vector4(1.02, 0.64, 0.34, 0.03),
		Vector4(1.05, 0.64, 0.002, 0.002),
	], 0.95)
	_arches(b, 0.40, 0.21, 0.06)
	# Full-width light bars: a thin glowing line across the nose and the tail.
	_slab(b, Vector3(0.0, 0.5, -1.17), Vector3.RIGHT, Vector3.UP, 0.5, 0.022, 0.04, 6.0, Part.HEADLIGHT, Color.WHITE)
	_slab(b, Vector3(0.0, 0.55, 1.19), Vector3.RIGHT, Vector3.UP, 0.46, 0.025, 0.04, 6.0, Part.TAILLIGHT, Color.WHITE)
	# A soft dark band low on the nose where a grille would be: smooth, closed.
	_slab(b, Vector3(0.0, 0.3, -1.2), Vector3.RIGHT, Vector3.UP, 0.36, 0.05, 0.03, 5.0, Part.TRIM, TRIM_COLOR)
	_slab(b, Vector3(0.0, 0.29, 1.2), Vector3.RIGHT, Vector3.UP, 0.4, 0.05, 0.03, 5.0, Part.TRIM, TRIM_COLOR)
	# The maker's bolt: a small chrome disc with a bar across it.
	_emblem(b, Vector3(0.0, 0.44, -1.225), Vector3.FORWARD, 0.045)
	return b.commit()
