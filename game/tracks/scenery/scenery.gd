class_name Scenery
extends Resource
## What stands beyond a track's walls (phase V3): the scattered props, the
## hills and mountains round the horizon, the landmarks and the moving
## life (Life, from `life`).
## Track.scenery points at one; game/tracks/scenery/countryside.tres is the default
## countryside. When the content plan's WorldTheme arrives (A1) it takes over
## these fields, with `props` becoming its Array[PropSet].
##
## Everything here is decoration: no collision, and the road, verges, walls
## and every Track query stay exactly as the track built them.

@export var props: Array[PropSet] = []
@export_group("Horizon")
## Rolling low-poly hills on a ring round the flat ground, with far-off woods.
@export var hills := true
## How many little trees dot the hills.
@export var hill_trees := 160
## A ring of mountains at the horizon, two rows deep.
@export var mountains := true
@export var hill_colors := PackedColorArray([
	Color("79b85a"), Color("8cc152"), Color("6aa84f"), Color("a7c957"), Color("5e9e48"), Color("c9d27a")])
@export var mountain_colors := PackedColorArray([Color("7f97b8"), Color("9fb0cf")])
@export var snow_color := Color("f4f6fb")
## Scales the hills' height. 0 lays a flat apron out to the horizon (cities).
@export var hill_height := 1.0
## Three tones (dark, mid, light) the hills start from at the ground plane's
## edge, matching the theme's ground shader. Empty: the grass greens.
@export var ground_tones := PackedColorArray()
@export_group("Sea")
## Open sea on one side: the hills there slope down under the water.
@export var sea := false
## Direction of the open sea from the middle of the ground, degrees
## (0 is +X, 90 is +Z), and how wide an arc of the horizon it fills.
@export var sea_heading := 90.0
@export var sea_arc := 160.0
@export_group("City")
## A ring of building silhouettes round the horizon, one draw call.
@export var skyline := false
## Hazy colours for the skyline, nearest row first.
@export var skyline_colors := PackedColorArray([Color("c9bfb4"), Color("a9b4c4")])
@export_group("Canopy")
## Tunnels of leaves over the road (Jungle), built by Canopy: arches every
## `canopy_spacing` metres in stretches of `canopy_tunnel` metres, with
## `canopy_gap` metres of open sky between stretches.
@export var canopy := false
@export var canopy_spacing := 8.0
@export var canopy_tunnel := 56.0
@export var canopy_gap := 48.0
@export_group("Landmarks and life")
## Landmarks to place, in order: windmill, barn, lake.
@export var landmarks := PackedStringArray(["windmill", "barn", "lake"])
## Everything that moves in the background: flocks, butterflies, balloons,
## boats, planes, leaping dolphins (ambient life plan). Built by Life.
@export var life: Array[LifeSpec] = []


## Builds it all under a new "Scenery" node of `track`. Call after the track
## has built its walls, dressing and start area.
func build(track: Track) -> Node3D:
	var root := Node3D.new()
	root.name = "Scenery"
	track.add_child(root)
	var scatter := PropScatter.new()
	scatter.name = "Props"
	root.add_child(scatter)
	scatter.scenery = self
	scatter.setup(track)
	for landmark in Landmark.all_on(track):
		for f in landmark.footprints:
			scatter.reserve(Vector3(f.x, 0.0, f.y), f.z + 1.0)
	var country := Countryside.new()
	country.name = "Countryside"
	root.add_child(country)
	# Landmarks claim their ground first, then the props fill in round them.
	country.build(track, self, scatter)
	# The canopy's trunks claim their ground before the props scatter.
	var arches: Array[Transform3D] = []
	if canopy:
		arches = Canopy.build(track, self, scatter, root)
	scatter.build(props)
	var moving := Life.new()
	moving.name = "Life"
	moving.canopy_arches = arches
	root.add_child(moving)
	moving.build(track, self, scatter, country)
	return root
