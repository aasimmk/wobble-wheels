class_name TrackCrushCars
extends TrackFeature
## A row of old cars on a low dirt bed for the trucks to roll over (arena
## plan, A4). Physically it is a fixed shallow washboard: a short ramp up,
## one low bump per car, a short ramp down, the same every time. The cars
## are a separate visual: each folds flat with a crunch and a puff of dust
## when a truck first rolls onto it, and pops back up once the bed has been
## clear of trucks for a while, ready for the next lap. Folding never
## changes the washboard (visual effects never change the simulation).
##
## The cars are invented boxy junk: dented, mismatched colours, no brand,
## badge, grille, people or faces. The bed covers at most MAX_SHARE of the
## road, leaving a plain lane beside it.

## Widest share of the road the bed may cover.
const MAX_SHARE := 2.0 / 3.0
## Ramp onto and off the bed, metres.
const RAMP := 2.2
## A crushed car stands up again once no truck has been within POP_CLEAR
## metres of the row for POP_DELAY seconds.
const POP_DELAY := 3.0
const POP_CLEAR := 22.0
## Height of a folded car, as a share of its full height.
const CRUSHED := 0.28
const BODY_COLORS: Array[Color] = [Color("8a9a7b"), Color("b07d62"), Color("7d8ba8"), Color("c2a35a"), Color("9b6b8e"), Color("6f8f8a")]

## Cars along the road (3 to 5) and side by side across it.
@export_range(3, 5) var count := 4
@export_range(1, 2) var columns := 2
## Each car lies across the road: `car_length` across, `car_width` along.
@export var car_length := 4.0
@export var car_width := 1.9
## Top of the washboard bumps and the dips between them, metres.
@export var bump_height := 0.42
@export var dip_height := 0.26


## Metres across the road the bed covers.
func bed_width() -> float:
	return columns * car_length + 0.6


## Metres along the lap from the bed's foot to its far end.
func footprint() -> float:
	return RAMP * 2.0 + count * car_width


## Plain lane left beside the bed on `track`, metres.
func plain_lane(track: Track) -> float:
	var half := track.road_width / 2.0
	var lo := offset - bed_width() / 2.0
	var hi := offset + bed_width() / 2.0
	return maxf(lo + half, half - hi)


## Height of the washboard `x` metres along from the bed's foot.
func profile_height(x: float) -> float:
	var run := count * car_width
	if x <= 0.0 or x >= run + RAMP * 2.0:
		return 0.0
	if x < RAMP:
		return dip_height * x / RAMP
	if x > RAMP + run:
		return dip_height * (RAMP * 2.0 + run - x) / RAMP
	var u := (x - RAMP) / car_width
	var bump := 0.5 - 0.5 * cos(TAU * u)
	return lerpf(dip_height, bump_height, bump)


