class_name ToyCarModel
extends Node3D
## Procedural toy car for phase V2 of docs/VISUAL_POLISH_PLAN.md: a rounded,
## chunky roadster with big wheels, a helmeted driver and a rear wing. Keeps
## the contract of game/cars/placeholder_model.gd: the nose faces -Z, the origin is
## at ground level, and `front_wheels` / `wheel_spinners` are exposed for
## car.gd to steer and spin.
##
## Everything here is visual only. The body, driver and lights are one mesh
## drawn with one shader (per-triangle part ids pick paint, trim, glass and
## lights), so a car costs one draw call for the body, one per wheel, one for
## the contact shadow and one for the boost flame while it shows.

## Part ids, stored per triangle in UV2.x and read by toy_car_body.gdshader.
enum Part { PAINT, TRIM, GLASS, HEADLIGHT, TAILLIGHT, EXHAUST, CHROME, HELMET }
## Part ids of the wheel mesh, read by toy_car_wheel.gdshader.
enum WheelPart { TYRE, HUB, CAP }

const BODY_SHADER := preload("res://game/cars/shaders/toy_car_body.gdshader")
const WHEEL_SHADER := preload("res://game/cars/shaders/toy_car_wheel.gdshader")
const FLAME_SHADER := preload("res://game/cars/shaders/toy_car_flame.gdshader")
const SHADOW_SHADER := preload("res://game/cars/shaders/toy_car_shadow.gdshader")

const WHEEL_RADIUS := 0.32
const WHEEL_X := 0.7
const FRONT_Z := -0.72
const REAR_Z := 0.75
## Height the body pivots around (roughly the centre of mass).
const PIVOT_Y := 0.35
## Fixed spring step, so the motion is the same at any frame rate.
const STEP := 1.0 / 240.0

const TRIM_COLOR := Color("2b2d42")
const SUIT_COLOR := Color("f1faee")
const CHROME_COLOR := Color("c9ced6")

@export var body_color := Color("e63946")
## Nose dip on braking and squat on accelerating, in degrees at full input.
@export var pitch_degrees := 2.0
## Extra springy lean in corners, in degrees at full steer and speed.
@export var roll_degrees := 1.5
## Height of the small road bumps each wheel follows, in metres at top speed.
@export var bump_height := 0.012
## How far the body drops when the car lands, as a spring kick in m/s.
@export var landing_kick := 0.7
## When true, drive() sets the wheel blur from the speed ratio.
@export var auto_wheel_blur := true
@export var blur_from := 0.35
@export var blur_full := 0.65

## Pivots that turn left and right with the steering.
var front_wheels: Array[Node3D] = []
## Nodes that spin around X as the car rolls.
var wheel_spinners: Array[Node3D] = []
## Where dust and drift smoke start (racers plan, A3): the rear axle.
var effect_anchor := Vector3(0.0, 0.12, 0.8)
## Monster trucks (racers plan, Part B): wheels drawn this many times bigger,
## set further out, and the body lifted to clear them. 1, 0.7 and 0 for cars.
var wheel_scale := 1.0
var wheel_x := WHEEL_X
var body_lift := 0.0
## Radius the wheels spin at (car.gd reads it), so big wheels turn slower.
var spin_radius := WHEEL_RADIUS

var _body_material: ShaderMaterial
var _wheel_material: ShaderMaterial
var _flame_material: ShaderMaterial

var _body_pivot: Node3D
var _flame: MeshInstance3D
## All four wheel pivots: front left, front right, rear left, rear right.
var _wheel_pivots: Array[Node3D] = []
var _triangles := 0

var _braking := false
var _boosting := false
var _brake_level := 0.0
var _boost_level := 0.0
var _flame_time := 0.0

# Spring state. Body heave in metres, pitch and roll in radians.
var _accumulator := 0.0
var _heave := 0.0
var _heave_v := 0.0
var _pitch := 0.0
var _pitch_v := 0.0
var _roll := 0.0
var _roll_v := 0.0
var _wheel_offset := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _wheel_v := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _travel := 0.0
var _was_grounded := true


