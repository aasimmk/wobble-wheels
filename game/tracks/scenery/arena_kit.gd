class_name ArenaKit
extends Resource
## The stadium bowl round a monster truck arena (arena plan, A3). A
## WorldTheme points at one; Track builds it after its walls, dressing, start
## area and features. Everything sits outside the walls:
##
## - Stands: tiers on all four sides of a rectangle `setback` metres beyond
##   the walls (so a truck landing by the wall never meets them), one mesh
##   per side, with a back wall and a roof with flags along its edge.
## - Crowd: low-poly fans in one MultiMesh waving on a shared clock
##   (game/tracks/start/crowd.gdshader). Low quality paints them flat on a strip
##   instead (arena_crowd.gdshader), one draw call.
## - Floodlight towers at the corners, their lamp heads glowing. No real
##   lights: the theme's sun and ambient carry the light, so split-screen
##   stays inside its budget.
## - Overhead: open air, or a dome whose roof is at least MIN_ROOF metres up.
## - One big screen above the stands at one end, looping a picture of a
##   truck in the air: no text, no flashing.
## - Optional: a blimp circling high above an open-air arena, a windmill
##   behind the stands.
##
## Decoration only: no collision anywhere, and the road, walls and every
## Track query stay exactly as the track built them.

## Lowest a dome roof may be, metres: far above the chase camera's 3.3 m
## ceiling and any jump arc.
const MIN_ROOF := 25.0
## Gap left at each corner of the stands for the floodlight towers.
const CORNER_GAP := 9.0
const SEAT_SPACING := 0.8
const SKIRT_HEIGHT := 1.0
const ROOF_RISE := 3.4
const FLAG_SPACING := 14.0
const FLAG_LENGTH := 1.6
const FLAG_HEIGHT := 1.0
## The crowd stops drawing beyond this distance (metres).
const CROWD_RANGE := 170.0
## The blimp circles this high (ambient life plan A3: never below 12 m over
## the road) and this slowly (radians per second).
const BLIMP_HEIGHT := 46.0
const BLIMP_SPEED := 0.05
const SHIRTS: Array[Color] = [
	Color("f4a261"), Color("e9c46a"), Color("2a9d8f"), Color("8ecae6"),
	Color("a7c957"), Color("cdb4db"), Color("ffafcc"), Color("f6bd60"),
	Color("90be6d"), Color("ffffff"), Color("9d79bc"), Color("f28482"),
]

@export_group("Stands")
## Metres from the wall line to the front of the stands.
@export var setback := 6.5
@export_range(1, 4) var tiers := 3
@export var tier_depth := 2.2
@export var tier_rise := 1.1
## Tier colours, alternating.
@export var stand_colors := PackedColorArray([Color("e9e5dc"), Color("d6cfc2")])
## Front skirt, posts, roof trim and tower poles.
@export var trim_color := Color("c0392b")
@export var roof_color := Color("f1faee")
@export var back_color := Color("8d99ae")
## Fans in a seat that is left empty, 0..1.
@export_range(0.0, 0.6) var empty_seats := 0.12
@export var flag_colors := PackedColorArray([Color("ffb703"), Color("2a9d8f"), Color("fb8500"), Color("f15bb5")])

@export_group("Floodlights")
@export var floodlights := true
@export var tower_height := 22.0
## Colours of the glowing lamp heads, one per tower in turn.
@export var lamp_colors := PackedColorArray([Color("fff4d6")])
@export var lamp_energy := 1.2

@export_group("Overhead")
## A dome over the whole bowl instead of open air.
@export var dome := false
## Height of the dome's top above the floor, metres (at least MIN_ROOF).
@export var dome_height := 32.0
@export var dome_color := Color("dfe8ef")
@export var dome_rib_color := Color("8fa3b8")
## A blimp circling high above (open-air arenas only).
@export var blimp := false
@export var blimp_colors := PackedColorArray([Color("f1faee"), Color("e76f51")])

