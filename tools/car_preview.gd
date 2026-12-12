extends Node3D
## Look at the toy car model (phase V2) without a track or physics:
##   godot --path . res://tools/car_preview.tscn -- [--view=front|chase|side|close|rear] [--screenshot=/abs.png --wait=2]
## `--cars=N` (0..3) leaves out the cars to measure their draw calls.
## `--racers=wren,jet_juno,...` shows those roster racers instead, each in its
## own colour and floated at its hover height (racers plan, A4).
## Four cars in the palette's racer colours: red brakes, orange boosts, blue
## rolls fast enough for blurred wheels and steers, green sits still. Prints
## the triangle count of one car and the frame's draw calls.

const PAINTS: Array[Color] = [Color("e63946"), Color("2f6fde"), Color("2bb673"), Color("ff9f1c")]
const SPACING := 2.6

var _cars: Array[Node3D] = []
var _time := 0.0
var _frames := 0


func _ready() -> void:
	TrackEnvironment.add_sky_and_sun(self)
	_add_floor()
	var racers: PackedStringArray = String(DevTools.args.get("racers", "")).split(",", false)
	var count := racers.size() if not racers.is_empty() else int(DevTools.args.get("cars", str(PAINTS.size())))
	for i in count:
		var car: Node3D
		if racers.is_empty():
			car = ToyCarModel.new()
			car.call("set_paint", PAINTS[i])
			car.position = _slot(i)
		else:
			var def := Game.car_def(racers[i])
			car = def.make_model()
			car.call("set_paint", def.default_color)
			car.position = _slot(i) + Vector3.UP * def.get_hover_height()
		add_child(car)
		_cars.append(car)
		if car.has_method("get_triangle_count"):
			print("[car_preview] %s: %d triangles" % [racers[i] if not racers.is_empty() else "car", car.call("get_triangle_count")])
	if count == PAINTS.size():
		_cars[0].call("set_braking", true)
		_cars[3].call("set_boosting", true)

	var camera := Camera3D.new()
	camera.fov = 55.0
	add_child(camera)
	camera.current = true
	var view: String = DevTools.args.get("view", "front")
	match view:
		"chase":
			# Like the chase camera, behind the blue car.
			camera.fov = 68.0
			var target := _slot(1)
			camera.look_at_from_position(target + Vector3(0.0, 2.3, 5.5), target + Vector3(0.0, 0.9, -4.0))
		"side":
			var target := _slot(0)
			camera.look_at_from_position(target + Vector3(-5.0, 1.0, -0.3), target + Vector3(0.0, 0.5, 0.0))
		"rear":
			camera.look_at_from_position(Vector3(0.0, 1.3, 7.5), Vector3(0.0, 0.5, 0.0))
		"close":
			var target := _slot(0)
			camera.look_at_from_position(target + Vector3(-2.2, 1.5, -2.8), target + Vector3(0.0, 0.5, 0.0))
		_:
			camera.look_at_from_position(Vector3(-5.5, 2.6, -7.5), Vector3(0.6, 0.4, 0.0))


func _physics_process(delta: float) -> void:
	_time += delta
	# Fake driving: blue at speed and turning, orange accelerating hard,
	# red braking, green idle.
	var speeds: Array[float] = [0.4, 0.9, 0.0, 0.8]
	var accels: Array[float] = [-1.0, 0.2, 0.0, 1.0]
	var steers: Array[float] = [0.0, 0.6 * sin(_time * 1.3), 0.0, 0.0]
	for i in _cars.size():
		var car := _cars[i]
		car.call("drive", delta, speeds[i % 4], accels[i % 4], steers[i % 4], true)
		for wheel: Node3D in car.get("front_wheels"):
			wheel.rotation.y = -steers[i % 4] * 0.45
		for spinner: Node3D in car.get("wheel_spinners"):
			spinner.rotation.x = wrapf(spinner.rotation.x - speeds[i % 4] * 22.0 / ToyCarModel.WHEEL_RADIUS * delta, -PI, PI)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 30 or _frames == 90:
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var objects := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		print("[car_preview] frame %d: draw calls %d, objects %d, primitives %d (all passes)" % [_frames, draws, objects, prims])


func _slot(i: int) -> Vector3:
	return Vector3((i - 1.5) * SPACING, 0.0, 0.0)


func _add_floor() -> void:
	var grass := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200.0, 200.0)
	grass.mesh = plane
	grass.material_override = TrackEnvironment.material(Color("7fb24a"))
	add_child(grass)
	var road := MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(14.0, 200.0)
	road.mesh = strip
	road.material_override = TrackEnvironment.material(Color("8d8a86"))
	road.position.y = 0.005
	add_child(road)