func _init() -> void:
	_body_material = ShaderMaterial.new()
	_body_material.shader = BODY_SHADER
	_wheel_material = ShaderMaterial.new()
	_wheel_material.shader = WHEEL_SHADER
	_flame_material = ShaderMaterial.new()
	_flame_material.shader = FLAME_SHADER
	set_paint(body_color)


func _ready() -> void:
	set_paint(body_color)
	_add_shadow()

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	_body_pivot.position.y = PIVOT_Y + body_lift
	add_child(_body_pivot)
	spin_radius = WHEEL_RADIUS * wheel_scale

	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _build_body()
	body.material_override = _body_material
	body.position.y = -PIVOT_Y
	_body_pivot.add_child(body)
	_triangles += _count_triangles(body.mesh)

	_flame = MeshInstance3D.new()
	_flame.name = "BoostFlame"
	_flame.mesh = _build_flame()
	_flame.material_override = _flame_material
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.position.y = -PIVOT_Y
	_flame.visible = false
	_body_pivot.add_child(_flame)

	var wheel_mesh := _build_wheel()
	for z: float in [FRONT_Z, REAR_Z]:
		for x: float in [-wheel_x, wheel_x]:
			var pivot := _add_wheel(Vector3(x, WHEEL_RADIUS * wheel_scale, z), wheel_mesh)
			if z == FRONT_Z:
				front_wheels.append(pivot)
	_triangles += _count_triangles(wheel_mesh) * 4


## Repaint the body, helmet, wing and wheel caps, e.g. in a racer's colour.
func set_paint(color: Color) -> void:
	body_color = color
	if _body_material:
		_body_material.set_shader_parameter("paint_color", color)
		_wheel_material.set_shader_parameter("paint_color", color)


## Brightens the tail lights while true.
func set_braking(on: bool) -> void:
	_braking = on


## Lights the exhaust and shows the flame while true.
func set_boosting(on: bool) -> void:
	_boosting = on


## 0 = sharp spokes and tread, 1 = fully blurred wheel.
func set_wheel_blur(amount: float) -> void:
	_wheel_material.set_shader_parameter("blur", clampf(amount, 0.0, 1.0))


## Body motion on the inner pivot. Call once per physics tick after the Body
## node is placed. `speed_ratio` is 0..1 of top speed, `accel` is the forward
## acceleration as a fraction of the car's acceleration (+ speeding up,
## - braking), `steer` is -1..1 as car.gd uses it.
func drive(delta: float, speed_ratio: float, accel: float, steer: float, grounded: bool) -> void:
	if delta <= 0.0 or _body_pivot == null:
		return
	var speed := clampf(absf(speed_ratio), 0.0, 1.0)
	if auto_wheel_blur:
		set_wheel_blur(smoothstep(blur_from, blur_full, speed))
	if grounded and not _was_grounded:
		_heave_v -= landing_kick
	_was_grounded = grounded

	var target_pitch := clampf(accel, -1.0, 1.0) * deg_to_rad(pitch_degrees) if grounded else 0.0
	var target_roll := clampf(steer, -1.0, 1.0) * speed * deg_to_rad(roll_degrees) if grounded else 0.0
	_travel += speed * 22.0 * delta

	_accumulator = minf(_accumulator + delta, STEP * 16.0)
	while _accumulator >= STEP:
		_accumulator -= STEP
		_step_springs(target_pitch, target_roll, speed, grounded)

	for i in 4:
		_wheel_pivots[i].position.y = WHEEL_RADIUS * wheel_scale + _wheel_offset[i]
	var front := (_wheel_offset[0] + _wheel_offset[1]) * 0.5
	var rear := (_wheel_offset[2] + _wheel_offset[3]) * 0.5
	var left := (_wheel_offset[0] + _wheel_offset[2]) * 0.5
	var right := (_wheel_offset[1] + _wheel_offset[3]) * 0.5
	var bump_pitch := (front - rear) / (REAR_Z - FRONT_Z) * 0.5
	var bump_roll := (right - left) / (wheel_x * 2.0) * 0.5
	_body_pivot.position.y = PIVOT_Y + body_lift + _heave + (front + rear) * 0.25
	_body_pivot.rotation = Vector3(_pitch + bump_pitch, 0.0, _roll + bump_roll)


