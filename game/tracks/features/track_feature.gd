class_name TrackFeature
extends Resource
## Something placed on a Track: a ramp, boost pad, row of stars and so on.
## Placed by distance along the lap and sideways offset from the centre line.
## Subclasses build their nodes in build(), positioned with
## track.feature_transform(self), which follows the road surface.

## Metres from the start line, in the racing direction.
@export var distance := 40.0
## Sideways shift from the road's centre line in metres. Positive is to the
## right of the racing direction.
@export var offset := 0.0


## Called after the centre line is built and before the walls, for features
## that change the track itself (see TrackShortcut).
func plan(_track: Track) -> void:
	pass


## Builds this feature's nodes and returns the root (the track adds it).
func build(_track: Track) -> Node3D:
	return null


## The Car that owns `body`, if `body` is a car's Ball.
static func car_from(body: Node) -> Car:
	return body.get_parent() as Car if body and body.get_parent() is Car else null
