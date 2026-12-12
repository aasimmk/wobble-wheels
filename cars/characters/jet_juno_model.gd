class_name JetJunoModel
extends JetpackHeroModel
## Jet Juno (racers plan, Part B): teal suit, a star-shaped visor and a
## silver jetpack. The fastest of the Jet Squad.


func _init() -> void:
	default_skin = 4
	super()


func _build_head() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_helmet(b, Part.SUIT)
	# The star visor: a white rim with dark glass inside, over the eyes.
	var facing := Vector3(0.0, 0.08, -1.0).normalized()
	_star(b, Vector3(0.0, 0.3, -0.255), facing, 0.15, 0.072, 0.02, Part.ACCENT, WHITE)
	_star(b, Vector3(0.0, 0.3, -0.255) + facing * 0.012, facing, 0.125, 0.058, 0.01, Part.VISOR, Color.WHITE)
	return b.commit()
