class_name BoostBottle
extends Node3D
## A toy nitro bottle floating over a boost pad, so a child sees at a glance
## that the pad gives a boost: a canister standing like a rocket lifting off,
## leaning a little the way to go, with fins at the bottom, a big lightning
## bolt on each side and a glowing flame out of the nozzle. Standing up, its
## side faces the chase camera from every angle (lying along the road it was
## only a disc seen end-on). It spins slowly so the bolts come round, and the
## flame breathes in length (shape only, never brightness).
##
## Purely visual: it has no collision, and the pad's Area3D still gives the
## boost. pop() squashes it and makes the flame roar when a car takes the
## boost. It floats about 0.3 to 2.2 m above the road, below the chase
## camera, which rides about 2.3 m above the car.

const BODY := Color("7b5cff")
const BODY_DARK := Color("5b3fd6")
const BAND := Color("ffd23f")
const BOLT := Color("ffd23f")
const NOSE := Color("fbf8ef")
const NOZZLE := Color("4a4f5c")
const FLAME_CORE := Color("fff3a0")
const FLAME_TIP := Color("ff9a2e")
const HOVER := 1.15
## The mesh is built 1.1 m tall; this makes the canister about 1.2 m.
const SIZE := 1.1
const SPIN := 1.4
## Forward lean, radians.
const LEAN := 0.2
const BOB := 0.1

static var _body_mesh: ArrayMesh
static var _flame_mesh: ArrayMesh
static var _body_material: StandardMaterial3D
static var _flame_material: StandardMaterial3D

var _pivot: Node3D
var _spin: Node3D
var _flame: MeshInstance3D
var _tween: Tween
var _time := 0.0
var _roar := 1.0


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.position.y = HOVER
	add_child(_pivot)
	# Lean the nose a little down the road (-Z).
	var tilt := Node3D.new()
	tilt.rotation.x = -LEAN
	tilt.scale = Vector3.ONE * SIZE
	_pivot.add_child(tilt)
	_spin = Node3D.new()
	tilt.add_child(_spin)
	var body := MeshInstance3D.new()
	body.name = "Bottle"
	body.mesh = body_mesh()
	body.material_override = body_material()
	body.visibility_range_end = 160.0
	_spin.add_child(body)
	_flame = MeshInstance3D.new()
	_flame.name = "Flame"
	_flame.mesh = flame_mesh()
	_flame.material_override = flame_material()
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.visibility_range_end = 160.0
	_flame.position.y = -0.1
	tilt.add_child(_flame)
	# Spread the phase so two pads in view don't move in lockstep.
	_time = fmod(absf(global_position.x * 0.37 + global_position.z * 0.23), TAU)


func _process(delta: float) -> void:
	_time += delta
	_spin.rotation.y = _time * SPIN
	_pivot.position.y = HOVER + sin(_time * 2.0) * BOB
	var breathe := 1.0 + 0.12 * sin(_time * 9.0)
	_flame.scale = Vector3(1.0, breathe * _roar, 1.0)


## Squash and spring back, and the flame roars out then settles. Retriggering
## restarts it, so it always ends at rest.
func pop() -> void:
	if _tween:
		_tween.kill()
	_pivot.scale = Vector3(1.3, 0.75, 1.3)
	_roar = 1.4
	_tween = create_tween().set_parallel()
	_tween.tween_property(_pivot, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_roar", 1.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The canister standing along +Y from its nozzle (y = -0.1) to its nose (y = 1.0),
## 0.4 m in radius, with four fins and a bolt on the +Z and -Z faces.
## Flat faces with sRGB vertex colours, about 400 triangles.
static func body_mesh() -> ArrayMesh:
	if _body_mesh:
		return _body_mesh
	var st := PropMeshes._begin()
	var sides := 10
	var r := 0.4
	PropMeshes._frustum(st, Vector3(0, -0.1, 0), r * 0.55, r * 0.45, 0.1, sides, NOZZLE, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.0, 0), r * 0.8, r, 0.08, sides, BODY_DARK, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.08, 0), r * 1.02, r * 1.02, 0.07, sides, BAND, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.15, 0), r, r, 0.57, sides, BODY, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.72, 0), r * 1.02, r * 1.02, 0.06, sides, BAND, 0.0)
	PropMeshes._frustum(st, Vector3(0, 0.78, 0), r, 0.0, 0.24, sides, NOSE, 0.0)
	# Rocket fins at the back, between the bolts.
	for k in 4:
		var angle := TAU * (k + 0.5) / 4.0
		var dir := Vector3(cos(angle), 0, sin(angle))
		var across := Vector3(-dir.z, 0, dir.x)
		var root_a := dir * r * 0.9 + Vector3(0, 0.02, 0)
		var root_b := dir * r * 0.9 + Vector3(0, 0.34, 0)
		var tip := dir * (r + 0.24) + Vector3(0, -0.06, 0)
		var tip_b := dir * (r + 0.24) + Vector3(0, 0.08, 0)
		for s: float in [1.0, -1.0]:
			var off := across * 0.012 * s
			PropMeshes._quad(st, root_a + off, root_b + off, tip_b + off, tip + off, BAND, across * s)
	# A big lightning bolt on the +Z and -Z faces, its point towards the nose.
	var lift := r * cos(PI / sides) + 0.012
	var bolt: Array[Vector2] = [
		Vector2(0.25, 1.0), Vector2(-0.5, 0.38), Vector2(0.0, 0.43),
		Vector2(-0.3, 0.0), Vector2(0.5, 0.62), Vector2(0.05, 0.57)]
	for side: float in [1.0, -1.0]:
		var v: Array[Vector3] = []
		for p in bolt:
			v.append(Vector3(p.x * 0.24 * side, 0.71 - p.y * 0.54, lift * side))
		var out := Vector3(0, 0, side)
		PropMeshes._tri(st, v[0], v[1], v[2], BOLT, 0.0, out)
		PropMeshes._tri(st, v[0], v[2], v[5], BOLT, 0.0, out)
		PropMeshes._tri(st, v[5], v[2], v[3], BOLT, 0.0, out)
		PropMeshes._tri(st, v[5], v[3], v[4], BOLT, 0.0, out)
	_body_mesh = st.commit()
	return _body_mesh


## The flame out of the nozzle along -Y: pale yellow at the nozzle, orange at
## the point. Built from y = 0 down, and placed at the nozzle (y = -0.1), so
## scaling it in Y stretches it away from the nozzle.
static func flame_mesh() -> ArrayMesh:
	if _flame_mesh:
		return _flame_mesh
	var st := PropMeshes._begin()
	PropMeshes._frustum(st, Vector3(0, -0.6, 0), 0.0, 0.15, 0.38, 7, FLAME_TIP, 0.0)
	PropMeshes._frustum(st, Vector3(0, -0.22, 0), 0.15, 0.17, 0.22, 7, FLAME_CORE, 0.0)
	_flame_mesh = st.commit()
	return _flame_mesh


static func body_material() -> StandardMaterial3D:
	if _body_material:
		return _body_material
	_body_material = StandardMaterial3D.new()
	_body_material.vertex_color_use_as_albedo = true
	_body_material.vertex_color_is_srgb = true
	_body_material.roughness = 0.4
	return _body_material


## Unshaded, so the flame looks lit from inside on every preset.
static func flame_material() -> StandardMaterial3D:
	if _flame_material:
		return _flame_material
	_flame_material = StandardMaterial3D.new()
	_flame_material.vertex_color_use_as_albedo = true
	_flame_material.vertex_color_is_srgb = true
	_flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _flame_material