## Triangles in the body and the four wheels (flame and shadow excluded).
func get_triangle_count() -> int:
	return _triangles


func _process(delta: float) -> void:
	var brake_target := 1.0 if _braking else 0.0
	var boost_target := 1.0 if _boosting else 0.0
	var brake := move_toward(_brake_level, brake_target, delta * 12.0)
	var boost := move_toward(_boost_level, boost_target, delta * (8.0 if _boosting else 4.0))
	if brake != _brake_level:
		_brake_level = brake
		_body_material.set_shader_parameter("brake", brake)
	if boost != _boost_level:
		_boost_level = boost
		_body_material.set_shader_parameter("boost", boost)
		_flame_material.set_shader_parameter("boost", boost)
		if _flame:
			_flame.visible = boost > 0.01


func _step_springs(target_pitch: float, target_roll: float, speed: float, grounded: bool) -> void:
	# Underdamped springs: a little overshoot reads as toy bounce.
	_heave_v += (-196.0 * _heave - 9.0 * _heave_v) * STEP
	_heave += _heave_v * STEP
	_heave = clampf(_heave, -0.08, 0.05)
	_pitch_v += (-100.0 * (_pitch - target_pitch) - 9.0 * _pitch_v) * STEP
	_pitch += _pitch_v * STEP
	_roll_v += (-100.0 * (_roll - target_roll) - 9.0 * _roll_v) * STEP
	_roll += _roll_v * STEP

	var amplitude := bump_height * speed
	for i in 4:
		var target := -0.035
		if grounded:
			# Rear wheels read the road one wheelbase later than the fronts.
			var d := _travel - (0.0 if i < 2 else REAR_Z - FRONT_Z)
			var phase := 0.0 if i % 2 == 0 else 2.1
			target = amplitude * (0.5 * sin(d * 1.7 + phase) + 0.3 * sin(d * 3.1 + phase * 2.0) + 0.2 * sin(d * 5.3 + phase * 3.0))
		_wheel_v[i] += (-900.0 * (_wheel_offset[i] - target) - 30.0 * _wheel_v[i]) * STEP
		_wheel_offset[i] += _wheel_v[i] * STEP


func _add_wheel(at: Vector3, mesh: ArrayMesh) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	_wheel_pivots.append(pivot)
	var spinner := Node3D.new()
	pivot.add_child(spinner)
	wheel_spinners.append(spinner)
	var tyre := MeshInstance3D.new()
	tyre.mesh = mesh
	tyre.material_override = _wheel_material
	# The mesh's hub faces +X; turn the left wheels round so theirs faces out.
	if at.x < 0.0:
		tyre.rotation.y = PI
	tyre.scale = Vector3.ONE * wheel_scale
	spinner.add_child(tyre)
	return pivot


func _add_shadow() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(1.95, 2.75)
	var material := ShaderMaterial.new()
	material.shader = SHADOW_SHADER
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	shadow.mesh = quad
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position = Vector3(0.0, 0.02, 0.02)
	shadow.scale = Vector3(wheel_x / WHEEL_X, 1.0, 1.0 + (wheel_scale - 1.0) * 0.4)
	add_child(shadow)


# --- Mesh building ---------------------------------------------------------

