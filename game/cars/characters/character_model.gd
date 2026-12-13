class_name CharacterModel
extends Node3D
## Base for the character racers (racers plan, A4): flying kids and jetpack
## heroes built in code from primitives, like the cars. Each racer subclasses
## this, sets its pose fields in _init() and adds its own pieces in the
## _build_* hooks.
##
## Keeps the model contract of game/cars/placeholder_model.gd: the head faces -Z,
## the origin is at ground level, `front_wheels` and `wheel_spinners` exist
## (empty: no wheels), `effect_anchor` names where dust and downdraft start,
## and drive(), set_paint(), set_braking() and set_boosting() are there for
## car.gd. Everything here is visual only.
##
## Parts that never move relative to each other are merged into one ArrayMesh
## and drawn with one shared shader (per-triangle part ids pick suit, skin,
## trim, visor, metal, glow and accents): core, head, two arms, legs, rig and
## plume, so a character is at most 7 mesh instances (budget 8, F6) and at
## most MAX_TRIANGLES triangles.
##
## Looks follow the F7 rules: no cape, no chest emblem, no fist-forward pose,
## accents in white, silver and charcoal only (never gold, red or blue).
##
## Racers plan, phase 3: every character has OUTFIT_COUNT outfits. Outfit 0
## is the racer's own look; outfit 1 swaps the helmet shell (a suit-coloured
## helmet turns white with a suit stripe down the middle, a white one turns
## suit-coloured with a white stripe, a zigzag turns charcoal) and adds a
## white yoke over the shoulders with white gloves and boots. Colour only,
## so both outfits keep the same triangle count. set_cheer() blends the body
## upright with both arms raised in a V for the finish screen (never a
## fist-forward pose).

enum Part { SUIT, SKIN, TRIM, VISOR, METAL, GLOW, ACCENT, PATTERN }

const SHADER := preload("res://game/cars/characters/character.gdshader")
const PLUME_SHADER := preload("res://game/cars/characters/jet_plume.gdshader")
const MAX_TRIANGLES := 2500
const MAX_MESHES := 8
## Whole-character scale: built at child size, drawn bigger so a character
## holds its own beside a car in split-screen.
const MODEL_SCALE := 1.25
## Outfits (suit and helmet) a player can pick per racer.
const OUTFIT_COUNT := 2

## Skin tones a player can pick (racers plan, A4), light to dark.
const SKIN_TONES: Array[Color] = [
	Color("f6d7c3"), Color("e8b896"), Color("c68c5e"), Color("9a6440"), Color("6b4129"),
]

const TRIM_COLOR := Color("3a3b40")
const METAL_COLOR := Color("c9ced6")
const WHITE := Color("f4f4f0")

## The cheer pose: body lean (deg) and how far each arm swings up (deg).
const CHEER_LEAN := 4.0
const CHEER_ARM := 148.0

## Hip height above the origin, before the lean.
const HIP_Y := 0.55
const SHOULDER := Vector3(0.25, 0.42, 0.0)
const NECK_Y := 0.5
## Head centre above the neck pivot.
const HEAD_Y := 0.27

@export var body_color := Color("1fb5a8")
@export var skin_color := SKIN_TONES[2]
## 0: the racer's own outfit, 1: the alternate suit and helmet.
@export_range(0, 1) var outfit := 0

## Pivots for car.gd: none, a character has no wheels.
var front_wheels: Array[Node3D] = []
var wheel_spinners: Array[Node3D] = []
## Where dust, splashes and the downdraft start, in Body space: the road
## under the middle of the character.
var effect_anchor := Vector3(0.0, 0.08, 0.15)

## Pose, set by each racer in _init(): forward lean of the whole body (deg),
## how far the head tips back up to look ahead, the arms' resting rotation
## (deg: x forward, z out to the side; the two arms mirror) and the legs'
## resting swing (deg, + forward, - trailing back).
var lean_degrees := 20.0
var head_lift := 0.8
var arm_rest := Vector3(-20.0, 0.0, 12.0)
var leg_rest := -10.0
## Skin tone index used when no player picks one (AI racers).
var default_skin := 2
## Rotor spin, wing flex and plume: off unless the racer has that rig.
var has_plume := false
var plume_nozzles: Array[Vector3] = []
var rotor_spin := 0.0
var wing_flex := 0.0
## Height of the helmet's zigzag stripe in head space (only PATTERN parts).
var pattern_y := 0.3

