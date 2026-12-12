class_name TrackStars
extends TrackFeature
## A row of collectible stars following the road. Set `arc` to lift the middle
## of the row, e.g. to hang stars in the air over a jump.

@export var count := 4
## Metres between stars along the road.
@export var spacing := 4.0
## Height of the stars' centres above the road.
@export var height := 0.9
## Extra height in the middle of the row.
@export var arc := 0.0
@export var respawn_seconds := 20.0


func build(track: Track) -> Node3D:
	var root := Node3D.new()
	for i in count:
		var along := distance + i * spacing
		var t := track.transform_at(track.index_at_distance(along), offset)
		var lift := height + arc * sin(PI * (i + 0.5) / count) if count > 1 else height + arc
		var star := StarPickup.new()
		star.respawn_seconds = respawn_seconds
		star.transform = Transform3D(t.basis, t.origin + t.basis.y * lift)
		root.add_child(star)
	return root