func build(track: Track) -> Node3D:
	var width := bed_width()
	if width > track.road_width * MAX_SHARE + 0.01:
		push_warning("CrushCars at %.0f m covers %.1f m of a %.1f m road, more than two thirds" % [distance, width, track.road_width])
	var foot := track.feature_transform(self)
	var forward := -foot.basis.z
	var root := _CrushRow.new()
	root.feature = self
	root.track = track
	root.transform = Transform3D(Basis(forward, foot.basis.y, forward.cross(foot.basis.y)), foot.origin)
	# The washboard: one concave surface, the profile swept across the bed.
	var steps := 48
	var total := footprint()
	var faces := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := width / 2.0
	for i in steps:
		var x0 := total * i / steps
		var x1 := total * (i + 1) / steps
		var y0 := profile_height(x0)
		var y1 := profile_height(x1)
		var quad := [Vector3(x0, y0, -half), Vector3(x1, y1, -half), Vector3(x1, y1, half), Vector3(x0, y0, half)]
		faces.append_array(PackedVector3Array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]]))
		var n2 := Vector2(-(y1 - y0), x1 - x0).normalized()
		_quad(st, quad, Vector3(n2.x, n2.y, 0.0), [y0, y1, y1, y0])
		for side: float in [-1.0, 1.0]:
			var z := half * side
			_quad(st, [Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, y1, z), Vector3(x0, y0, z)], Vector3(0, 0, side), [0.0, 0.0, y1, y0])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = "Bed"
	body.add_child(collider)
	root.add_child(body)
	var bed := MeshInstance3D.new()
	bed.name = "BedMesh"
	bed.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/tracks/arena/dirt_jump.gdshader")
	var road := track.theme.road_params if track.theme else {}
	for key: StringName in [&"dirt_light", &"dirt_dark", &"rut_color", &"lip_color"]:
		if road.has(key):
			mat.set_shader_parameter(key, road[key])
	mat.set_shader_parameter("lip_color", road.get(&"rut_color", Color("74412a")))
	bed.material_override = mat
	root.add_child(bed)
	# The cars, each with a trigger just above it.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(distance * 13.0) + 7
	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.vertex_color_use_as_albedo = true
	mesh_mat.vertex_color_is_srgb = true
	mesh_mat.roughness = 0.75
	for k in count:
		for c in columns:
			var x := RAMP + (k + 0.5) * car_width
			var z := (c - (columns - 1) / 2.0) * (car_length + 0.15)
			var car := _JunkCar.new()
			car.name = "Junk%d_%d" % [k, c]
			car.position = Vector3(x, profile_height(x) - 0.08, z)
			car.rotation.y = rng.randf_range(-0.06, 0.06)
			var model := MeshInstance3D.new()
			model.name = "Model"
			model.mesh = junk_car_mesh(rng, car_length - 0.2, car_width - 0.15)
			model.material_override = mesh_mat
			car.add_child(model)
			car.model = model
			var trigger := Area3D.new()
			trigger.collision_layer = 0
			trigger.collision_mask = 2
			trigger.monitorable = false
			var box := BoxShape3D.new()
			box.size = Vector3(car_width + 1.2, 2.5, car_length)
			var trigger_shape := CollisionShape3D.new()
			trigger_shape.shape = box
			trigger_shape.position = Vector3(0, 1.0, 0)
			trigger.add_child(trigger_shape)
			car.add_child(trigger)
			trigger.body_entered.connect(car.on_body_entered)
			car.row = root
			root.add_child(car)
			root.cars.append(car)
	# Watches for trucks near the row, to pop the cars back up when it is clear.
	var near := Area3D.new()
	near.name = "Near"
	near.collision_layer = 0
	near.collision_mask = 2
	near.monitorable = false
	var sphere := SphereShape3D.new()
	sphere.radius = POP_CLEAR
	var near_shape := CollisionShape3D.new()
	near_shape.shape = sphere
	near_shape.position = Vector3(total / 2.0, 0, 0)
	near.add_child(near_shape)
	root.add_child(near)
	root.near = near
	return root