var _material: ShaderMaterial
var _plume_material: ShaderMaterial
var _pose: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _legs: Node3D
var _rig: Node3D
var _plume: Node3D
var _triangles := 0
var _meshes := 0
var _skin_set := false
var _root: Node3D
## 0..1: how far the victory cheer (upright, arms up) is blended in.
var _cheer := 0.0

var _boosting := false
var _boost_level := 0.0
var _steer := 0.0
var _speed := 0.0
var _air := 0.0
var _time := 0.0


func _init() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_plume_material = ShaderMaterial.new()
	_plume_material.shader = PLUME_SHADER


func _ready() -> void:
	_material.set_shader_parameter("pattern_y", pattern_y)
	set_paint(body_color)
	if not _skin_set:
		skin_color = SKIN_TONES[clampi(default_skin, 0, SKIN_TONES.size() - 1)]
	set_skin(skin_color)
	_build()


## Every mesh, built fresh (again after an outfit change).
func _build() -> void:
	_material.set_shader_parameter("pattern_color", TRIM_COLOR if outfit == 1 else WHITE)
	_triangles = 0
	_meshes = 0
	_arms.clear()
	_rig = null
	_plume = null
	# Everything hangs under one scaled node at ground level, so a character
	# reads at a car's size from the chase camera while car.gd stays free to
	# squash the model's own scale.
	var root := Node3D.new()
	root.name = "Scale"
	root.scale = Vector3.ONE * MODEL_SCALE
	add_child(root)
	_root = root
	_pose = Node3D.new()
	_pose.name = "Pose"
	_pose.position.y = HIP_Y
	_pose.rotation.x = -deg_to_rad(lean_degrees)
	root.add_child(_pose)

	_add_mesh(_pose, "Core", _build_core())

	_head = _pivot(_pose, "HeadPivot", Vector3(0.0, NECK_Y, 0.0))
	_head.rotation.x = deg_to_rad(lean_degrees) * head_lift
	_add_mesh(_head, "Head", _build_head())

	var arm_mesh := _build_arm()
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_pose, "ArmL" if side < 0.0 else "ArmR", Vector3(side * SHOULDER.x, SHOULDER.y, SHOULDER.z))
		_add_mesh(arm, "Arm", arm_mesh)
		_arms.append(arm)

	_legs = _pivot(_pose, "LegsPivot", Vector3.ZERO)
	_add_mesh(_legs, "Legs", _build_legs())

	var rig := _build_rig()
	if rig:
		_rig = _pivot(_pose, "RigPivot", _rig_origin())
		_add_mesh(_rig, "Rig", rig)

	if has_plume and not plume_nozzles.is_empty():
		_plume = _pivot(_pose, "PlumePivot", Vector3.ZERO)
		var plume := _add_mesh(_plume, "Plume", _build_plume(), false)
		plume.material_override = _plume_material
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pose_limbs(0.0)


## Pick outfit `index` (0 or 1); rebuilds the meshes when already built.
func set_outfit(index: int) -> void:
	index = clampi(index, 0, OUTFIT_COUNT - 1)
	if index == outfit:
		return
	outfit = index
	if _root:
		remove_child(_root)
		_root.queue_free()
		_root = null
		_build()


## Victory cheer, 0 (racing pose) to 1 (upright, both arms up in a V). Held
## until changed; drive() keeps it.
func set_cheer(amount: float) -> void:
	_cheer = clampf(amount, 0.0, 1.0)
	if _pose:
		_pose_limbs(0.0)


func get_cheer() -> float:
	return _cheer


## Repaint the suit (and any suit-coloured rig), e.g. in a racer's colour.
func set_paint(color: Color) -> void:
	body_color = color
	if _material:
		_material.set_shader_parameter("paint_color", color)


## Skin colour of face and neck: one of SKIN_TONES, or any colour.
func set_skin(color: Color) -> void:
	skin_color = color
	_skin_set = true
	if _material:
		_material.set_shader_parameter("skin_color", color)


## A character has no brake lights.
func set_braking(_on: bool) -> void:
	pass


## Brightens the nozzles and lengthens the plume while true.
func set_boosting(on: bool) -> void:
	_boosting = on


## Triangles in every mesh (the plume included).
func get_triangle_count() -> int:
	return _triangles


## Mesh instances this character draws.
func get_mesh_count() -> int:
	return _meshes