func _build_body() -> ArrayMesh:
	var b := _Builder.new()
	var loft := _Loft.new()

	# Main tub: a rounded box lofted nose (-Z) to tail (+Z), narrow at the
	# wheels and bulging between them like a kart's side pods.
	# [z, centre y, half width, half height]
	var tub: Array[Vector4] = [
		Vector4(-1.17, 0.37, 0.002, 0.002),
		Vector4(-1.15, 0.37, 0.28, 0.12),
		Vector4(-1.10, 0.38, 0.41, 0.18),
		Vector4(-1.01, 0.39, 0.47, 0.215),
		Vector4(-0.80, 0.395, 0.49, 0.235),
		Vector4(-0.50, 0.405, 0.50, 0.245),
		Vector4(-0.25, 0.415, 0.58, 0.255),
		Vector4(0.05, 0.425, 0.61, 0.265),
		Vector4(0.32, 0.435, 0.56, 0.275),
		Vector4(0.55, 0.44, 0.50, 0.28),
		Vector4(0.90, 0.445, 0.50, 0.28),
		Vector4(1.04, 0.45, 0.47, 0.25),
		Vector4(1.11, 0.45, 0.40, 0.20),
		Vector4(1.15, 0.45, 0.27, 0.12),
		Vector4(1.17, 0.45, 0.002, 0.002),
	]
	for s in tub:
		loft.add(Vector3(0.0, s.y, s.x), Vector3.RIGHT, Vector3.UP, s.z, s.w)
	b.loft(loft, 20, 3.2, Part.PAINT, Color.WHITE, func(c: Vector3) -> int:
		return Part.TRIM if c.y < 0.215 else Part.PAINT)

	# Cockpit opening: a dark flat pill on the deck.
	loft = _Loft.new()
	for s: Vector3 in [Vector3(-0.18, 0.002, 0.002), Vector3(-0.15, 0.22, 0.02), Vector3(0.0, 0.33, 0.025),
			Vector3(0.25, 0.32, 0.025), Vector3(0.40, 0.22, 0.02), Vector3(0.43, 0.002, 0.002)]:
		loft.add(Vector3(0.0, 0.695, s.x), Vector3.RIGHT, Vector3.UP, s.y, s.z)
	b.loft(loft, 12, 3.0, Part.TRIM, TRIM_COLOR)

	# Windscreen: a painted frame with a dark glass pane in front of it.
	var screen_up := Vector3(0.0, 0.85, 0.53).normalized()
	_slab(b, Vector3(0.0, 0.79, -0.24), Vector3.RIGHT, screen_up, 0.37, 0.115, 0.04, 3.0, Part.PAINT, Color.WHITE)
	_slab(b, Vector3(0.0, 0.795, -0.265), Vector3.RIGHT, screen_up, 0.32, 0.085, 0.02, 3.0, Part.GLASS, Color.WHITE)

	# Headrest fairing behind the driver.
	loft = _Loft.new()
	for s: Vector3 in [Vector3(0.36, 0.002, 0.002), Vector3(0.39, 0.12, 0.09), Vector3(0.52, 0.15, 0.13),
			Vector3(0.75, 0.12, 0.08), Vector3(0.93, 0.06, 0.025), Vector3(0.96, 0.002, 0.002)]:
		loft.add(Vector3(0.0, 0.70 + s.z * 0.5, s.x), Vector3.RIGHT, Vector3.UP, s.y, s.z)
	b.loft(loft, 12, 2.6, Part.PAINT, Color.WHITE)

	# Rear wing on two struts.
	for x: float in [-0.3, 0.3]:
		loft = _Loft.new()
		loft.add(Vector3(x, 0.66, 0.98), Vector3.BACK, Vector3.RIGHT, 0.045, 0.025)
		loft.add(Vector3(x, 0.96, 1.0), Vector3.BACK, Vector3.RIGHT, 0.045, 0.025)
		b.loft(loft, 6, 2.0, Part.TRIM, TRIM_COLOR)
	loft = _Loft.new()
	for s: Vector2 in [Vector2(-0.66, 0.05), Vector2(-0.64, 0.8), Vector2(-0.6, 1.0), Vector2(0.6, 1.0), Vector2(0.64, 0.8), Vector2(0.66, 0.05)]:
		loft.add(Vector3(s.x, 1.0, 1.01), Vector3.UP, Vector3.BACK, 0.035 * s.y, 0.17 * s.y)
	b.loft(loft, 10, 2.4, Part.PAINT, Color.WHITE)

	# Mudguards arching over each wheel.
	for z: float in [FRONT_Z, REAR_Z]:
		for x: float in [-WHEEL_X, WHEEL_X]:
			loft = _Loft.new()
			var arc := [[14.0, 0.3], [26.0, 0.9], [50.0, 1.0], [90.0, 1.0], [130.0, 1.0], [154.0, 0.9], [166.0, 0.3]]
			for a: Array in arc:
				var angle := deg_to_rad(float(a[0]))
				var k := float(a[1])
				var radial := Vector3(0.0, sin(angle), -cos(angle))
				loft.add(Vector3(x, WHEEL_RADIUS, z) + radial * 0.42, Vector3.RIGHT, radial, 0.175 * k, 0.045 * k)
			b.loft(loft, 8, 2.6, Part.PAINT, Color.WHITE)

	# Bumpers: dark rounded bars across the nose and tail.
	for bar: Vector2 in [Vector2(-1.13, 0.25), Vector2(1.14, 0.27)]:
		loft = _Loft.new()
		for s: Vector2 in [Vector2(-0.45, 0.05), Vector2(-0.43, 0.8), Vector2(-0.38, 1.0), Vector2(0.38, 1.0), Vector2(0.43, 0.8), Vector2(0.45, 0.05)]:
			loft.add(Vector3(s.x, bar.y, bar.x), Vector3.UP, Vector3.BACK, 0.06 * s.y, 0.06 * s.y)
		b.loft(loft, 8, 2.0, Part.TRIM, TRIM_COLOR)

	# Round headlights like big friendly eyes, with chrome rims.
	for x: float in [-0.25, 0.25]:
		_dome(b, Vector3(x, 0.47, -1.075), Vector3.FORWARD, 0.105, 0.05, Part.CHROME, CHROME_COLOR, 8)
		_dome(b, Vector3(x, 0.47, -1.10), Vector3.FORWARD, 0.08, 0.05, Part.HEADLIGHT, Color.WHITE, 8)

	# Tail lights.
	for x: float in [-0.29, 0.29]:
		loft = _Loft.new()
		for s: Vector2 in [Vector2(1.08, 1.3), Vector2(1.125, 1.3), Vector2(1.13, 1.0), Vector2(1.15, 0.8), Vector2(1.155, 0.0)]:
			loft.add(Vector3(x, 0.55, s.x), Vector3.RIGHT, Vector3.UP, 0.12 * s.y, 0.06 * s.y)
		# A dark bezel round each lamp so red lights read on a red car.
		b.loft(loft, 10, 3.0, Part.TAILLIGHT, TRIM_COLOR, func(c: Vector3) -> int:
			return Part.TRIM if c.z < 1.1295 else Part.TAILLIGHT)

	# Twin exhausts with glowing ends.
	for x: float in [-0.17, 0.17]:
		loft = _Loft.new()
		loft.add(Vector3(x, 0.24, 1.0), Vector3.RIGHT, Vector3.UP, 0.055, 0.055)
		loft.add(Vector3(x, 0.24, 1.19), Vector3.RIGHT, Vector3.UP, 0.055, 0.055)
		loft.add(Vector3(x, 0.24, 1.195), Vector3.RIGHT, Vector3.UP, 0.002, 0.002)
		b.loft(loft, 8, 2.0, Part.CHROME, CHROME_COLOR, func(c: Vector3) -> int:
			return Part.EXHAUST if c.z > 1.191 else Part.CHROME)

	# Driver: a white suit and a helmet in the paint colour with a dark visor.
	loft = _Loft.new()
	for s: Vector3 in [Vector3(0.62, 0.15, 0.12), Vector3(0.78, 0.17, 0.12), Vector3(0.86, 0.12, 0.09), Vector3(0.89, 0.002, 0.002)]:
		loft.add(Vector3(0.0, s.x, 0.17), Vector3.BACK, Vector3.RIGHT, s.z, s.y)
	b.loft(loft, 10, 2.5, Part.TRIM, SUIT_COLOR)
	var helmet := Vector3(0.0, 0.99, 0.14)
	loft = _Loft.new()
	for i in 7:
		var a := lerpf(-PI / 2.0, PI / 2.0, float(i) / 6.0)
		var r := maxf(cos(a), 0.01) * 0.175
		loft.add(helmet + Vector3.UP * sin(a) * 0.175, Vector3.BACK, Vector3.RIGHT, r, r)
	# The shader paints the visor from `helmet_center`, so its edge stays smooth.
	b.loft(loft, 12, 2.0, Part.HELMET, Color.WHITE)

	return b.commit()


