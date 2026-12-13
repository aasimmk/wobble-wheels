class_name KiteKidModel
extends CharacterModel
## Kite Kid (racers plan, Part B and phase 3): a flying kid riding a giant
## diamond kite like a surfboard, feet staggered front and back, arms out to
## the sides for balance. The kite is panelled in suit paint and white, with
## charcoal spars and a tail of three bows. It stays level under the feet and
## carves into turns like a board. Smooth and forgiving, drifts easily.

## How far the board banks into a full turn (deg).
const CARVE := 14.0
## Kite outline in pose space, under the feet: nose, widest point, tail (z)
## and half width.
const KITE_NOSE := -0.98
const KITE_WIDE := -0.1
const KITE_TAIL := 0.78
const KITE_HALF_WIDTH := 0.6
## Height of the kite's top face below the hip, in pose space.
const KITE_Y := -0.47


func _init() -> void:
	lean_degrees = 8.0
	head_lift = 0.9
	arm_rest = Vector3(-8.0, 0.0, 62.0)
	leg_rest = 0.0
	default_skin = 1
	effect_anchor = Vector3(0.0, 0.08, 0.1)
	super()


func _build_core() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_torso(b)
	# A small charcoal bum bag on the back, so the back view is not bare.
	_blob(b, Vector3(0.0, 0.08, 0.17), Vector3(0.12, 0.07, 0.06), Part.TRIM, TRIM_COLOR, 10, 5)
	return b.commit()


func _build_head() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_helmet(b, Part.SUIT)
	_goggles(b, 0.3, 0.062)
	_smile(b)
	return b.commit()


## A surfer's stance: front foot forward, back foot behind, knees soft.
func _build_legs() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 0.13, -0.38, side * 0.17)
		_capsule(b, Vector3(side * 0.1, 0.0, side * 0.03), foot, 0.09, 0.075, Part.SUIT, Color.WHITE, 8)
		_blob(b, foot + Vector3(0.0, -0.05, -0.02), Vector3(0.085, 0.06, 0.13), _kit_part(), _kit_color(), 8, 5)
	return b.commit()


func _rig_origin() -> Vector3:
	return Vector3(0.0, KITE_Y, 0.0)


## The kite: a flat diamond in four panels (suit paint and white, opposite
## corners alike), a cross of charcoal spars on top and a string of bows
## trailing from the tail.
func _build_rig() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	var kite := ToyCarModel._Loft.new()
	for z: float in [KITE_NOSE, (KITE_NOSE + KITE_WIDE) * 0.5, KITE_WIDE, (KITE_WIDE + KITE_TAIL) * 0.5, KITE_TAIL]:
		var w := _kite_half_width(z)
		kite.add(Vector3(0.0, -0.02, z), Vector3.RIGHT, Vector3.UP, maxf(w, 0.002), 0.02 if w > 0.01 else 0.002)
	b.loft(kite, 10, 3.0, Part.SUIT, WHITE, func(c: Vector3) -> int:
		return Part.SUIT if (c.x > 0.0) == (c.z < KITE_WIDE) else Part.ACCENT)
	_capsule(b, Vector3(0.0, 0.005, KITE_NOSE + 0.06), Vector3(0.0, 0.005, KITE_TAIL - 0.06), 0.018, 0.018, Part.TRIM, TRIM_COLOR, 5)
	_capsule(b, Vector3(-KITE_HALF_WIDTH + 0.06, 0.005, KITE_WIDE), Vector3(KITE_HALF_WIDTH - 0.06, 0.005, KITE_WIDE), 0.018, 0.018, Part.TRIM, TRIM_COLOR, 5)
	# The tail: a string with three bows, rising a little behind the kite.
	_capsule(b, Vector3(0.0, -0.01, KITE_TAIL), Vector3(0.0, 0.06, KITE_TAIL + 0.62), 0.01, 0.01, Part.TRIM, TRIM_COLOR, 4)
	for i in 3:
		var t := 0.3 + 0.33 * float(i)
		var at := Vector3(0.0, -0.01 + 0.07 * t, KITE_TAIL + 0.62 * t)
		var bow := Part.ACCENT if i % 2 == 0 else Part.SUIT
		for side: float in [-1.0, 1.0]:
			_blob(b, at + Vector3(side * 0.05, 0.0, 0.0), Vector3(0.05, 0.016, 0.035), bow, WHITE, 6, 4)
	return b.commit()


## The board stays level under the feet, whatever the body's lean, and
## carves into the turn.
func _animate_rig(_delta: float) -> void:
	_rig.rotation = Vector3(-_pose.rotation.x, 0.0, -_steer * deg_to_rad(CARVE) * (1.0 - _cheer))


func _kite_half_width(z: float) -> float:
	if z <= KITE_WIDE:
		return KITE_HALF_WIDTH * (z - KITE_NOSE) / (KITE_WIDE - KITE_NOSE)
	return KITE_HALF_WIDTH * (KITE_TAIL - z) / (KITE_TAIL - KITE_WIDE)