## A boxy, dented old car lying across the road: its length along local Z,
## its width along X, wheels at the corners. Mismatched door and bonnet
## colours, a cabin with dull windows. No grille, badge or lights.
static func junk_car_mesh(rng: RandomNumberGenerator, length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := BODY_COLORS[rng.randi() % BODY_COLORS.size()]
	var odd := BODY_COLORS[rng.randi() % BODY_COLORS.size()].darkened(0.1)
	var rust := Color("8a4b2a")
	var glass := Color("5c6b73")
	var hw := width / 2.0
	var hl := length / 2.0
	# Lower body in three panels (bonnet end, middle, boot end), each a
	# slightly different height, and a dented roof cabin.
	_box(st, Vector3(0, 0.45, -hl * 0.62), Vector3(hw, 0.27, hl * 0.38), odd if rng.randf() < 0.5 else body, rng)
	_box(st, Vector3(0, 0.47, 0), Vector3(hw, 0.29, hl * 0.25), body, rng)
	_box(st, Vector3(0, 0.44, hl * 0.62), Vector3(hw, 0.26, hl * 0.38), body, rng)
	_box(st, Vector3(0, 0.98, 0.05), Vector3(hw * 0.86, 0.24, hl * 0.42), body.darkened(0.08), rng)
	_box(st, Vector3(hw * 0.87, 0.98, 0.05), Vector3(0.02, 0.17, hl * 0.36), glass, rng)
	_box(st, Vector3(-hw * 0.87, 0.98, 0.05), Vector3(0.02, 0.17, hl * 0.36), glass, rng)
	# A rust patch and a dent on top.
	_box(st, Vector3(hw * 0.3, 0.74, hl * 0.5), Vector3(hw * 0.35, 0.02, hl * 0.2), rust, rng)
	for end: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			_box(st, Vector3(side * (hw - 0.05), 0.22, end * hl * 0.66), Vector3(0.12, 0.22, 0.24), Color("2b2f3a"), rng)
	return st.commit()


static func _box(st: SurfaceTool, centre: Vector3, half: Vector3, color: Color, rng: RandomNumberGenerator) -> void:
	var dent := rng.randf_range(0.0, 0.05)
	for axis in 3:
		for sgn: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			v[(axis + 2) % 3] = half[(axis + 2) % 3]
			var c := centre + n * half[axis]
			var quad := [c - u - v, c + u - v, c + u + v, c - u + v]
			if axis == 1 and sgn > 0.0:
				quad[2] = quad[2] - Vector3.UP * dent
			var shade := 1.0 - 0.06 * float(axis)
			_quad(st, quad, n, [], color * Color(shade, shade, shade))


static func _quad(st: SurfaceTool, quad: Array, normal: Vector3, heights: Array, color := Color(-1, 0, 0)) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	var geometric: Vector3 = ((quad[1] as Vector3) - (quad[0] as Vector3)).cross((quad[2] as Vector3) - (quad[0] as Vector3))
	if geometric.dot(normal) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		if color.r >= 0.0:
			st.set_color(color)
		else:
			st.set_color(Color(clampf(float(heights[i]) / 0.45, 0.0, 1.0), 0, 0))
		st.set_normal(normal)
		st.set_uv(Vector2((quad[i] as Vector3).x, (quad[i] as Vector3).z))
		st.add_vertex(quad[i])


## The built row: pops crushed cars back up once the bed is clear.
class _CrushRow extends Node3D:
	var feature: TrackCrushCars
	var track: Track
	var cars: Array = []
	var near: Area3D
	var _clear_for := 0.0

	func _physics_process(delta: float) -> void:
		var busy := false
		for body in near.get_overlapping_bodies():
			if TrackFeature.car_from(body):
				busy = true
				break
		_clear_for = 0.0 if busy else _clear_for + delta
		if _clear_for >= TrackCrushCars.POP_DELAY:
			for car in cars:
				if car.crushed:
					car.pop_up()

	## How many cars are folded flat now (for tests).
	func crushed_count() -> int:
		var n := 0
		for car in cars:
			n += 1 if car.crushed else 0
		return n


## One junk car: folds flat when a truck first rolls onto it.
class _JunkCar extends Node3D:
	var model: MeshInstance3D
	var row: _CrushRow
	var crushed := false
	var _tween: Tween

	func on_body_entered(body: Node3D) -> void:
		var car := TrackFeature.car_from(body)
		if car == null or crushed:
			return
		crushed = true
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(model, "scale", Vector3(1.08, TrackCrushCars.CRUSHED, 1.04), 0.12) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_puff()
		car.fx.emit(&"crush", clampf(absf(car.forward_speed) / maxf(car.get_max_speed(), 0.1), 0.4, 1.0))
		if row and row.track:
			row.track.crushed.emit(car)

	func pop_up() -> void:
		crushed = false
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(model, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	## A soft puff of dust, a few slow particles that fade (no flash).
	func _puff() -> void:
		var count := maxi(roundi(14 * Quality.preset()["effects"]), 3)
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.amount = count
		p.lifetime = 1.1
		p.explosiveness = 0.9
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.8, 0.2, 1.6)
		p.direction = Vector3.UP
		p.spread = 70.0
		p.gravity = Vector3(0, -1.0, 0)
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 2.6
		p.damping_min = 1.0
		p.damping_max = 2.0
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.5
		var fade := Gradient.new()
		fade.set_color(0, Color(0.78, 0.62, 0.46, 0.7))
		fade.set_color(1, Color(0.78, 0.62, 0.46, 0.0))
		p.color_ramp = fade
		var puff := QuadMesh.new()
		puff.size = Vector2(1.0, 1.0)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		puff.material = mat
		p.mesh = puff
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = Vector3(0, 0.6, 0)
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)