## Limb motion on the visual pivots. Same call as ToyCarModel.drive():
## `speed_ratio` 0..1 of top speed, `accel` -1..1, `steer` -1..1, and
## `grounded` false while airborne off a ramp (legs tuck, arms spread).
func drive(delta: float, speed_ratio: float, _accel: float, steer: float, grounded: bool) -> void:
	if delta <= 0.0 or _pose == null:
		return
	var k := 1.0 - exp(-8.0 * delta)
	_steer = lerpf(_steer, clampf(steer, -1.0, 1.0), k)
	_speed = lerpf(_speed, clampf(absf(speed_ratio), 0.0, 1.0), k)
	_air = lerpf(_air, 0.0 if grounded else 1.0, 1.0 - exp(-5.0 * delta))
	_time = wrapf(_time + delta, 0.0, 1000.0)
	_pose_limbs(delta)


func _process(delta: float) -> void:
	var target := 1.0 if _boosting else 0.0
	var level := move_toward(_boost_level, target, delta * (6.0 if _boosting else 3.0))
	if level != _boost_level:
		_boost_level = level
		_material.set_shader_parameter("boost", level)
	if _plume:
		# Soft and steady (F5): longer under boost, halved under Calm screen.
		var calm := 0.5 if Feel.is_calm() else 1.0
		_plume.scale = Vector3(1.0, lerpf(0.55, 1.35, _boost_level) * calm, 1.0)
		_plume_material.set_shader_parameter("strength", lerpf(0.35, 0.9, _boost_level) * calm)


func _pose_limbs(delta: float) -> void:
	var c := _cheer
	var lean := lerpf(lean_degrees, CHEER_LEAN, c)
	_pose.rotation.x = -deg_to_rad(lean)
	_head.rotation = Vector3(lerpf(deg_to_rad(lean_degrees) * head_lift, deg_to_rad(CHEER_LEAN + 10.0), c),
		-_steer * deg_to_rad(18.0) * (1.0 - c), _steer * deg_to_rad(6.0) * (1.0 - c))
	for i in _arms.size():
		var side := -1.0 if i == 0 else 1.0
		# Arms lean into the turn and spread a little in the air.
		var swing := _steer * deg_to_rad(14.0)
		var racing := Vector3(
			deg_to_rad(arm_rest.x) - _speed * deg_to_rad(10.0),
			deg_to_rad(arm_rest.y) * side,
			deg_to_rad(arm_rest.z + _air * 18.0) * side + swing)
		# The cheer: both arms up and out in a V, a little behind the head.
		var cheer := Vector3(deg_to_rad(8.0), 0.0, deg_to_rad(CHEER_ARM) * side)
		_arms[i].rotation = racing.lerp(cheer, c)
	# A slow paddle of the legs at speed, tucked up in the air.
	var kick := sin(_time * 5.0) * deg_to_rad(5.0) * _speed * (1.0 - _air)
	_legs.rotation = Vector3((deg_to_rad(leg_rest) + _air * deg_to_rad(35.0) + kick) * (1.0 - c), 0.0, 0.0)
	if _rig:
		_animate_rig(delta)


## Override for a moving rig. The default flexes wings with the steering and
## spins a rotor at `rotor_spin` radians per second, faster with speed.
func _animate_rig(delta: float) -> void:
	if wing_flex > 0.0:
		var flap := sin(_time * 2.2) * deg_to_rad(3.0) * (1.0 - _speed)
		_rig.rotation = Vector3(flap, 0.0, -_steer * deg_to_rad(wing_flex))
	if rotor_spin > 0.0:
		_rig.rotation.y = wrapf(_rig.rotation.y + rotor_spin * (0.6 + 0.4 * _speed) * delta, -PI, PI)


# --- hooks for each racer --------------------------------------------------

## Torso, hips, neck and anything strapped to the back (pack, frame).
func _build_core() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_torso(b)
	return b.commit()


## Head and helmet, built around the neck (head space).
func _build_head() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_helmet(b, Part.SUIT)
	return b.commit()


## One arm hanging down from the shoulder (arm space), glove at the end.
func _build_arm() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	_capsule(b, Vector3.ZERO, Vector3(0.0, -0.34, 0.0), 0.075, 0.062, Part.SUIT, Color.WHITE, 8)
	_blob(b, Vector3(0.0, -0.39, -0.01), Vector3(0.072, 0.075, 0.08), _kit_part(), _kit_color(), 8, 5)
	return b.commit()


