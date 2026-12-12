class_name TrackBumpers
extends TrackFeature
## A row of bouncy posts, usually on the grass verge outside a corner where
## children run wide. Set `offset` past the road edge (road_width / 2 + 2 or so).

@export var count := 4
## Metres between posts along the road.
@export var spacing := 8.0
## Speed of the push back toward the road, m/s.
@export var push := 9.0


func build(track: Track) -> Node3D:
	var root := Node3D.new()
	for i in count:
		var index := track.index_at_distance(distance + i * spacing)
		var t := track.transform_at(index, offset)
		var post := BumperPost.new()
		post.transform = t
		post.push = push
		post.color = BumperPost.COLORS[i % BumperPost.COLORS.size()]
		post.toward_road = -track.right_at(index) * signf(offset)
		root.add_child(post)
	return root
