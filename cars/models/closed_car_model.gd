class_name ClosedCarModel
extends ToyCarModel
## Shared pieces for the closed-cabin toy cars of the roster (content plan
## Part D): a glass cabin with a painted roof, round wheel-arch pods, flat
## lamp clusters and bumpers. Each car subclasses this and builds its own
## body in _build_body() from these helpers, keeping ToyCarModel's wheels,
## exhaust flame, contact shadow and body shader, so every car costs the same
## draw calls and keeps the model contract (nose -Z, front_wheels,
## wheel_spinners, origin at ground level).
##
## Shapes are invented: no real grille, badge, light signature or body line.

## Racing stripes along the top of the paint (0 hides them).
var stripes := 1.0


func _ready() -> void:
	_body_material.set_shader_parameter("stripe_amount", stripes)
	super()


## Lofts a body tub nose (-Z) to tail (+Z) from [z, centre y, half width,
## half height] sections. The lower band (below `trim_y`) is dark trim.
func _tub(b: _Builder, sections: Array[Vector4], power: float, trim_y: float) -> void:
	var loft := _Loft.new()
	for s in sections:
		loft.add(Vector3(0.0, s.y, s.x), Vector3.RIGHT, Vector3.UP, s.z, s.w)
	b.loft(loft, 18, power, Part.PAINT, Color.WHITE, func(c: Vector3) -> int:
		return Part.TRIM if c.y < trim_y else Part.PAINT)


## A cabin lofted from [z, base y, half width, height] sections: glass sides
## and screens, with the painted roof above `roof_y`.
func _cabin(b: _Builder, sections: Array[Vector4], roof_y: float) -> void:
	var loft := _Loft.new()
	for s in sections:
		loft.add(Vector3(0.0, s.y, s.x), Vector3.RIGHT, Vector3.UP, s.z, s.w)
	b.loft(loft, 14, 3.2, Part.GLASS, Color.WHITE, func(c: Vector3) -> int:
		return Part.PAINT if c.y > roof_y else Part.GLASS)


## A rounded arch pod over each wheel, `width` half wide, `reach` out from
## the wheel centre, so the wheels read clearly from the chase camera.
func _arches(b: _Builder, reach: float, width: float, thickness: float) -> void:
	for z: float in [FRONT_Z, REAR_Z]:
		for x: float in [-WHEEL_X, WHEEL_X]:
			var loft := _Loft.new()
			var arc := [[8.0, 0.4], [22.0, 0.9], [50.0, 1.0], [90.0, 1.0], [130.0, 1.0], [158.0, 0.9], [172.0, 0.4]]
			for a: Array in arc:
				var angle := deg_to_rad(float(a[0]))
				var k := float(a[1])
				var radial := Vector3(0.0, sin(angle), -cos(angle))
				loft.add(Vector3(x, WHEEL_RADIUS, z) + radial * reach, Vector3.RIGHT, radial, width * k, thickness * k)
			b.loft(loft, 8, 3.0, Part.PAINT, Color.WHITE)


## A dark bumper bar across the car at `z`, `half` wide.
func _bumper(b: _Builder, z: float, y: float, half: float, size: float) -> void:
	var loft := _Loft.new()
	for s: Vector2 in [Vector2(-1.0, 0.05), Vector2(-0.96, 0.8), Vector2(-0.85, 1.0), Vector2(0.85, 1.0), Vector2(0.96, 0.8), Vector2(1.0, 0.05)]:
		loft.add(Vector3(s.x * half, y, z), Vector3.UP, Vector3.BACK, size * s.y, size * s.y)
	b.loft(loft, 8, 2.0, Part.TRIM, TRIM_COLOR)


## A pair of flat lamps (head or tail) facing along `facing` at height `y`,
## `x` either side of the middle, each `hw` by `hh`.
func _lamps(b: _Builder, z: float, y: float, x: float, hw: float, hh: float, part: int, facing: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		_slab(b, Vector3(side * x, y, z), Vector3.RIGHT, Vector3.UP.rotated(Vector3.RIGHT, 0.0), hw, hh, 0.05, 4.0, Part.TRIM, TRIM_COLOR)
		_slab(b, Vector3(side * x, y, z) + facing * 0.02, Vector3.RIGHT, Vector3.UP, hw * 0.82, hh * 0.72, 0.04, 4.0, part, Color.WHITE)


## Twin exhausts at the tail where ToyCarModel draws the boost flame.
func _exhausts(b: _Builder) -> void:
	for x: float in [-0.17, 0.17]:
		var loft := _Loft.new()
		loft.add(Vector3(x, 0.24, 1.0), Vector3.RIGHT, Vector3.UP, 0.055, 0.055)
		loft.add(Vector3(x, 0.24, 1.19), Vector3.RIGHT, Vector3.UP, 0.055, 0.055)
		loft.add(Vector3(x, 0.24, 1.195), Vector3.RIGHT, Vector3.UP, 0.002, 0.002)
		b.loft(loft, 8, 2.0, Part.CHROME, CHROME_COLOR, func(c: Vector3) -> int:
			return Part.EXHAUST if c.z > 1.191 else Part.CHROME)


## The maker's emblem: a small chrome disc on the nose, inset with a shape
## of its own (a diamond, ring or bar) so no real badge is copied.
func _emblem(b: _Builder, at: Vector3, facing: Vector3, radius: float) -> void:
	_dome(b, at, facing, radius, 0.02, Part.CHROME, CHROME_COLOR, 8)
	_dome(b, at + facing * 0.012, facing, radius * 0.55, 0.015, Part.TRIM, TRIM_COLOR, 4)