@export_group("Big screen")
@export var big_screen := true
## The screen's sky, ground and truck colours.
@export var screen_sky := Color("8ecae6")
@export var screen_ground := Color("b5653a")
@export var screen_truck := Color("f4a261")

@export_group("Extras")
## A windmill behind the stands (Stomp Ranch).
@export var windmill := false


## Builds the bowl under a new "Arena" node of `track`. Returns that node.
func build(track: Track) -> Node3D:
	var root := Node3D.new()
	root.name = "Arena"
	track.add_child(root)
	var rect := floor_rect(track)
	var seats: Array[Transform3D] = []
	var strips := SurfaceTool.new()
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flag_spots: Array[Transform3D] = []
	for side in 4:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_build_side(st, rect, side, seats, strips, flag_spots)
		_add_mesh(root, "Stand%d" % side, st, _vertex_material(), true)
	var spots := PackedVector3Array()
	for t in seats:
		spots.append(t.origin)
	# Where every fan sits, for scenery_smoke (the headless renderer keeps no
	# MultiMesh instance data).
	root.set_meta("seats", spots)
	if Quality.crowd_scale() > 0.0:
		_build_crowd(root, seats)
	else:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://game/tracks/arena/arena_crowd.gdshader")
		_add_mesh(root, "PaintedCrowd", strips, paint, false)
	_build_flags(root, flag_spots)
	if floodlights:
		_build_towers(root, rect)
	if big_screen:
		_build_screen(root, rect, track)
	if dome:
		_build_dome(root, rect)
	elif blimp:
		_build_blimp(root, rect)
	if windmill:
		_build_windmill(root, rect, track)
	return root


## The rectangle (x, z) the walls enclose, grown by `setback`: the front
## line of the stands.
func floor_rect(track: Track) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for tops in track.wall_tops:
		for p in tops:
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	lo -= Vector2(setback, setback)
	hi += Vector2(setback, setback)
	return Rect2(lo, hi - lo)


## Depth of the stands from their front line to the back wall, metres.
func stand_depth() -> float:
	return tiers * tier_depth + 0.6


## Height of the roof above the floor, metres.
func roof_height() -> float:
	return SKIRT_HEIGHT + tiers * tier_rise + ROOF_RISE


## One side of the stands: 0 the -Z side, 1 +Z, 2 -X, 3 +X. Each runs
## between the corner gaps, facing the floor.
func _side_frame(rect: Rect2, side: int) -> Dictionary:
	var lo := rect.position
	var hi := rect.end
	match side:
		0:
			return {a = Vector3(lo.x, 0, lo.y), b = Vector3(hi.x, 0, lo.y), out = Vector3(0, 0, -1)}
		1:
			return {a = Vector3(hi.x, 0, hi.y), b = Vector3(lo.x, 0, hi.y), out = Vector3(0, 0, 1)}
		2:
			return {a = Vector3(lo.x, 0, hi.y), b = Vector3(lo.x, 0, lo.y), out = Vector3(-1, 0, 0)}
		_:
			return {a = Vector3(hi.x, 0, lo.y), b = Vector3(hi.x, 0, hi.y), out = Vector3(1, 0, 0)}


