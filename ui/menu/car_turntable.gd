class_name CarTurntable
extends SubViewportContainer
## A car model turning slowly on a little round stand, in its own small 3D
## world, for the car pick. Set `def` and `paint`; the model is rebuilt only
## when the car changes. `skin` sets a character racer's skin tone. `locked` draws the model as a flat dark silhouette
## (a car still to unlock with stars); the stand keeps its colour. `outfit`
## picks a character's suit and helmet (racers plan, phase 3).
##
## celebrate() turns the racer to face the camera and plays its kind's
## VictoryPose (the finish screen). The model hangs under a stage node, so the
## pose never touches the model's own transform.

const SPIN := 0.6  # radians per second
## Flying kids and jetpack heroes are drawn this much bigger on the stand.
const CHARACTER_SCALE := 1.15
## Colour of a locked car's silhouette.
const SILHOUETTE := Color(0.13, 0.15, 0.24)
## A character's stage sits this high, so rolls and turns happen about its
## middle rather than its feet.
const CHARACTER_STAGE_Y := 0.75
## Facing for celebrate(): the racer's front three-quarters to the camera.
const CELEBRATE_FACING := PI - 0.5
## Camera position and aim: turning on the stand, and during a victory pose
## (pulled back and aimed higher, so a character standing up with its arms
## raised, or a truck in mid-bounce, stays in frame).
const VIEW_FROM := Vector3(0, 2.2, 5.6)
const VIEW_AT := Vector3(0, 0.35, 0)
## Turning view for a flying kid or jetpack hero: they float above the stand
## and stand taller than a car, so the camera aims at their middle and backs
## off a little, keeping head and wings in frame in a short tile (kind step).
const CHARACTER_VIEW_FROM := Vector3(0, 2.6, 7.0)
const CHARACTER_VIEW_AT := Vector3(0, 1.0, 0)
const POSE_FROM := {true: Vector3(0, 2.5, 7.4), false: Vector3(0, 2.3, 6.6)}
const POSE_AT := {true: Vector3(0, 1.45, 0), false: Vector3(0, 0.7, 0)}

var def: CarDef:
	set(value):
		if value == def:
			return
		def = value
		_rebuild()
var paint := Color("e63946"):
	set(value):
		paint = value
		if _model and _model.has_method("set_paint"):
			_model.set_paint(paint)
## Skin colour for a character racer (racers plan, A5).
var skin := CharacterModel.SKIN_TONES[2]:
	set(value):
		skin = value
		if _model and _model.has_method("set_skin"):
			_model.call("set_skin", skin)
## Outfit for a character racer (racers plan, phase 3).
var outfit := 0:
	set(value):
		outfit = value
		if _model and _model.has_method("set_outfit"):
			_model.call("set_outfit", outfit)
## Radians per second the stand turns.
var spin := SPIN
var locked := false:
	set(value):
		if value == locked:
			return
		locked = value
		_apply_lock()

var _viewport: SubViewport
var _camera: Camera3D
var _pivot: Node3D
var _stage: Node3D
var _model: Node3D
var _pose: Tween
var _silhouette: StandardMaterial3D


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3e3")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var world := WorldEnvironment.new()
	world.environment = env
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.3
	_viewport.add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_viewport.add_child(_camera)
	_camera.look_at_from_position(VIEW_FROM, VIEW_AT)
	var stand := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.7
	disc.bottom_radius = 1.8
	disc.height = 0.12
	disc.radial_segments = 40
	stand.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = UiTheme.PAPER
	mat.roughness = 0.8
	stand.material_override = mat
	stand.position.y = -0.06
	_viewport.add_child(stand)
	_pivot = Node3D.new()
	_pivot.rotation.y = 0.6
	_viewport.add_child(_pivot)
	_stage = Node3D.new()
	_stage.name = "Stage"
	_pivot.add_child(_stage)


func _process(delta: float) -> void:
	_pivot.rotation.y = wrapf(_pivot.rotation.y + spin * delta, -PI, PI)


## The racer on the stand (null before `def` is set).
func get_model() -> Node3D:
	return _model


## The node the victory pose moves.
func get_stage() -> Node3D:
	return _stage


## Turn to face the camera and play the racer kind's victory pose (calm:
## Calm screen's gentle version). Returns the pose's tween.
func celebrate(calm: bool) -> Tween:
	if _model == null or def == null:
		return null
	spin = 0.0
	_pivot.rotation.y = CELEBRATE_FACING
	var character := not RacerKind.has_wheels(def.get_kind())
	_camera.look_at_from_position(POSE_FROM[character], POSE_AT[character])
	if _pose and _pose.is_valid():
		_pose.kill()
	_pose = VictoryPose.play(_stage, _model, def.get_kind(), calm)
	return _pose


## True while a victory pose is moving.
func is_posing() -> bool:
	return _pose != null and _pose.is_valid() and _pose.is_running()


func _rebuild() -> void:
	if _model:
		_model.queue_free()
		_model = null
	if def == null:
		return
	_model = def.make_model()
	if _model == null:
		return
	# Characters are smaller than cars: shown bigger, floating over the
	# stand at their hover height so they read as flying (racers plan, A5).
	if _pose and _pose.is_valid():
		_pose.kill()
	_stage.transform = Transform3D.IDENTITY
	_camera.look_at_from_position(VIEW_FROM, VIEW_AT)
	if not RacerKind.has_wheels(def.get_kind()):
		_camera.look_at_from_position(CHARACTER_VIEW_FROM, CHARACTER_VIEW_AT)
		_model.scale = Vector3.ONE * CHARACTER_SCALE
		_stage.position.y = CHARACTER_STAGE_Y
		_model.position.y = def.get_hover_height() * 0.6 - CHARACTER_STAGE_Y
	if _model.has_method("set_outfit"):
		_model.call("set_outfit", outfit)  # before it builds its meshes
	_stage.add_child(_model)
	if _model.has_method("set_paint"):
		_model.set_paint(paint)
	if _model.has_method("set_skin"):
		_model.call("set_skin", skin)
	_apply_lock()


## Every mesh of the model drawn in one flat, unlit dark colour when locked,
## its own materials when not.
func _apply_lock() -> void:
	if _model == null:
		return
	if locked and _silhouette == null:
		_silhouette = StandardMaterial3D.new()
		_silhouette.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_silhouette.albedo_color = SILHOUETTE
	for node in _model.find_children("*", "GeometryInstance3D", true, false):
		var mesh := node as GeometryInstance3D
		if mesh.name == &"ContactShadow":
			continue  # the soft shadow under the car stays a shadow
		if locked:
			if not mesh.has_meta(&"own_material"):
				mesh.set_meta(&"own_material", mesh.material_override)
			mesh.material_override = _silhouette
		elif mesh.has_meta(&"own_material"):
			mesh.material_override = mesh.get_meta(&"own_material") as Material
			mesh.remove_meta(&"own_material")