## Both legs and boots, hanging from the hip (legs space).
func _build_legs() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	for side: float in [-1.0, 1.0]:
		_capsule(b, Vector3(side * 0.11, 0.0, 0.0), Vector3(side * 0.12, -0.4, 0.02), 0.09, 0.075, Part.SUIT, Color.WHITE, 8)
		_blob(b, Vector3(side * 0.12, -0.45, -0.03), Vector3(0.085, 0.075, 0.13), _kit_part(), _kit_color(), 8, 5)
	return b.commit()


## Wings, rotor or anything else that moves on its own; null for none.
func _build_rig() -> ArrayMesh:
	return null


## Where the rig's pivot sits in pose space.
func _rig_origin() -> Vector3:
	return Vector3.ZERO


## Plume cones hanging down from each nozzle in `plume_nozzles` (pose space).
func _build_plume() -> ArrayMesh:
	var b := ToyCarModel._Builder.new()
	for at in plume_nozzles:
		var loft := ToyCarModel._Loft.new()
		for s: Vector2 in [Vector2(0.0, 0.055), Vector2(-0.12, 0.075), Vector2(-0.35, 0.05), Vector2(-0.6, 0.004)]:
			loft.add(at + Vector3(0.0, s.x, 0.0), Vector3.RIGHT, Vector3.BACK, s.y, s.y)
		b.loft(loft, 8, 2.0, 0, Color.WHITE)
	return b.commit()


# --- shared pieces ---------------------------------------------------------

## Gloves and boots: charcoal in outfit 0, white in outfit 1.
func _kit_part() -> int:
	return Part.ACCENT if outfit == 1 else Part.TRIM


func _kit_color() -> Color:
	return WHITE if outfit == 1 else TRIM_COLOR


## A rounded torso with a charcoal belt and a neck. Outfit 1 adds a white
## yoke across the shoulders (a plain band, never an emblem).
func _torso(b: ToyCarModel._Builder) -> void:
	var yoke := Callable()
	if outfit == 1:
		yoke = func(c: Vector3) -> int: return Part.ACCENT if c.y > 0.36 else Part.SUIT
	_blob(b, Vector3(0.0, 0.22, 0.0), Vector3(0.22, 0.3, 0.17), Part.SUIT, WHITE, 12, 8, yoke)
	_band(b, Vector3(0.0, 0.05, 0.0), Vector2(0.19, 0.15), 0.035, Part.TRIM, TRIM_COLOR)
	_capsule(b, Vector3(0.0, 0.44, 0.0), Vector3(0.0, NECK_Y + 0.04, 0.0), 0.075, 0.075, Part.SKIN, Color.WHITE, 8)


## A round head (skin) under a helmet shell that comes down to the brow in
## front and to the nape behind. `shell` is the helmet's part (suit paint, an
## accent or the zigzag pattern). Head space: the head's centre is HEAD_Y
## above the neck.
##
## Outfit 1 swaps the shell: suit paint becomes white with a suit-coloured
## stripe front to back, white becomes suit paint with a white stripe, and a
## zigzag turns charcoal (set in _build()).
func _helmet(b: ToyCarModel._Builder, shell: int, shell_color := Color.WHITE) -> void:
	_blob(b, Vector3(0.0, HEAD_Y, 0.0), Vector3(0.245, 0.255, 0.25), Part.SKIN, Color.WHITE, 14, 8)
	var stripe := Callable()
	if outfit == 1 and shell != Part.PATTERN:
		var base := Part.SUIT if shell == Part.ACCENT else Part.ACCENT
		var band := Part.ACCENT if shell == Part.ACCENT else Part.SUIT
		shell = base
		shell_color = WHITE
		stripe = func(c: Vector3) -> int: return band if absf(c.x) < 0.06 else base
	_cap(b, Vector3(0.0, HEAD_Y, 0.0), 0.272, Vector3(0.0, cos(deg_to_rad(35.0)), sin(deg_to_rad(35.0))), 118.0, shell, shell_color, 6, 14, stripe)