func _build_side(st: SurfaceTool, rect: Rect2, side: int, seats: Array[Transform3D], strips: SurfaceTool, flag_spots: Array[Transform3D]) -> void:
	var f := _side_frame(rect, side)
	var out: Vector3 = f.out
	var along: Vector3 = (f.b - f.a).normalized()
	var a: Vector3 = f.a + along * CORNER_GAP
	var b: Vector3 = f.b - along * CORNER_GAP
	var length := a.distance_to(b)
	if length < 4.0:
		return
	var mid := (a + b) / 2.0
	var half := length / 2.0
	# Padded skirt along the front.
	_box(st, mid + out * 0.2 + Vector3.UP * SKIRT_HEIGHT / 2.0, along, out, Vector3(half, SKIRT_HEIGHT / 2.0, 0.2), trim_color)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + side
	for k in tiers:
		var top := SKIRT_HEIGHT + (k + 1) * tier_rise
		var depth_mid := 0.4 + (k + 0.5) * tier_depth
		_box(st, mid + out * depth_mid + Vector3.UP * top / 2.0, along, out,
			Vector3(half, top / 2.0, tier_depth / 2.0), stand_colors[k % stand_colors.size()])
		# Seats along the tier, a little in from its front edge.
		var row := mid + out * (0.4 + k * tier_depth + tier_depth * 0.45) + Vector3.UP * top
		var count := floori(length / SEAT_SPACING)
		for s in count:
			if rng.randf() < empty_seats:
				continue
			var u := -half + (s + 0.5) * length / count + rng.randf_range(-0.1, 0.1)
			var facing := -out.rotated(Vector3.UP, rng.randf_range(-0.25, 0.25))
			var basis := Basis(Vector3.UP.cross(facing), Vector3.UP, facing).scaled(Vector3.ONE * rng.randf_range(1.0, 1.25))
			seats.append(Transform3D(basis, row + along * u + out * rng.randf_range(-0.15, 0.15)))
		# The flat crowd strip for Low: a band standing on the tier, facing in.
		_strip(strips, row - along * half, row + along * half, -out, 1.5, k)
	var depth := stand_depth()
	var roof_y := roof_height()
	# Back wall from the ground to the roof.
	_box(st, mid + out * (depth + 0.2) + Vector3.UP * roof_y / 2.0, along, out, Vector3(half + 0.3, roof_y / 2.0, 0.2), back_color)
	# End walls.
	for end: float in [-1.0, 1.0]:
		_box(st, mid + along * end * (half + 0.15) + out * depth / 2.0 + Vector3.UP * roof_y / 2.0, along, out,
			Vector3(0.15, roof_y / 2.0, depth / 2.0 + 0.2), back_color.darkened(0.1))
	# Roof over the back half of the stands, on posts, with a trim edge.
	var roof_front := depth * 0.35
	_box(st, mid + out * (roof_front + depth + 0.4) / 2.0 + Vector3.UP * roof_y, along, out,
		Vector3(half + 0.3, 0.18, (depth + 0.4 - roof_front) / 2.0), roof_color)
	_box(st, mid + out * roof_front + Vector3.UP * (roof_y - 0.1), along, out, Vector3(half + 0.3, 0.3, 0.12), trim_color)
	var posts := maxi(roundi(length / 16.0), 2)
	for p in posts + 1:
		var u := -half + p * length / posts
		var foot := mid + along * u + out * roof_front
		var low := SKIRT_HEIGHT + tier_rise * clampf(floorf((roof_front - 0.4) / tier_depth) + 1.0, 1.0, tiers)
		_box(st, foot + Vector3.UP * (low + roof_y) / 2.0, along, out, Vector3(0.12, (roof_y - low) / 2.0, 0.12), trim_color)
	# Flag poles along the roof's front edge.
	var flags := maxi(floori(length / FLAG_SPACING), 1)
	for p in flags:
		var u := -half + (p + 0.5) * length / flags
		var foot := mid + along * u + out * roof_front + Vector3.UP * roof_y
		_box(st, foot + Vector3.UP * 1.3, along, out, Vector3(0.06, 1.3, 0.06), Color("dcdcdc"))
		flag_spots.append(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), foot + Vector3.UP * 2.6 + along * 0.06))


