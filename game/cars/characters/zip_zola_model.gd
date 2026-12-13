class_name ZipZolaModel
extends JetpackHeroModel
## Zip Zola (racers plan, Part B): yellow suit and a helmet with a white
## zigzag stripe round it, a dark visor band and a charcoal jetpack. Quick
## off the line, short glide.


func _init() -> void:
	default_skin = 1
	pattern_y = 0.42
	super()


func _build_core() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_torso(b)
	_pack(b, Part.TRIM, TRIM_COLOR)
	_straps(b)
	return b.commit()


func _build_head() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_helmet(b, Part.PATTERN)
	# A round dark visor over the eyes, tucked under the helmet's brow.
	_cap(b, Vector3(0.0, HEAD_Y, 0.0), 0.262, Vector3(0.0, sin(deg_to_rad(6.0)), -cos(deg_to_rad(6.0))), 40.0, Part.VISOR, Color.WHITE, 5, 14)
	return b.commit()
