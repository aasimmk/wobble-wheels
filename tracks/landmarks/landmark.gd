class_name Landmark
extends Node3D
## A hand-placed landmark or set piece on a track (content plan A4): a child
## node of the track scene, built in code from `kind`. Stylised and invented,
## never an architectural copy: a few big recognisable shapes in the shared
## flat-shaded palette.
##
## Placement: with `at_distance` >= 0 the landmark stands on the track's
## centre line that far along the lap, `side_offset` metres to the right, and
## turns with the road (plus `turn_degrees`). Otherwise the node's own
## position and rotation in the scene are used (track space, ground level).
##
## The track calls place() in _ready, before its scenery, so the scatter can
## keep props off every footprint. Footprints never touch the road, verges or
## walls (theme_smoke checks it): a landmark the road drives under, such as
## the iron tower, stands on legs outside the walls with its arch high above.
## A river, crater or tunnel the road passes over or through marks its spec
## "crosses_road", and
## place() drops the footprints that would land on the road band.
##
## Budgets (content plan A4): a hero landmark up to HERO_TRIANGLES, with a
## simpler far mesh as its second LOD level; a secondary one up to
## SECONDARY_TRIANGLES. Each is one draw call per LOD (vertex colours).

const HERO_TRIANGLES := 6000
const SECONDARY_TRIANGLES := 3000
## The detailed mesh of a hero landmark gives way to the far one here (metres).
const LOD_DISTANCE := 170.0

enum Rank { HERO, SECONDARY }

## What to build; see LandmarkMeshes.KINDS.
@export var kind := &"iron_tower"
## Metres along the lap to stand at, or negative to keep the scene transform.
@export var at_distance := -1.0
## Metres right of the centre line (negative is left) when snapped to the lap.
@export var side_offset := 0.0
## Extra turn about the vertical, degrees.
@export var turn_degrees := 0.0
## Uniform size multiplier.
@export var size := 1.0
## Distances along the lap of the straights laid out to face this landmark
## (the "postcard moments"). theme_smoke checks the road there points at it.
@export var focus_distances := PackedFloat32Array()
## Keep the line of sight from each focus straight to this landmark free of
## street frontage and scatter: footprints are laid along it every few metres
## (off the road band only), so no building stands between the start of the
## straight and the landmark. A gap in the frontage reads as a side street.
@export var clear_view := false
## Half width of that clear line of sight, metres.
@export var view_half_width := 9.0
## On a world with a sea, also count spots out in the water as not clear, so
## a beach landmark's umbrellas and sand stop at the shoreline.
@export var keep_on_land := false

## Set by place(): ground the landmark covers, in track space, as
## (x, z, radius) circles. Props never stand on them.
var footprints := PackedVector3Array()
## Set by place(): HERO or SECONDARY, from LandmarkMeshes.
var rank := Rank.SECONDARY
## Set by place(): triangles in the near mesh (the far one has fewer).
var triangles := 0
## Set by place(): lowest height of any part above the road band (the arch
## of a drive-under landmark); INF when nothing spans the road.
var clearance := INF
## Set by place(): where ambient life may live on this landmark (ambient life
## plan, A3): water swimmers leap in, a desk a fishbowl stands on. Each is
## {"position" (track space), "radius", "dir" (a river's flow, track space),
## "length" (how far a boat may go either way along it), "index" (its place
## in the builder's list, so a LifeSpec can pick one: "dino_lake#2")};
## spots that reach the road band are left out.
var life_anchors: Array[Dictionary] = []

var _placed := false


