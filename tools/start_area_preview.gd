extends Node3D
## Look at the start area on its own:
##   godot --path . res://tools/start_area_preview.tscn -- --track=greybox_01 [--view=wide] [--lights=N] [--no-cars]
## Add --screenshot=/abs/path.png --wait=2 for a still (DevTools handles it).
## Without --lights the countdown lamps cycle 3, 2, 1, GO, off once a second.

const CAR_SCRIPT := preload("res://game/cars/placeholder_model.gd")
const CAR_COLORS := [Color("e63946"), Color("2f6fde"), Color("8338ec"), Color("ff4fa3"),
	Color("06d6a0"), Color("ffd23f"), Color("3a86ff"), Color("fb8500")]

var _area: StartArea
var _step := 0


func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	var track_id: String = args.get("track", "greybox_01")
	var track := (load("res://game/tracks/%s.tscn" % track_id) as PackedScene).instantiate() as Track
	add_child(track)  # the track adds its own sky and sun
	_area = track.get_node("StartArea") as StartArea  # built by the track

	if not args.has("no-cars"):
		for slot in 8:
			var car: Node3D = CAR_SCRIPT.new()
			car.set("body_color", CAR_COLORS[slot])
			car.transform = track.grid_transform(slot)
			track.add_child(car)

	var camera := Camera3D.new()
	camera.fov = 68.0
	camera.far = 600.0
	add_child(camera)
	var start := track.transform_at(0)
	var forward := -start.basis.z
	var right := start.basis.x
	if args.get("view", "") == "wide":
		var centroid := Vector3.ZERO
		for p in track.samples:
			centroid += p
		centroid /= track.samples.size()
		var inside := right if (centroid - start.origin).dot(right) > 0.0 else -right
		camera.look_at_from_position(start.origin + forward * 30.0 + inside * 26.0 + Vector3.UP * 16.0,
			start.origin - inside * 10.0 - forward * 4.0)
	else:
		var slot := track.grid_transform(3)
		var pos := slot.origin + slot.basis.z * 6.0 + Vector3.UP * 3.0
		camera.look_at_from_position(pos, start.origin + Vector3.UP * 3.0)
	camera.make_current()

	if args.has("lights"):
		_area.set_lights(int(args["lights"]))
	else:
		var timer := Timer.new()
		timer.wait_time = 1.0
		timer.autostart = true
		timer.timeout.connect(_next_light)
		add_child(timer)
		_next_light()


func _next_light() -> void:
	var sequence := [3, 2, 1, 0, -1]
	_area.set_lights(sequence[_step % sequence.size()])
	_step += 1