## Part of a sphere around axis `axis`, from the pole out to `degrees` from
## it, with a rounded lip at the edge (a helmet shell or a visor).
func _cap(b: ToyCarModel._Builder, center: Vector3, radius: float, axis: Vector3, degrees: float,
		part: int, color: Color, steps := 8, ring := 16, part_of: Callable = Callable()) -> void:
	var d := axis.normalized()
	var ax := Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP
	ax = (ax - d * ax.dot(d)).normalized()
	var ay := (-d).cross(ax)
	var loft := ToyCarModel._Loft.new()
	for i in steps + 1:
		var a := deg_to_rad(maxf(degrees * float(i) / float(steps), 1.0))
		loft.add(center + d * radius * cos(a), ax, ay, radius * sin(a), radius * sin(a))
	# The lip: turn in under the edge so the shell reads as having thickness.
	var a_end := deg_to_rad(degrees)
	var inner := radius - 0.02
	loft.add(center + d * (radius * cos(a_end) - 0.012), ax, ay, (radius - 0.008) * sin(a_end), (radius - 0.008) * sin(a_end))
	loft.add(center + d * inner * cos(a_end), ax, ay, inner * sin(a_end), inner * sin(a_end))
	b.loft(loft, ring, 2.0, part, color, part_of)


## A flat band round a body at `center`, `radii` across (x, z), `half` tall.
func _band(b: ToyCarModel._Builder, center: Vector3, radii: Vector2, half: float, part: int, color: Color) -> void:
	var loft := ToyCarModel._Loft.new()
	for i in 17:
		var a := TAU * float(i) / 16.0
		var p := center + Vector3(sin(a) * radii.x, 0.0, -cos(a) * radii.y)
		loft.add(p, Vector3(sin(a), 0.0, -cos(a)), Vector3.UP, 0.014, half)
	b.loft(loft, 4, 4.0, part, color)


## A small curved smile on the face (charcoal), so a goggled face reads.
func _smile(b: ToyCarModel._Builder) -> void:
	for i in 3:
		var u := (i - 1) / 1.0
		var at := Vector3(u * 0.05, 0.155 + 0.012 * u * u, -0.255 + absf(u) * 0.02)
		_slab_on(b, at, Vector3.FORWARD, 0.03, 0.011, Part.TRIM, TRIM_COLOR)


## Two round goggles over the eyes, with a charcoal strap round the helmet.
func _goggles(b: ToyCarModel._Builder, y: float, radius: float) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.095, y, -0.245)
		var facing := Vector3(side * 0.25, 0.0, -1.0).normalized()
		_dome(b, at, facing, radius + 0.018, 0.03, Part.METAL, METAL_COLOR, 10)
		_dome(b, at + facing * 0.012, facing, radius, 0.04, Part.VISOR, Color.WHITE, 10)
	var strap := ToyCarModel._Loft.new()
	for i in 13:
		var a := deg_to_rad(-60.0 + 300.0 * float(i) / 12.0)
		var p := Vector3(sin(a) * 0.268, y, -cos(a) * 0.268)
		strap.add(p, Vector3(sin(a), 0.0, -cos(a)), Vector3.UP, 0.012, 0.03)
	b.loft(strap, 4, 2.0, Part.TRIM, TRIM_COLOR)


## An ellipsoid at `center` with `radii`, lofted bottom to top.
func _blob(b: ToyCarModel._Builder, center: Vector3, radii: Vector3, part: int, color: Color,
		ring := 12, steps := 7, part_of: Callable = Callable()) -> void:
	var loft := ToyCarModel._Loft.new()
	for i in steps + 1:
		var t := float(i) / float(steps)
		var a := PI * t
		var r := maxf(sin(a), 0.02)
		loft.add(center + Vector3(0.0, -radii.y * cos(a), 0.0), Vector3.BACK, Vector3.RIGHT, radii.z * r, radii.x * r)
	b.loft(loft, ring, 2.0, part, color, part_of)


## A capsule from `from` to `to` with round ends of radius `r_from` and `r_to`.
func _capsule(b: ToyCarModel._Builder, from: Vector3, to: Vector3, r_from: float, r_to: float,
		part: int, color: Color, ring := 8) -> void:
	var dir := (to - from).normalized()
	var ax := Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP
	ax = (ax - dir * ax.dot(dir)).normalized()
	var ay := dir.cross(ax)
	var loft := ToyCarModel._Loft.new()
	for deg: float in [2.0, 55.0, 90.0]:
		var a := deg_to_rad(deg)
		loft.add(from - dir * r_from * cos(a), ax, ay, r_from * sin(a), r_from * sin(a))
	for deg: float in [90.0, 55.0, 2.0]:
		var a := deg_to_rad(deg)
		loft.add(to + dir * r_to * cos(a), ax, ay, r_to * sin(a), r_to * sin(a))
	b.loft(loft, ring, 2.0, part, color)


