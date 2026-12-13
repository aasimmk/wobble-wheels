class_name CarDef
extends Resource
## One car in the roster (content plan A6): what the menus show and what the
## race spawns. `game/cars/roster/<id>.tres`, listed in Game.CARS in menu order.
##
## Every model keeps the contract of game/cars/placeholder_model.gd: the nose faces
## -Z, the origin is at ground level, and it exposes `front_wheels` and
## `wheel_spinners` (empty on flyers and jetpacks) and `effect_anchor`. It may
## also have drive(), set_braking() and set_boosting(), which car.gd calls when
## present (racers plan, A3). All racers sit on the same collision sphere;
## shape, hover and kind differences are visual only. Makers are invented (content plan Part D):
## never a real brand, badge or body shape.

## Matches the file name in game/cars/roster/ and the entry in Game.CARS.
@export var id := ""
@export var display_name := ""
## Invented maker, e.g. "Starter Motors".
@export var maker := ""
## Class of car it evokes, e.g. "small family hatch".
@export var car_class := ""
@export_group("Kind")
## RacerKind: car, truck, flyer or jetpack (racers plan, A1). Picks the
## defaults below; each one left negative or empty uses the kind's value.
@export_enum("car", "truck", "flyer", "jetpack") var kind: String = "car"
## Metres the model floats above the road (visual only; at most 0.5, F1).
@export var hover_height := -1.0
## Idle bob amplitude in metres, faded out at speed and off under Calm screen.
@export var hover_bob := -1.0
## Metres added to the chase camera's height and aim (at most 1.0, A6).
@export var camera_lift := -1.0
## Metres added to the chase camera's distance (trucks fill more frame).
@export var camera_distance := -1.0
## Engine loop id for the sound bank, e.g. &"engine", &"wind", &"jet".
@export var engine_sound := &""
## Trail effect id, e.g. &"exhaust_flame", &"dust", &"jet_plume".
@export var trail_effect := &""
## Skid marks: 0 the kind's default, 1 always, 2 never.
@export_enum("default", "yes", "no") var skid_marks := 0
@export_group("Model")
## The model as a scene. Leave empty to build it from `model_script`.
@export var model_scene: PackedScene
## A Node3D script that builds the model in code (e.g. ToyCarModel).
@export var model_script: Script
@export_group("Handling")
@export var stats: CarStats
@export_group("Colours")
## Paint when no racer colour is given (a racer's slot colour wins in a race).
@export var default_color := Color("e63946")
## Swatches offered on the car-pick screen.
@export var color_options := PackedColorArray()
@export_group("Menu")
## Icon kind (see Icon.KINDS) for the menu tile.
@export var tile_icon := &"car"
## Optional picture for the menu tile; the icon is used when empty.
@export var tile_picture: Texture2D
@export_group("Unlock")
## Stars the saved bank (StarBank) needs before a player can pick this car.
## 0: open from the start. AI cars ignore it. Thresholds are listed in the
## content plan, Part D.
@export var stars_needed := 0


## The kind as a RacerKind id (&"car" when the field holds anything else).
func get_kind() -> StringName:
	var k := StringName(kind)
	return k if RacerKind.is_kind(k) else RacerKind.CAR


func get_hover_height() -> float:
	return _float_or_default(hover_height, "hover_height")


func get_hover_bob() -> float:
	return _float_or_default(hover_bob, "hover_bob")


func get_camera_lift() -> float:
	return minf(_float_or_default(camera_lift, "camera_lift"), RacerKind.MAX_CAMERA_LIFT)


func get_camera_distance() -> float:
	return _float_or_default(camera_distance, "camera_distance")


func get_engine_sound() -> StringName:
	return engine_sound if engine_sound != &"" else RacerKind.default_of(get_kind(), "engine_sound")


func get_trail_effect() -> StringName:
	return trail_effect if trail_effect != &"" else RacerKind.default_of(get_kind(), "trail_effect")


func get_leaves_skid_marks() -> bool:
	if skid_marks != 0:
		return skid_marks == 1
	return RacerKind.default_of(get_kind(), "leaves_skid_marks")


func _float_or_default(value: float, field: String) -> float:
	return value if value >= 0.0 else float(RacerKind.default_of(get_kind(), field))


## A fresh model node, not yet in the tree, or null if none is set.
func make_model() -> Node3D:
	if model_scene:
		return model_scene.instantiate() as Node3D
	if model_script:
		var node := Node3D.new()
		node.set_script(model_script)
		return node
	return null


## True if `node` is a model this definition would build.
func is_model(node: Node) -> bool:
	if node == null:
		return false
	if model_scene:
		return node.scene_file_path == model_scene.resource_path
	return node.get_script() == model_script
