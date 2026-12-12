class_name TruckModel
extends ClosedCarModel
## Monster trucks (racers plan, Part B, maker Trailhead): ToyCarModel's body,
## shader, flame and springs on huge knobbly wheels set wide, with the body
## lifted clear of them. The collision sphere is the car's, so a truck fits
## every gap a car does; the big wheels and the bouncier landing are visual.
##
## Shapes are invented: no real monster truck's body, name or paint scheme.

## Wheels 1.6 times a car's (0.51 m), set 0.86 m out, the body 0.42 m up.
const TRUCK_WHEEL_SCALE := 1.6
const TRUCK_WHEEL_X := 0.86
const TRUCK_LIFT := 0.42


func _init() -> void:
	wheel_scale = TRUCK_WHEEL_SCALE
	wheel_x = TRUCK_WHEEL_X
	body_lift = TRUCK_LIFT
	# A big, slow bounce on landing; more lean in corners and under power.
	landing_kick = 1.3
	roll_degrees = 3.0
	pitch_degrees = 3.0
	bump_height = 0.02
	# Dust and drift smoke come from the big rear tyres, at ground level.
	effect_anchor = Vector3(0.0, 0.1, 0.78)
	super()


func _ready() -> void:
	stripes = 0.0
	super()


## Chunky shock absorbers from the body down to each wheel hub, so the lift
## reads as suspension rather than a body floating over the wheels.
func _shocks(b: _Builder) -> void:
	for z: float in [FRONT_Z, REAR_Z]:
		for side: float in [-1.0, 1.0]:
			var loft := _Loft.new()
			var hub := Vector3(side * (TRUCK_WHEEL_X - 0.2), WHEEL_RADIUS * TRUCK_WHEEL_SCALE - TRUCK_LIFT, z)
			loft.add(hub, Vector3.RIGHT, Vector3.BACK, 0.05, 0.05)
			loft.add(Vector3(side * 0.42, 0.3, z), Vector3.RIGHT, Vector3.BACK, 0.06, 0.06)
			b.loft(loft, 6, 2.0, Part.CHROME, CHROME_COLOR)


## A low, wide bash bar across the nose or tail.
func _bash_bar(b: _Builder, z: float, y: float) -> void:
	_bumper(b, z, y, 0.7, 0.09)


## A roll cage of round tubes over the cab: two hoops and two side rails.
func _cage(b: _Builder, from_z: float, to_z: float, base_y: float, top_y: float, half: float) -> void:
	for z: float in [from_z, to_z]:
		var hoop := _Loft.new()
		for a: Vector2 in [Vector2(-1.0, 0.0), Vector2(-0.95, 0.85), Vector2(-0.7, 1.0), Vector2(0.7, 1.0), Vector2(0.95, 0.85), Vector2(1.0, 0.0)]:
			hoop.add(Vector3(a.x * half, base_y + (top_y - base_y) * a.y, z), Vector3.BACK, Vector3.UP.cross(Vector3.BACK), 0.035, 0.035)
		b.loft(hoop, 6, 2.0, Part.TRIM, TRIM_COLOR)
	for side: float in [-1.0, 1.0]:
		var rail := _Loft.new()
		rail.add(Vector3(side * half * 0.7, top_y, from_z), Vector3.RIGHT, Vector3.UP, 0.035, 0.035)
		rail.add(Vector3(side * half * 0.7, top_y, to_z), Vector3.RIGHT, Vector3.UP, 0.035, 0.035)
		b.loft(rail, 6, 2.0, Part.TRIM, TRIM_COLOR)
