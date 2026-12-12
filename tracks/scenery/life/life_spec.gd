class_name LifeSpec
extends Resource
## One kind of moving background life in a world (ambient life plan, A1): a
## creature or vehicle, how it moves, how many and where. Scenery.life lists
## them; Life builds them after the props are scattered.
##
## Decoration only: nothing here has collision, casts a shadow (unless
## `shadows`, kept for the balloon and boats that always had them) or
## touches the road. life_smoke checks every path against the A3 limits.

## Motions (A2). circle, hover and leap and wander are one MultiMesh moved in
## a vertex shader; drift, sail and flypast are nodes moved in _process.
const MOTIONS: Array[StringName] = [&"circle", &"hover", &"drift", &"sail", &"flypast", &"leap", &"wander"]
## Motions drawn as one MultiMesh moved by a shader.
const SHADER_MOTIONS: Array[StringName] = [&"circle", &"hover", &"leap", &"wander"]

## Mesh id, see LifeMeshes ("gull", "prop_plane", "dolphin").
@export var kind := "bird"
@export_enum("circle", "hover", "drift", "sail", "flypast", "leap", "wander") var motion := "circle"
## Instances at High; the quality preset's life share scales it (A5).
@export var count := 1
## Colours picked per instance in turn (multiplying the mesh's own colours
## for every motion but circle with a single colour, which paints the flock
## that colour as the old flocks were). Empty: the mesh's own colours.
@export var colors := PackedColorArray()
## Metres above the ground or water. Negative: the motion's default (24 m
## for circle, 44 m for drift, 45 m for flypast, 0 for the rest).
@export var height := -1.0
## Where it lives: "sky", "sea", "ground_ring", "flowers", "lake" (the
## countryside lake) or a landmark kind with life anchors ("dino_lake").
@export var anchor := "sky"
## Multipliers on the motion's speed and the mesh's size.
@export var speed := 1.0
@export var size := 1.0
## flypast: seconds between passes; leap: seconds between jumps (about).
@export var interval := 50.0
## flypast: metres the line climbs (positive) or sinks over one pass.
@export var climb := 0.0
## drift: lap radius as a share of the ground's smaller half size, and how
## far its centre sits from the ground's middle (same share).
@export var reach := 0.6
@export var offset := 0.0
## circle and wander: metres of the circle or of the walk (negative: default).
@export var radius := -1.0
## wander: metres it hops or bobs in step; how far its moving part (UV.x)
## swings; whether it rolls along as it goes (a tumbleweed).
@export var hop := 0.0
@export var wiggle := 0.12
@export var roll := false
## A still mesh set down at the anchor under the life (a fishbowl on the desk).
@export var base_kind := ""
## Only after dark, or only in daylight (the theme's time of day).
@export var night_only := false
@export var day_only := false
## Pick homes the racers can see from the road: ground spots, sea spots,
## flock centres and landmark anchors are scored by how many chase-camera
## spots round the lap see them past the props and landmarks (city frontage
## hides most of the ground behind it), and the best is kept. Off keeps the
## placements of the first build.
@export var in_view := false
## Track ids (as in Game.TRACKS) where this entry is left out: a place on
## that layout the racers never see (greybox_03's lake sits behind pines).
@export var skip_tracks := PackedStringArray()
## Keep the old shadow of the balloon and boats migrated in L0.
@export var shadows := false
## Added to the track seed for this entry's random picks; 0 picks one from
## its place in the list.
@export var seed_offset := 0


func _init(kind_ := "bird", motion_ := "circle", count_ := 1, anchor_ := "sky") -> void:
	kind = kind_
	motion = motion_
	count = count_
	anchor = anchor_


func is_shader_motion() -> bool:
	return StringName(motion) in SHADER_MOTIONS
