class_name Canopy
## Tunnels of leaves over the road (Jungle): leafy arches from
## JungleProps.canopy_arch set across the road every `canopy_spacing` metres,
## in stretches of `canopy_tunnel` metres with `canopy_gap` metres of open sky
## between them. Built by Scenery when its `canopy` is on.
##
## An arch stays upright whatever the road's bank, its trunks stand clear of
## every part of the track (PropScatter.is_clear), and none goes near the
## start, a landmark or its view, a ramp, or raised road. Each tunnel is one
## MultiMeshInstance3D with no collision, so it never changes the simulation.

## Trunks stand this far beyond the edge of the verge.
const TRUNK_OUT := 3.2
## Ground a trunk needs, seen from above.
const TRUNK_RADIUS := 1.0
## Keep this far (metres along the lap) from the start line, either side.
const START_CLEAR := 40.0
## Keep this far from a landmark's place on the lap and from its view.
const LANDMARK_CLEAR := 35.0
const VIEW_CLEAR := 25.0
## Keep this far before a ramp (the run-up) and after it (the landing).
const RAMP_BEFORE := 40.0
const RAMP_AFTER := 30.0
## Road higher than this above the flat ground (a hill, a bridge) gets no arch.
const MAX_ROAD_HEIGHT := 0.3
## A tunnel needs at least this many arches; shorter runs are left open.
const MIN_ARCHES := 4


## Builds the tunnels under `root` and returns every arch's transform (in
## the track's space), for the animals that perch on them (Life).
static func build(track: Track, scenery: Scenery, scatter: PropScatter, root: Node3D) -> Array[Transform3D]:
	var all: Array[Transform3D] = []
	var tunnels := plan(track, scenery, scatter)
	if tunnels.is_empty():
		return all
	var trunk_x := track.road_width / 2.0 + track.verge_width + TRUNK_OUT
	var mesh := JungleProps.canopy_arch(trunk_x)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/tracks/scenery/prop.gdshader")
	material.set_shader_parameter("sway", 0.004)
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter.track_seed() + 4241
	for t in tunnels.size():
		var arches: Array[Transform3D] = tunnels[t]
		all.append_array(arches)
		for arch in arches:
			for side: float in [-1.0, 1.0]:
				scatter.reserve(arch * Vector3(side * trunk_x, 0.0, 0.0), TRUNK_RADIUS + 0.5)
		var centre := Vector3.ZERO
		for arch in arches:
			centre += arch.origin
		centre /= arches.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		# White instance colours, as PropScatter: Compatibility reads vertex
		# COLOR as black on a MultiMesh without them.
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = arches.size()
		for j in arches.size():
			var at := arches[j]
			mm.set_instance_transform(j, Transform3D(at.basis, at.origin - centre))
			mm.set_instance_color(j, Color.WHITE)
			var shade := Color(1.0, 1.0, 1.0).darkened(rng.randf_range(0.0, 0.14))
			var lin := shade.srgb_to_linear()
			mm.set_instance_custom_data(j, Color(lin.r, lin.g, lin.b, rng.randf()))
		var instance := MultiMeshInstance3D.new()
		instance.name = "Canopy_%d" % t
		instance.position = centre
		instance.multimesh = mm
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(instance)
	return all


## How far left and right of the centre line an arch's trunks stand.
static func trunk_offset(track: Track) -> float:
	return track.road_width / 2.0 + track.verge_width + TRUNK_OUT


## Where the arches go, one list of transforms per tunnel. Pure: the same
## track always gives the same tunnels, and nothing is built.
static func plan(track: Track, scenery: Scenery, scatter: PropScatter) -> Array:
	var trunk_x := track.road_width / 2.0 + track.verge_width + TRUNK_OUT
	var blocked := _blocked_spans(track)
	var elevated := TrackBarriers.elevated_samples(track)
	var spacing := maxf(scenery.canopy_spacing, 2.0)
	var per_tunnel := maxi(roundi(scenery.canopy_tunnel / spacing), MIN_ARCHES)
	var per_gap := maxi(roundi(scenery.canopy_gap / spacing), 1)
	# Every slot round the lap where an arch could stand, or null.
	var slots: Array = []
	var d := spacing * 0.5
	while d < track.length:
		var arch: Variant = null
		var i := track.index_at_distance(d)
		if not _in_spans(d, blocked, track.length) and not elevated[i] \
				and absf(track.samples[i].y) <= MAX_ROAD_HEIGHT:
			var at := _upright(track, i)
			if scatter.is_clear(at * Vector3(trunk_x, 0.0, 0.0), TRUNK_RADIUS) \
					and scatter.is_clear(at * Vector3(-trunk_x, 0.0, 0.0), TRUNK_RADIUS):
				arch = at
		slots.append(arch)
		d += spacing
	# Each unbroken run of free slots holds tunnels from its start, a gap
	# between them; a leftover too short for a tunnel stays open.
	var tunnels: Array = []
	var run: Array[Transform3D] = []
	var gap_left := 0
	for arch: Variant in slots + [null]:
		if arch == null:
			if run.size() >= MIN_ARCHES:
				tunnels.append(run)
			run = []
			gap_left = 0
			continue
		if gap_left > 0:
			gap_left -= 1
			continue
		run.append(arch as Transform3D)
		if run.size() == per_tunnel:
			tunnels.append(run)
			run = []
			gap_left = per_gap
	return tunnels


## The road frame at sample `i` without its bank: +X right, +Y straight up,
## -Z along the lap, on the centre line.
static func _upright(track: Track, i: int) -> Transform3D:
	var back := -track.tangents[i]
	back.y = 0.0
	back = back.normalized()
	var basis := Basis(Vector3.UP.cross(back).normalized(), Vector3.UP, back)
	return Transform3D(basis, track.samples[i])


## Stretches of the lap (start, end in metres) where no arch goes.
static func _blocked_spans(track: Track) -> PackedVector2Array:
	var spans := PackedVector2Array([Vector2(-START_CLEAR, START_CLEAR)])
	for landmark in Landmark.all_on(track):
		var at := landmark.at_distance
		if at < 0.0:
			at = track.distances[track.nearest_index(landmark.global_position)]
		spans.append(Vector2(at - LANDMARK_CLEAR, at + LANDMARK_CLEAR))
		for view in landmark.focus_distances:
			spans.append(Vector2(view - VIEW_CLEAR, view + VIEW_CLEAR))
	for feature in track.features:
		if feature is TrackRamp:
			spans.append(Vector2(feature.distance - RAMP_BEFORE, feature.distance + RAMP_AFTER))
	return spans


static func _in_spans(d: float, spans: PackedVector2Array, length: float) -> bool:
	for s in spans:
		# Spans may run past either end of the lap.
		for shift: float in [-length, 0.0, length]:
			if d + shift >= s.x and d + shift <= s.y:
				return true
	return false