func _build_wheel() -> ArrayMesh:
	var b := _Builder.new()
	var loft := _Loft.new()
	# Lathe profile [x, radius] from the inner hub out round the tread to the
	# outer hub and in to the centre cap.
	var profile: Array[Vector2] = [
		Vector2(-0.12, 0.002), Vector2(-0.13, 0.21), Vector2(-0.145, 0.28), Vector2(-0.115, 0.32),
		Vector2(0.115, 0.32), Vector2(0.145, 0.28), Vector2(0.13, 0.215), Vector2(0.115, 0.2),
		Vector2(0.11, 0.075), Vector2(0.14, 0.055), Vector2(0.155, 0.002),
	]
	for p in profile:
		loft.add(Vector3(p.x, 0.0, 0.0), Vector3.UP, Vector3.BACK, p.y, p.y)
	b.loft(loft, 12, 2.0, WheelPart.TYRE, Color.WHITE, func(c: Vector3) -> int:
		var r := Vector2(c.y, c.z).length()
		if c.x > 0.0 and r < 0.08:
			return WheelPart.CAP
		if c.x > 0.0 and c.x < 0.128 and r < 0.22:
			return WheelPart.HUB
		return WheelPart.TYRE)
	return b.commit()


func _build_flame() -> ArrayMesh:
	var b := _Builder.new()
	for x: float in [-0.17, 0.17]:
		var loft := _Loft.new()
		for s: Vector2 in [Vector2(1.18, 0.05), Vector2(1.3, 0.065), Vector2(1.5, 0.035), Vector2(1.6, 0.002)]:
			loft.add(Vector3(x, 0.24, s.x), Vector3.RIGHT, Vector3.UP, s.y, s.y)
		b.loft(loft, 8, 2.0, 0, Color.WHITE)
	return b.commit()


## A thin rounded panel spanning `ax` and `ay`, `thickness` deep.
func _slab(b: _Builder, center: Vector3, ax: Vector3, ay: Vector3, hw: float, hh: float, thickness: float,
		power: float, part: int, color: Color) -> void:
	var loft := _Loft.new()
	var normal := ax.cross(ay).normalized()
	var t := thickness * 0.5
	for s: Vector2 in [Vector2(-t, 0.002), Vector2(-t * 0.8, 0.9), Vector2(-t * 0.4, 1.0), Vector2(t * 0.4, 1.0), Vector2(t * 0.8, 0.9), Vector2(t, 0.002)]:
		loft.add(center + normal * s.x, ax, ay, hw * s.y, hh * s.y)
	b.loft(loft, 12, power, part, color)


## A shallow round dome bulging along `facing` from `base`.
func _dome(b: _Builder, base: Vector3, facing: Vector3, radius: float, depth: float, part: int, color: Color, ring: int) -> void:
	var loft := _Loft.new()
	var ax := Vector3.UP if absf(facing.y) < 0.9 else Vector3.RIGHT
	var ay := facing.cross(ax).normalized()
	ax = ay.cross(facing).normalized()
	for i in 5:
		var a := float(i) / 4.0 * PI / 2.0
		var r := maxf(cos(a), 0.02) * radius
		loft.add(base + facing * sin(a) * depth, ax, ay, r, r)
	b.loft(loft, ring, 2.0, part, color)


func _count_triangles(mesh: ArrayMesh) -> int:
	var total := 0
	for i in mesh.get_surface_count():
		total += mesh.surface_get_array_len(i) / 3
	return total


## Cross-sections of a loft: centre, two axes and the half sizes along them.
## Sections must advance along ax.cross(ay) for the normals to face out.
class _Loft:
	var centers: Array[Vector3] = []
	var axes_x: Array[Vector3] = []
	var axes_y: Array[Vector3] = []
	var sizes: Array[Vector2] = []

	func add(center: Vector3, ax: Vector3, ay: Vector3, hw: float, hh: float) -> void:
		centers.append(center)
		axes_x.append(ax)
		axes_y.append(ay)
		sizes.append(Vector2(hw, hh))


## Collects non-indexed triangles with smooth normals, a vertex colour and a
## part id in UV2.x, then makes one single-surface ArrayMesh.
class _Builder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()

	## Lofts superellipse rings (`power` 2 = ellipse, higher = squarer).
	## `part_of` maps a triangle centroid to a part id; it defaults to `part`.
	func loft(l: _Loft, ring: int, power: float, part: int, color: Color, part_of: Callable = Callable()) -> void:
		var n := l.centers.size()
		var points := PackedVector3Array()
		points.resize(n * ring)
		for i in n:
			for j in ring:
				var phi := TAU * float(j) / float(ring)
				var c := cos(phi)
				var s := sin(phi)
				var x := signf(c) * pow(absf(c), 2.0 / power)
				var y := signf(s) * pow(absf(s), 2.0 / power)
				var size := l.sizes[i] if l.sizes[i].x > 0.003 or l.sizes[i].y > 0.003 else Vector2.ZERO
				points[i * ring + j] = l.centers[i] + l.axes_x[i] * size.x * x + l.axes_y[i] * size.y * y
		var norms := PackedVector3Array()
		norms.resize(n * ring)
		for i in n:
			for j in ring:
				var along := points[mini(i + 1, n - 1) * ring + j] - points[maxi(i - 1, 0) * ring + j]
				var around := _around(points, i, j, ring)
				if around.length_squared() < 1e-12:
					# A section collapsed to a point: borrow the neighbour's tangent.
					around = _around(points, i + 1 if i == 0 else i - 1, j, ring)
				norms[i * ring + j] = around.cross(along).normalized()
		var linear := color.srgb_to_linear()
		for i in n - 1:
			for j in ring:
				var k := (j + 1) % ring
				var quad: Array[int] = [i * ring + j, i * ring + k, (i + 1) * ring + k, (i + 1) * ring + j]
				for t: Array in [[0, 1, 2], [0, 2, 3]]:
					var ia: int = quad[t[0]]
					var ib: int = quad[t[1]]
					var ic: int = quad[t[2]]
					var a := points[ia]
					var bb := points[ib]
					var cc := points[ic]
					if (bb - a).cross(cc - a).length_squared() < 1e-14:
						continue
					var id := part
					if part_of.is_valid():
						id = part_of.call((a + bb + cc) / 3.0)
					var uv_a := Vector2(float(j) / ring, float(i) / (n - 1))
					var uv_c := Vector2(float(j + 1) / ring, float(i + 1) / (n - 1))
					tri(a, bb, cc, norms[ia], norms[ib], norms[ic], linear, id,
							[uv_a, Vector2(uv_c.x, uv_a.y), uv_c, Vector2(uv_a.x, uv_c.y)], t)

	func _around(points: PackedVector3Array, i: int, j: int, ring: int) -> Vector3:
		return points[i * ring + (j + 1) % ring] - points[i * ring + (j + ring - 1) % ring]

	func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, color: Color, id: int,
			quad_uv: Array, order: Array) -> void:
		var ua: Vector2 = quad_uv[order[0]]
		var ub: Vector2 = quad_uv[order[1]]
		var uc: Vector2 = quad_uv[order[2]]
		# Godot treats clockwise triangles as front faces, so the face normal
		# from the cross product must point away from the smooth normals.
		if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
			var tv := b
			b = c
			c = tv
			var tn := nb
			nb = nc
			nc = tn
			var tu := ub
			ub = uc
			uc = tu
		verts.append_array([a, b, c])
		normals.append_array([na, nb, nc])
		colors.append_array([color, color, color])
		uvs.append_array([ua, ub, uc])
		var id_uv := Vector2(float(id), 0.0)
		uv2s.append_array([id_uv, id_uv, id_uv])

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