## Stand on the track and build the meshes. Safe to call twice.
func place(track: Track) -> void:
	if _placed:
		return
	_placed = true
	if at_distance >= 0.0:
		var i := track.index_at_distance(at_distance)
		var forward := track.tangents[i]
		forward.y = 0.0
		forward = forward.normalized()
		var right := forward.cross(Vector3.UP).normalized()
		var flat := Vector3(track.samples[i].x, 0.0, track.samples[i].z) + right * side_offset
		# The mesh's front (-Z) faces back down the road toward oncoming cars, so
		# its +X points left of the road (a proper rotation, not a mirror).
		var basis := Basis(-right, Vector3.UP, forward).rotated(Vector3.UP, deg_to_rad(turn_degrees))
		transform = Transform3D(basis, flat)
	var placed := transform
	var clear := func(at: Vector2, radius: float) -> bool:
		var p := placed * Vector3(at.x, 0.0, at.y)
		if keep_on_land and Countryside.in_sea(track, Vector2(p.x, p.z), radius):
			return false
		return not on_road_band(track, Vector2(p.x, p.z), radius)
	var spec := LandmarkMeshes.build(kind, size, clear)
	if spec.is_empty():
		push_warning("Landmark: unknown kind '%s'" % kind)
		return
	rank = spec["rank"]
	clearance = spec.get("clearance", INF)
	footprints.clear()
	var crosses: bool = spec.get("crosses_road", false)
	for f: Vector3 in spec["footprints"]:
		var p := transform * Vector3(f.x, 0.0, f.y)
		if crosses and on_road_band(track, Vector2(p.x, p.z), f.z):
			continue
		footprints.append(Vector3(p.x, p.z, f.z))
	if clear_view:
		_reserve_views(track)
	life_anchors.clear()
	var anchors: Array = spec.get("life_anchors", [])
	for index in anchors.size():
		var a: Dictionary = anchors[index]
		var p := transform * (a["at"] as Vector3)
		var r: float = a["radius"]
		if on_road_band(track, Vector2(p.x, p.z), r + 3.0):
			continue
		var dir := transform.basis * (a.get("dir", Vector3.FORWARD) as Vector3)
		dir.y = 0.0
		life_anchors.append({"position": p, "radius": r, "dir": dir.normalized(), "length": float(a.get("length", r)), "index": index})
	var mat := LandmarkMeshes.material()
	var near := MeshInstance3D.new()
	near.name = "Near"
	near.mesh = spec["near"]
	near.material_override = mat
	add_child(near)
	triangles = LandmarkMeshes.triangle_count(near.mesh)
	if spec.has("far"):
		near.visibility_range_end = LOD_DISTANCE
		near.visibility_range_end_margin = 12.0
		near.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		var far := MeshInstance3D.new()
		far.name = "Far"
		far.mesh = spec["far"]
		far.material_override = mat
		far.visibility_range_begin = LOD_DISTANCE
		far.visibility_range_begin_margin = 12.0
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(far)
	for extra: Dictionary in spec.get("extras", []):
		var node: MeshInstance3D
		if extra.has("spin"):
			var turner := Turner.new()
			turner.speed = extra["spin"]
			node = turner
		elif extra.has("path"):
			var shuttle := Shuttle.new()
			var path: Array = extra["path"]
			shuttle.from = path[0]
			shuttle.to = path[1]
			shuttle.period = extra.get("period", 20.0)
			shuttle.phase = extra.get("phase", 0.0)
			node = shuttle
		else:
			node = MeshInstance3D.new()
		node.position = extra.get("position", Vector3.ZERO)
		node.name = extra["name"]
		node.mesh = extra["mesh"]
		node.material_override = extra["material"]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Lays footprints along the sight line from each focus straight's sample to
## the landmark's origin. Near the road a spot shrinks to what fits beside
## the band (so the frontage on a bend in the way is cleared too), and spots
## with under 2 m to spare are skipped.
func _reserve_views(track: Track) -> void:
	var target := Vector2(position.x, position.z)
	var band := track.road_width / 2.0 + track.verge_width + 1.0
	for d in focus_distances:
		var i := track.index_at_distance(d)
		var from := Vector2(track.samples[i].x, track.samples[i].z)
		var length := from.distance_to(target)
		var step := 3.0
		var k := 1
		while k * step < length:
			var p := from.lerp(target, k * step / length)
			var room := _distance_to_road(track, p) - band - 0.1
			var radius := minf(view_half_width, room)
			if radius >= 2.0:
				footprints.append(Vector3(p.x, p.y, radius))
			k += 1


static func _distance_to_road(track: Track, p: Vector2) -> float:
	var best := INF
	for q in track.samples:
		best = minf(best, Vector2(q.x - p.x, q.z - p.y).length_squared())
	return sqrt(best)


## Whether a circle at `p` (track space, seen from above) of `radius`
## reaches the road, its verges or its walls.
static func on_road_band(track: Track, p: Vector2, radius: float) -> bool:
	var reach := track.road_width / 2.0 + track.verge_width + 1.0 + radius
	var reach_sq := reach * reach
	for q in track.samples:
		if Vector2(q.x - p.x, q.z - p.y).length_squared() < reach_sq:
			return true
	return false


## Every Landmark child of `track`, in scene order.
static func all_on(track: Node) -> Array[Landmark]:
	var out: Array[Landmark] = []
	for child in track.get_children():
		if child is Landmark:
			out.append(child)
	return out


## An extra that turns slowly about its own vertical axis (a toy train on its
## loop of track, a whale circling far off): "spin" radians per second.
class Turner extends MeshInstance3D:
	var speed := 0.2

	func _process(delta: float) -> void:
		rotate_y(speed * delta)


## An extra that glides back and forth between two points (a cable-car
## cabin on its line): a full round trip every `period` seconds, easing in
## and out at the ends, starting `phase` (0..1) of the way round.
class Shuttle extends MeshInstance3D:
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var period := 20.0
	var phase := 0.0
	var _time := 0.0

	func _ready() -> void:
		_time = phase * period
		_move()

	func _process(delta: float) -> void:
		_time = fmod(_time + delta, period)
		_move()

	func _move() -> void:
		# 0 -> 1 -> 0 over one period, smoothed at both stations.
		var t := 1.0 - absf(1.0 - 2.0 * _time / period)
		position = from.lerp(to, smoothstep(0.0, 1.0, t))