## A vertical band from `a` to `b`, `height` tall, its face looking along
## `facing`. UV: (metres along, 0 at the top .. 1 at the bottom); vertex
## colour red holds the tier, for the painted crowd.
func _strip(st: SurfaceTool, a: Vector3, b: Vector3, facing: Vector3, height: float, tier: int) -> void:
	var span := a.distance_to(b)
	var up := Vector3.UP * height
	var tint := Color(float(tier) / 4.0, 0.0, 0.0)
	var verts := [a + up, b + up, b, a + up, b, a]
	var uvs := [Vector2(0, 0), Vector2(span, 0), Vector2(span, 1), Vector2(0, 0), Vector2(span, 1), Vector2(0, 1)]
	var geometric := (b - a).cross(-up)
	var order := [0, 1, 2, 3, 4, 5] if geometric.dot(facing) < 0.0 else [0, 2, 1, 3, 5, 4]
	for i in order:
		st.set_color(tint)
		st.set_normal(facing)
		st.set_uv(uvs[i])
		st.add_vertex(verts[i])


func _build_crowd(root: Node3D, seats: Array[Transform3D]) -> void:
	var keep := Quality.crowd_scale()
	var kept: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for t in seats:
		if rng.randf() < keep:
			kept.append(t)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	# White instance colours: the Compatibility renderer reads vertex COLOR as
	# black on a MultiMesh without them.
	multimesh.use_colors = true
	multimesh.mesh = spectator_mesh()
	multimesh.instance_count = kept.size()
	for i in kept.size():
		multimesh.set_instance_transform(i, kept[i])
		multimesh.set_instance_color(i, Color.WHITE)
		var shirt: Color = SHIRTS[rng.randi() % SHIRTS.size()]
		var lin := shirt.srgb_to_linear()
		multimesh.set_instance_custom_data(i, Color(lin.r, lin.g, lin.b, rng.randf()))
	var material := ShaderMaterial.new()
	material.shader = load("res://game/tracks/start/crowd.gdshader")
	var crowd := MultiMeshInstance3D.new()
	crowd.name = "Crowd"
	crowd.multimesh = multimesh
	crowd.material_override = material
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.visibility_range_end = CROWD_RANGE
	root.add_child(crowd)


## A blocky fan about 1.45 m tall facing +Z, feet at the origin, coloured
## for crowd.gdshader: red shirt, green waving arms, blue head, black legs.
static func spectator_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := Vector3.RIGHT
	var z := Vector3.BACK
	_box(st, Vector3(0, 0.25, 0), x, z, Vector3(0.18, 0.25, 0.11), Color.BLACK)
	_box(st, Vector3(0, 0.74, 0), x, z, Vector3(0.22, 0.25, 0.13), Color.RED)
	_box(st, Vector3(0, 1.14, 0.01), x, z, Vector3(0.15, 0.15, 0.15), Color.BLUE)
	for side: float in [-1.0, 1.0]:
		_box(st, Vector3(side * 0.28, 1.17, 0), x, z, Vector3(0.06, 0.25, 0.06), Color.GREEN)
	return st.commit()


func _build_flags(root: Node3D, spots: Array[Transform3D]) -> void:
	if spots.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _flag_mesh()
	multimesh.instance_count = spots.size()
	for i in spots.size():
		multimesh.set_instance_transform(i, spots[i])
		var lin := flag_colors[i % flag_colors.size()].srgb_to_linear()
		multimesh.set_instance_custom_data(i, Color(lin.r, lin.g, lin.b, 0.0))
	var material := ShaderMaterial.new()
	material.shader = load("res://game/tracks/start/flag.gdshader")
	material.set_shader_parameter("flag_length", FLAG_LENGTH)
	var flags := MultiMeshInstance3D.new()
	flags.name = "RoofFlags"
	flags.multimesh = multimesh
	flags.material_override = material
	flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flags)


