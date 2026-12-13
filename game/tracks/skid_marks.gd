class_name SkidMarks
extends MultiMeshInstance3D
## Dark tyre marks left on the road where a car drifts or brakes hard. Each
## mark is a quad in one MultiMesh, used as a ring buffer of MAX_SEGMENTS, so
## the cost never grows. Marks fade out over FADE_SECONDS in the shader
## (game/tracks/materials/skid.gdshader), which reads each quad's birth time from
## its custom data; the script only writes a quad when one is laid.
##
## Track creates one and feeds it every car it supervises (Track.attach_car).

const MAX_SEGMENTS := 1200
const FADE_SECONDS := 20.0
## A new quad every this many metres a wheel travels while skidding.
const SEGMENT_LENGTH := 0.7
const MARK_WIDTH := 0.28
## Rear wheels, relative to the ball centre: across and behind.
const WHEEL_SIDE := 0.62
const WHEEL_BACK := 0.75
## Hard braking: brake input and speed above these.
const BRAKE_INPUT := 0.6
const BRAKE_SPEED := 9.0
## Marks sit this far above the road surface (the road strip is lifted
## 0.02 m, start-line paint 0.045 m).
const LIFT := 0.034

var track: Track

var _cars: Array[Car] = []
## Per car: last mark point of each rear wheel, or Vector3.INF when not skidding.
var _last := {}
var _next := 0
var _clock := 0.0
var _material: ShaderMaterial


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MAX_SEGMENTS
	mm.visible_instance_count = 0
	multimesh = mm
	_material = ShaderMaterial.new()
	_material.shader = load("res://game/tracks/materials/skid.gdshader")
	_material.set_shader_parameter("fade_seconds", FADE_SECONDS)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The marks can be anywhere on the lap; skip per-instance culling maths.
	custom_aabb = AABB(Vector3(-2000, -100, -2000), Vector3(4000, 400, 4000))


func add_car(car: Car) -> void:
	if _cars.has(car):
		return
	_cars.append(car)
	_last[car] = [Vector3.INF, Vector3.INF]
	car.tree_exiting.connect(_remove_car.bind(car))


func _remove_car(car: Car) -> void:
	_cars.erase(car)
	_last.erase(car)


func _physics_process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("now", _clock)
	for car in _cars:
		var wheels: Array = _last[car]
		if not _is_skidding(car):
			wheels[0] = Vector3.INF
			wheels[1] = Vector3.INF
			continue
		var index := track.tracked_index(car)
		var centre := car.ball.global_position
		var forward := car.get_forward()
		var across := forward.cross(Vector3.UP).normalized()
		for w in 2:
			var side := -1.0 if w == 0 else 1.0
			var pos := centre + across * side * WHEEL_SIDE - forward * WHEEL_BACK
			var lateral := track.lateral_offset(pos, index)
			var point := track.surface_point(index, lateral)
			# surface_point follows the centre sample; take the car's height
			# along the road from the ball so hills do not lift the marks.
			point += track.tangents[index] * (pos - track.samples[index]).dot(track.tangents[index])
			point += track.surface_normal(index, lateral) * LIFT
			var last: Vector3 = wheels[w]
			if last == Vector3.INF:
				wheels[w] = point
			elif last.distance_to(point) >= SEGMENT_LENGTH:
				_lay(last, point, track.surface_normal(index, lateral))
				wheels[w] = point


func _is_skidding(car: Car) -> bool:
	if not car.leaves_skid_marks or not car.grounded or car.off_track or car.frozen:
		return false
	if car.is_drifting():
		return true
	return car.brake > BRAKE_INPUT and car.forward_speed > BRAKE_SPEED


func _lay(from: Vector3, to: Vector3, up: Vector3) -> void:
	var along := to - from
	var length := along.length()
	if length > 3.0:
		return  # a reset or a jump, not a skid
	var z := along / length
	var x := up.cross(z).normalized() * MARK_WIDTH
	var y := x.cross(z).normalized()
	if y.dot(up) < 0.0:
		y = -y
	# Overlap the previous quad a little so the trail has no gaps.
	var basis := Basis(x, y, z * (length + 0.02))
	multimesh.set_instance_transform(_next, Transform3D(basis, (from + to) / 2.0))
	multimesh.set_instance_custom_data(_next, Color(_clock, 0, 0, 0))
	_next = (_next + 1) % MAX_SEGMENTS
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next if _next > 0 else MAX_SEGMENTS)
