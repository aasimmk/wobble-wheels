class_name JetpackHeroModel
extends CharacterModel
## Jetpack heroes of the Jet Squad (racers plan, Part B): a rounded suit, a
## helmet with a visor or goggles and a two-nozzle jetpack with a soft plume.
## Leans into the run with arms swept back and legs trailing, never a
## fist-forward pose (F7). Each hero overrides the head and the pack.


func _init() -> void:
	lean_degrees = 24.0
	head_lift = 0.75
	arm_rest = Vector3(-28.0, 0.0, 14.0)
	leg_rest = -14.0
	has_plume = true
	plume_nozzles = [Vector3(-0.1, -0.03, 0.25), Vector3(0.1, -0.03, 0.25)]
	effect_anchor = Vector3(0.0, 0.08, 0.3)
	super()


func _build_core() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_torso(b)
	_pack(b)
	_straps(b)
	return b.commit()


## The default pack: two round tanks side by side, glowing nozzle mouths.
func _pack(b: ToyCarModel._Builder, tank: int = Part.METAL, tank_color := METAL_COLOR) -> void:
	for side: float in [-1.0, 1.0]:
		_capsule(b, Vector3(side * 0.1, 0.07, 0.25), Vector3(side * 0.1, 0.42, 0.25), 0.088, 0.08, tank, tank_color, 10)
		_capsule(b, Vector3(side * 0.1, 0.0, 0.25), Vector3(side * 0.1, 0.07, 0.25), 0.07, 0.07, Part.TRIM, TRIM_COLOR, 10)
		_dome(b, Vector3(side * 0.1, -0.02, 0.25), Vector3.DOWN, 0.058, 0.01, Part.GLOW, Color.WHITE, 10)


## Two charcoal straps over the shoulders to the chest.
func _straps(b: ToyCarModel._Builder) -> void:
	for side: float in [-1.0, 1.0]:
		_capsule(b, Vector3(side * 0.12, 0.38, 0.17), Vector3(side * 0.12, 0.44, 0.0), 0.026, 0.026, Part.TRIM, TRIM_COLOR, 6)
		_capsule(b, Vector3(side * 0.12, 0.44, 0.0), Vector3(side * 0.12, 0.3, -0.17), 0.026, 0.026, Part.TRIM, TRIM_COLOR, 6)
