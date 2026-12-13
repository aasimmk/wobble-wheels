class_name PropSet
extends Resource
## One kind of scenery prop scattered outside a track's walls by PropScatter
## (content plan A3): trees, bushes, flower patches and later cacti, lamp posts
## or candy canes. A WorldTheme holds an Array[PropSet]; for now a Scenery
## resource does (see game/tracks/scenery/countryside.tres).
##
## Every prop of a set is drawn from one MultiMesh per chunk of ground, has no
## collision, and is never placed on the road, verge, wall, a shortcut, under
## a bridge or on the start area.

## Name used for the MultiMesh nodes ("<id>_<chunk>") and in test messages.
@export var id := "prop"
## Mesh to draw. Leave empty to use a procedural one from PropMeshes by `builder`.
@export var mesh: Mesh
## PropMeshes builder id, used when `mesh` is empty: tree_round, tree_pine,
## tree_small, bush, flower_patch.
@export var builder := ""
## Props per 100 m of track, counting both sides. Some are dropped where
## there is no room, so the real count is a little lower.
@export var density := 6.0
## Distance band beyond the outer face of the wall, in metres.
@export var band_min := 3.0
@export var band_max := 20.0
@export var scale_min := 0.8
@export var scale_max := 1.2
## Turn each prop a random amount about the vertical.
@export var random_yaw := true
## Line each prop up with the road beside it (-Z along the racing
## direction), like parked cars. Overrides random_yaw.
@export var face_road := false
## 0 spreads props evenly; 1 gathers them in clumps of up to `cluster_max`.
@export_range(0.0, 1.0) var clustering := 0.5
@export var cluster_max := 6
## Radius of a clump in metres.
@export var cluster_radius := 6.0
## Radius (at scale 1) the prop covers seen from above: canopy, not trunk.
## Keeps the whole prop clear of the walls and spaces props apart.
@export var footprint := 1.0
@export var cast_shadow := true
## Props stop drawing beyond this distance (metres). 0 draws them at any distance.
@export var visibility_range := 0.0
## Size of the square chunks props are grouped in, one MultiMesh each, so
## each can be culled on its own. Keep it near `visibility_range` when set.
@export var chunk_size := 110.0
## Tree sway in the wind, in metres per metre of height. 0 keeps it still.
@export var sway := 0.0
## Colour multipliers picked at random per prop for the foliage (the parts of
## the mesh marked as tintable). Empty keeps the mesh colours.
@export var tints := PackedColorArray()
## Changes this set's random sequence without changing the track's seed.
@export var seed_offset := 0
@export_group("Frontage")
## Line the props up along both sides of the road, fronts facing it, like a
## street of buildings (content plan A5), instead of scattering them. Each
## prop's front (-Z) stands `band_min` metres beyond the wall. Frontage sets
## are placed before scattered ones and claim their ground, and they ignore
## the quality preset's prop share: the street is the same on every preset.
@export var frontage := false
## Metres between neighbouring props along the street (the module width).
@export var frontage_spacing := 12.0
## Front-to-back depth of the prop, metres.
@export var frontage_depth := 10.0
## Use only every Nth slot along the street, starting at `frontage_phase`,
## so several modules can take turns.
@export var frontage_every := 1
@export var frontage_phase := 0


## The mesh this set draws.
func resolve_mesh() -> Mesh:
	if mesh:
		return mesh
	return PropMeshes.get_mesh(builder)