## A shallow dome bulging along `facing` from `base`.
func _dome(b: ToyCarModel._Builder, base: Vector3, facing: Vector3, radius: float, depth: float,
		part: int, color: Color, ring: int) -> void:
	var ax := Vector3.UP if absf(facing.y) < 0.9 else Vector3.RIGHT
	var ay := facing.cross(ax).normalized()
	ax = ay.cross(facing).normalized()
	var loft := ToyCarModel._Loft.new()
	for i in 5:
		var a := float(i) / 4.0 * PI / 2.0
		var r := maxf(cos(a), 0.02) * radius
		loft.add(base + facing * sin(a) * depth, ax, ay, r, r)
	b.loft(loft, ring, 2.0, part, color)


## A small flat rounded tab facing `facing` (smiles, badges of colour).
func _slab_on(b: ToyCarModel._Builder, at: Vector3, facing: Vector3, hw: float, hh: float,
		part: int, color: Color) -> void:
	var ax := Vector3.UP.cross(facing).normalized()
	var ay := facing.cross(ax).normalized()
	var loft := ToyCarModel._Loft.new()
	for s: Vector2 in [Vector2(-0.008, 0.002), Vector2(-0.004, 1.0), Vector2(0.004, 1.0), Vector2(0.008, 0.002)]:
		loft.add(at + facing * s.x, ax, ay, hw * s.y, hh * s.y)
	b.loft(loft, 8, 3.0, part, color)


## A flat five-pointed star facing `facing`, `thickness` deep.
func _star(b: ToyCarModel._Builder, at: Vector3, facing: Vector3, outer: float, inner: float,
		thickness: float, part: int, color: Color) -> void:
	var ax := Vector3.UP.cross(facing).normalized()
	var ay := facing.cross(ax).normalized()
	var front := at + facing * thickness * 0.5
	var back := at - facing * thickness * 0.5
	var rim := PackedVector3Array()
	for i in 10:
		var a := PI * 0.5 + TAU * float(i) / 10.0
		var r := outer if i % 2 == 0 else inner
		rim.append(ax * cos(a) * r + ay * sin(a) * r)
	var uv := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
	var linear := color.srgb_to_linear()
	for i in 10:
		var p := rim[i]
		var q := rim[(i + 1) % 10]
		b.tri(front, front + p, front + q, facing, facing, facing, linear, part, uv, [0, 1, 2])
		var side := (q - p).cross(facing).normalized()
		if side.dot(p + q) < 0.0:
			side = -side
		b.tri(front + p, back + p, back + q, side, side, side, linear, part, uv, [0, 1, 2])
		b.tri(front + p, back + q, front + q, side, side, side, linear, part, uv, [0, 1, 2])


## A wing lofted tip to tip along X: `span` half wide, `chord` at the root
## tapering to the tips, raised `dihedral` toward +Z at the tips. Tips past
## `tip_from` of the span are suit paint.
func _wing(b: ToyCarModel._Builder, center: Vector3, span: float, chord: float, thickness: float,
		dihedral: float, part: int, color: Color, tip_from := 0.8) -> void:
	var loft := ToyCarModel._Loft.new()
	for i in 11:
		var u := -1.0 + 2.0 * float(i) / 10.0
		var w := chord * (1.0 - 0.6 * absf(u)) if absf(u) < 0.999 else 0.002
		var t := thickness if absf(u) < 0.999 else 0.002
		loft.add(center + Vector3(u * span, -absf(u) * chord * 0.15, absf(u) * dihedral), Vector3.UP, Vector3.BACK, w, t)
	b.loft(loft, 8, 3.0, part, color, func(c: Vector3) -> int:
		return Part.SUIT if absf(c.x - center.x) > span * tip_from else part)


func _pivot(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = at
	parent.add_child(pivot)
	return pivot


func _add_mesh(parent: Node3D, node_name: String, mesh: ArrayMesh, shared := true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	if shared:
		instance.material_override = _material
	parent.add_child(instance)
	for i in mesh.get_surface_count():
		_triangles += mesh.surface_get_array_len(i) / 3
	_meshes += 1
	return instance