static func _flag_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var u0 := float(i) / 8.0
		var u1 := float(i + 1) / 8.0
		var corners := [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			var c: Vector2 = corners[k]
			st.set_normal(Vector3.BACK)
			st.set_uv(c)
			st.add_vertex(Vector3(c.x * FLAG_LENGTH, -c.y * FLAG_HEIGHT, 0.0))
	return st.commit()


## A tall pole at each corner with a tilted panel of glowing lamps facing
## the middle of the floor.
func _build_towers(root: Node3D, rect: Rect2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heads := SurfaceTool.new()
	heads.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(rect.get_center().x, 0, rect.get_center().y)
	var inset := stand_depth() * 0.5
	var corners := [Vector2(rect.position.x - inset, rect.position.y - inset), Vector2(rect.end.x + inset, rect.position.y - inset),
		Vector2(rect.end.x + inset, rect.end.y + inset), Vector2(rect.position.x - inset, rect.end.y + inset)]
	for k in corners.size():
		var c: Vector2 = corners[k]
		var foot := Vector3(c.x, 0, c.y)
		var to_mid := (centre - foot)
		to_mid.y = 0.0
		to_mid = to_mid.normalized()
		var side := to_mid.cross(Vector3.UP)
		_box(st, foot + Vector3.UP * tower_height / 2.0, side, to_mid, Vector3(0.35, tower_height / 2.0, 0.35), trim_color.darkened(0.2))
		_box(st, foot + Vector3.UP * 0.4, side, to_mid, Vector3(0.9, 0.4, 0.9), back_color)
		# The lamp frame and its glowing face, tilted down toward the floor.
		var head := foot + Vector3.UP * (tower_height + 1.6) + to_mid * 0.6
		var tilt := Basis(side, -0.45)
		var face := tilt * to_mid
		var up := tilt * Vector3.UP
		_box(st, head - face * 0.3, side, to_mid, Vector3(2.6, 1.9, 0.25), Color("3d4250"))
		var lamp := lamp_colors[k % lamp_colors.size()]
		for row in 3:
			for col in 4:
				var at := head + side * (-1.95 + col * 1.3) + up * (-1.2 + row * 1.2)
				_quad_face(heads, at, side * 0.5, up * 0.45, face, lamp)
	_add_mesh(root, "Towers", st, _vertex_material(), true)
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.emission_enabled = true
	glow.emission = Color.WHITE
	glow.emission_energy_multiplier = lamp_energy
	glow.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_add_mesh(root, "Lamps", heads, glow, false)


## The big screen on posts above the stands at the end the start straight
## heads for, so racers see it from the grid.
func _build_screen(root: Node3D, rect: Rect2, track: Track) -> void:
	var heading := track.tangents[0]
	var side := 3 if absf(heading.x) >= absf(heading.z) and heading.x > 0.0 else \
		(2 if absf(heading.x) >= absf(heading.z) else (1 if heading.z > 0.0 else 0))
	var f := _side_frame(rect, side)
	var out: Vector3 = f.out
	var along: Vector3 = (f.b - f.a).normalized()
	var mid: Vector3 = (f.a + f.b) / 2.0 + out * (stand_depth() + 1.2)
	var width := 16.0
	var height := 9.0
	var bottom := roof_height() + 1.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for end: float in [-1.0, 1.0]:
		_box(st, mid + along * end * width * 0.35 + Vector3.UP * (bottom + 1.0) / 2.0, along, out,
			Vector3(0.3, (bottom + 1.0) / 2.0, 0.3), back_color.darkened(0.2))
	_box(st, mid + out * 0.35 + Vector3.UP * (bottom + height / 2.0), along, out,
		Vector3(width / 2.0 + 0.5, height / 2.0 + 0.5, 0.3), Color("23262f"))
	_add_mesh(root, "ScreenFrame", st, _vertex_material(), true)
	var picture := SurfaceTool.new()
	picture.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := mid + Vector3.UP * (bottom + height / 2.0)
	var v := Vector3.UP * height / 2.0
	# The viewer on the floor looks along +out; this is their right.
	var right := out.cross(Vector3.UP)
	var corners := [centre - right * width / 2.0 + v, centre + right * width / 2.0 + v,
		centre + right * width / 2.0 - v, centre - right * width / 2.0 - v]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var normal := -out
	var geometric: Vector3 = ((corners[1] as Vector3) - (corners[0] as Vector3)).cross((corners[2] as Vector3) - (corners[0] as Vector3))
	var order := [0, 1, 2, 0, 2, 3] if geometric.dot(normal) < 0.0 else [0, 2, 1, 0, 3, 2]
	for i: int in order:
		picture.set_normal(normal)
		picture.set_uv(uvs[i])
		picture.add_vertex(corners[i])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/arena/big_screen.gdshader")
	mat.set_shader_parameter("sky", screen_sky)
	mat.set_shader_parameter("ground", screen_ground)
	mat.set_shader_parameter("truck", screen_truck)
	var mesh := MeshInstance3D.new()
	mesh.name = "BigScreen"
	mesh.mesh = picture.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)


## An ellipsoid dome over the whole bowl, seen from inside: pale panels with
## darker ribs. No shadow, so the floor keeps the theme's light.
func _build_dome(root: Node3D, rect: Rect2) -> void:
	var height := maxf(dome_height, MIN_ROOF)
	var reach := rect.size / 2.0 + Vector2.ONE * (stand_depth() + 2.0)
	var radii := reach * 1.45
	var mesh := open_dome_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/arena/dome.gdshader")
	mat.set_shader_parameter("panel_color", dome_color)
	mat.set_shader_parameter("rib_color", dome_rib_color)
	var node := MeshInstance3D.new()
	node.name = "Dome"
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	node.scale = Vector3(radii.x, height, radii.y)
	root.add_child(node)


## A unit hemisphere shell (radius 1, base at y = 0) with no floor. Godot's
## hemisphere SphereMesh closes its base with a flat disk facing down; the
## dome culls front faces, so that disk showed from above and covered the
## ground at y = 0 in rib colour, fighting it for depth (Frost Dome's infield).
static func open_dome_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.is_hemisphere = true
	sphere.radial_segments = 48
	sphere.rings = 16
	var arrays := sphere.get_mesh_arrays()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		var cap := true
		for k in 3:
			if normals[indices[i + k]].y > -0.99:
				cap = false
		if not cap:
			kept.append_array([indices[i], indices[i + 1], indices[i + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A small blimp circling slowly high over the bowl, plain colours, no
## writing. It moves on its own clock in _process.
func _build_blimp(root: Node3D, rect: Rect2) -> void:
	var pivot := _Spinner.new()
	pivot.name = "Blimp"
	pivot.speed = BLIMP_SPEED
	pivot.position = Vector3(rect.get_center().x, BLIMP_HEIGHT, rect.get_center().y)
	root.add_child(pivot)
	var body := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 16
	shape.rings = 8
	body.mesh = shape
	body.scale = Vector3(2.6, 2.6, 9.0)
	var radius := minf(rect.size.x, rect.size.y) * 0.5
	body.position = Vector3(radius, 0, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = blimp_colors[0]
	mat.roughness = 0.6
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(body)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := blimp_colors[1 % blimp_colors.size()]
	_box(st, Vector3(radius, -2.9, -1.0), Vector3.RIGHT, Vector3.BACK, Vector3(0.7, 0.45, 1.6), trim)
	for fin in 4:
		var a := fin * PI / 2.0
		var d := Vector3(cos(a), sin(a), 0.0)
		var span := Vector3(-sin(a), cos(a), 0.0)
		_box(st, Vector3(radius, 0, 7.4) + d * 2.4, span, Vector3.BACK, Vector3(0.12, 1.4, 1.2), trim)
	_add_mesh(pivot, "Trim", st, _vertex_material(), false)


## A windmill standing behind the stands on the side away from the screen.
func _build_windmill(root: Node3D, rect: Rect2, track: Track) -> void:
	var heading := track.tangents[0]
	var at := Vector3(rect.get_center().x, 0, rect.position.y - stand_depth() - 14.0)
	if absf(heading.z) > absf(heading.x):
		at = Vector3(rect.position.x - stand_depth() - 14.0, 0, rect.get_center().y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color("a8754b")
	for k in 4:
		var h := 4.0 + k * 4.0
		var w := 2.2 - k * 0.35
		_box(st, at + Vector3.UP * h, Vector3.RIGHT, Vector3.BACK, Vector3(w, 2.0, w), wood.lightened(0.05 * k))
	_box(st, at + Vector3.UP * 20.8, Vector3.RIGHT, Vector3.BACK, Vector3(1.4, 0.8, 1.4), Color("c0392b"))
	_add_mesh(root, "Windmill", st, _vertex_material(), true)
	var hub := _Spinner.new()
	hub.name = "Sails"
	hub.speed = 0.6
	hub.axis = Vector3.BACK
	var to_floor := Vector3(rect.get_center().x, 0, rect.get_center().y) - at
	to_floor.y = 0.0
	hub.position = at + Vector3.UP * 20.8 + to_floor.normalized() * 1.6
	hub.basis = Basis.looking_at(-to_floor.normalized(), Vector3.UP)
	root.add_child(hub)
	var sails := SurfaceTool.new()
	sails.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := k * PI / 2.0
		var d := Vector3(cos(a), sin(a), 0.0)
		var span := Vector3(-sin(a), cos(a), 0.0)
		_box(sails, d * 4.2, d, Vector3.BACK, Vector3(3.8, 0.12, 0.1), Color("f1faee"))
		_box(sails, d * 4.6 + span * 0.6, d, Vector3.BACK, Vector3(3.0, 0.55, 0.05), Color("e9e5dc"))
	_add_mesh(hub, "Mesh", sails, _vertex_material(), false)


# --- Mesh building -----------------------------------------------------------

## Turns about its own `axis` (local) at `speed` radians a second.
class _Spinner extends Node3D:
	var speed := 0.1
	var axis := Vector3.UP

	func _process(delta: float) -> void:
		rotate_object_local(axis, speed * delta)


## A box with half extents `half` along x_axis, straight up and z_axis
## (x_axis and z_axis level; for a tilted box pass any two at right angles).
static func _box(st: SurfaceTool, centre: Vector3, x_axis: Vector3, z_axis: Vector3, half: Vector3, color: Color) -> void:
	var ax := x_axis.normalized() * half.x
	var az := z_axis.normalized() * half.z
	var ay := az.cross(ax).normalized() * half.y
	if ay.y < 0.0:
		ay = -ay
	for axis: Vector3 in [ax, ay, az]:
		for sign_: float in [-1.0, 1.0]:
			var n := axis * sign_
			var others: Array[Vector3] = []
			for other: Vector3 in [ax, ay, az]:
				if other != axis:
					others.append(other)
			var c := centre + n
			var u := others[0]
			var v := others[1]
			_quad(st, c - u - v, c + u - v, c + u + v, c - u + v, n.normalized(), color)


## A flat rectangle centred on `at`, half sizes `u` and `v`, facing `normal`.
static func _quad_face(st: SurfaceTool, at: Vector3, u: Vector3, v: Vector3, normal: Vector3, color: Color) -> void:
	var lift := normal * 0.02
	_quad(st, at - u - v + lift, at + u - v + lift, at + u + v + lift, at - u + v + lift, normal, color)


static func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, normal: Vector3, color: Color) -> void:
	var geometric := (p1 - p0).cross(p2 - p0)
	# Godot treats clockwise triangles (seen from the front) as front faces.
	var order: Array[Vector3] = [p0, p1, p2, p0, p2, p3]
	if geometric.dot(normal) > 0.0:
		order = [p0, p2, p1, p0, p3, p2]
	st.set_color(color)
	st.set_normal(normal)
	for p in order:
		st.add_vertex(p)


static func _vertex_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.7
	return mat


static func _add_mesh(parent: Node3D, mesh_name: String, st: SurfaceTool, material: Material, shadows: bool) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = mesh_name
	mesh.mesh = st.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh
