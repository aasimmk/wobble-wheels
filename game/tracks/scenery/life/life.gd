class_name Life
extends Node3D
## Moving background life of a world (ambient life plan): builds every
## LifeSpec in Scenery.life after the props are scattered, and keeps the
## shared life clock.
##
## Shader motions (circle, hover, leap, wander) are one MultiMesh each,
## moved in a vertex shader; node motions (drift, sail, flypast) are one
## LifeMover each. Nothing has collision, and only the balloon and boats
## that always did cast shadows (LifeSpec.shadows).
##
## `records` keeps what each spec built, with every instance's transform and
## custom data in plain arrays beside the MultiMesh (a headless run reads
## MultiMesh data back as zeros), so life_smoke and scenery_smoke can work
## out every path with LifeMotion.

## The life clock in seconds: `life_clock` in every life shader and the time
## LifeMover reads. Runs slower under Calm screen; --screenshot pins it.
static var clock := 0.0
static var clock_pinned := false
static var pinned_at := 30.0
static var _last_frame := -1

## Flock defaults from the countryside (phase V3).
const BIRD_HEIGHT := 24.0
const DRIFT_HEIGHT := 44.0
const FLYPAST_HEIGHT := 45.0
const BUTTERFLY_RANGE := 40.0
const BUTTERFLY_CHUNK := 48.0
const BUTTERFLY_COLORS := [Color("f6d55c"), Color("fbf8ef"), Color("f4a261"), Color("c3a6e6"), Color("f5a6c8")]
## Ground life keeps this far past the wall line (A3).
const WALL_MARGIN := 3.0
## Leapers start this far past the shoreline (A3).
const SHORE_MARGIN := 20.0
## Flypast lines start and end this far past the ground's edge.
const FLYPAST_REACH := 450.0
## Sideways gap from a flypast line to a landmark taller than it flies (A3).
const FLYPAST_LANDMARK_GAP := 20.0
## Calm screen slows every motion by a third and halves flypasts and leaps.
const CALM_RATE := 2.0 / 3.0
## in_view scoring (LifeSpec.in_view): chase-camera spots every VIEW_STEP
## metres round the lap, VIEW_BACK behind the car and VIEW_HEIGHT up, seeing
## VIEW_HALF_WIDTH degrees either side of the road ahead and at most VIEW_UP
## above level; a thing farther than VIEW_SPECK times its size is a speck.
## A little narrower than the camera, so what is picked stays in view.
const VIEW_STEP := 12.0
const VIEW_BACK := 5.5
const VIEW_HEIGHT := 2.5
const VIEW_HALF_WIDTH := 48.0
const VIEW_UP := 17.0
const VIEW_SPECK := 90.0
const VIEW_FAR := 260.0
## Candidates tried for each in_view home.
const VIEW_TRIES := 40
const VIEW_CELL := 16.0
## Landmark meshes hide what is behind them in squares this wide.
const LANDMARK_CELL := 4.0
## Creatures on perches keep at least this far apart.
const PERCH_SPREAD := 14.0

var records: Array[Dictionary] = []
## The canopy arches over the road (Canopy, set by Scenery before build), for
## the "canopy" perches.
var canopy_arches: Array[Transform3D] = []
## Perches already taken, by anchor, so monkeys and snakes never share one.
var _perches_taken := {}

var _track: Track
var _scenery: Scenery
var _scatter: PropScatter
var _country: Countryside
var _centre := Vector2.ZERO
var _half := Vector2.ZERO
var _calm := false
var _share := 1.0
var _contrails := true
## Landmarks as {"node", "footprints" (track space x, z, r), "top"}.
var _landmarks: Array[Dictionary] = []
var _rate := 1.0
var _sounds: LifeSounds
## in_view: the eyes [position, forward] and what hides things from them,
## circles from above (x, z, radius, top) in a grid of VIEW_CELL. Built on
## first use.
var _eyes: Array[Array] = []
var _blockers := {}
## Top of the landmark meshes in each LANDMARK_CELL square.
var _landmark_tops := {}
## Water lanes (anchor centres) a sail line already uses.
var _used_lanes := {}


func build(track: Track, scenery: Scenery, scatter: PropScatter, country: Countryside) -> void:
	_track = track
	_scenery = scenery
	_scatter = scatter
	_country = country
	_centre = scatter.ground_rect.get_center()
	_half = scatter.ground_rect.size / 2.0
	_calm = Feel.is_calm()
	_rate = CALM_RATE if _calm else 1.0
	_share = Quality.life_scale()
	_contrails = Quality.contrails_enabled()
	for landmark in Landmark.all_on(track):
		_landmarks.append({"node": landmark, "footprints": landmark.footprints, "top": _landmark_top(landmark)})
	var night := track.theme != null and track.theme.time_of_day == WorldTheme.TimeOfDay.NIGHT
	for i in scenery.life.size():
		var spec := scenery.life[i]
		if spec == null or spec.count <= 0:
			continue
		if (spec.night_only and not night) or (spec.day_only and night):
			continue
		if track_id() in spec.skip_tracks:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = scatter.track_seed() + (spec.seed_offset if spec.seed_offset != 0 else 1000 + i * 97)
		var n := count_for(spec.count, _share)
		match spec.motion:
			"circle": _build_circle(spec, rng, n)
			"hover": _build_hover(spec, rng, n)
			"leap": _build_leap(spec, rng, n)
			"wander": _build_wander(spec, rng, n)
			"drift": _build_drift(spec, rng, n)
			"sail": _build_sail(spec, rng, n)
			"flypast": _build_flypast(spec, rng, n)
	_sounds = LifeSounds.new()
	_sounds.name = "Sounds"
	add_child(_sounds)
	_sounds.setup(self)


## The track's id, from its scene file ("greybox_03").
func track_id() -> String:
	return _track.scene_file_path.get_file().get_basename()


## Instances for `count` at a quality share: never fewer than one.
static func count_for(count: int, share: float) -> int:
	if count <= 0:
		return 0
	return maxi(roundi(count * share), 1)


func _process(delta: float) -> void:
	advance_clock(delta, _rate)


## Moves the life clock on once per frame, however many Life nodes run.
static func advance_clock(delta: float, rate := 1.0) -> void:
	var frame := Engine.get_process_frames()
	if frame == _last_frame:
		return
	_last_frame = frame
	if clock_pinned:
		clock = pinned_at
	else:
		clock += delta * rate
	RenderingServer.global_shader_parameter_set(&"life_clock", clock)


## Pin the clock for repeatable stills (DevTools --screenshot).
static func pin_clock(at := 30.0) -> void:
	clock_pinned = true
	pinned_at = at
	clock = at
	RenderingServer.global_shader_parameter_set(&"life_clock", clock)


func _record(spec: LifeSpec, node: Node, mesh: Mesh, xforms: Array[Transform3D], customs: PackedColorArray,
		uniforms := {}, extra_calls := 0) -> Dictionary:
	var n := xforms.size()
	var rec := {"spec": spec, "kind": spec.kind, "motion": spec.motion, "node": node, "mesh": mesh,
		"xforms": xforms, "customs": customs, "uniforms": uniforms, "count": n,
		"draw_calls": 1 + extra_calls, "triangles": LifeMeshes.triangle_count(mesh) * n}
	records.append(rec)
	return rec


# --- Places ---------------------------------------------------------------------

func _min_half() -> float:
	return minf(_half.x, _half.y)


func _rect_reach(dir: Vector2) -> float:
	return minf(_half.x / maxf(absf(dir.x), 0.0001), _half.y / maxf(absf(dir.y), 0.0001))


## The walls' outer edge from the centre line, metres.
func _wall_reach() -> float:
	return _track.road_width / 2.0 + _track.verge_width + PropScatter.WALL_THICKNESS


## A spot on the ground beyond the walls with `clearance` metres of room
## round it plus WALL_MARGIN from the walls, clear of every footprint, the
## start area and the sea. Vector3.INF if none was found.
func _ground_spot(rng: RandomNumberGenerator, clearance: float, band := Vector2(3.0, 35.0), view_size := 0.0, lift := 1.0) -> Vector3:
	if view_size > 0.0:
		return _best_in_view(func() -> Vector3: return _ground_spot(rng, clearance, band), view_size, lift)
	var n := _track.sample_count()
	for attempt in 300:
		var i := rng.randi() % n
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var flat := Vector3(_track.samples[i].x, 0.0, _track.samples[i].z)
		# Near the walls first; further out when the near ground is taken
		# (city frontage).
		var far := band.y + maxf(attempt - 100, 0) * 0.5
		var pos := flat + _track.right_at(i) * side * (_wall_reach() + rng.randf_range(band.x, far) + clearance + WALL_MARGIN)
		if _scatter.is_clear(pos, clearance + WALL_MARGIN) and not Landmark.on_road_band(_track, Vector2(pos.x, pos.z), clearance + WALL_MARGIN):
			return pos
	return Vector3.INF


## `at` moved straight away from the road until a circle of `reach` round it
## keeps WALL_MARGIN past the walls (unchanged when it already does).
func _push_from_walls(at: Vector3, reach: float) -> Vector3:
	var flat := Vector2(at.x, at.z)
	var best := INF
	var nearest := Vector2.ZERO
	for q in _track.samples:
		var d := Vector2(q.x, q.z).distance_squared_to(flat)
		if d < best:
			best = d
			nearest = Vector2(q.x, q.z)
	var need := _wall_reach() + WALL_MARGIN + reach + 0.1
	var dist := sqrt(best)
	if dist >= need or dist < 0.01:
		return at
	var away := (flat - nearest) / dist * (need - dist)
	return at + Vector3(away.x, 0.0, away.y)


## in_view ground life: a spot on the strip between the walls and the
## frontage, `reach` metres of room round it beyond WALL_MARGIN past the
## walls, the best seen of VIEW_TRIES. With `near` (a sample index) and
## `side`, one try a few samples from there on that side (a group's next
## member). Returns [position, sample index, side], or [] if none was found.
func _pavement_spot(rng: RandomNumberGenerator, reach: float, view_size: float, lift: float, near := -1, side := 0.0) -> Array:
	var n := _track.sample_count()
	var best: Array = []
	var best_score := -1
	var tries := VIEW_TRIES if near < 0 else 12
	for attempt in tries:
		var i := rng.randi() % n if near < 0 else posmod(near + rng.randi_range(-3, 3), n)
		var s := (1.0 if rng.randf() < 0.5 else -1.0) if near < 0 else side
		var flat := Vector3(_track.samples[i].x, 0.0, _track.samples[i].z)
		var pos := flat + _track.right_at(i) * s * (_wall_reach() + WALL_MARGIN + reach + rng.randf_range(0.0, 1.5))
		if not _scatter.is_clear(pos, minf(reach, 1.5)) or Landmark.on_road_band(_track, Vector2(pos.x, pos.z), reach + WALL_MARGIN):
			continue
		if near >= 0:
			return [pos, i, s]
		var score := view_score(pos + Vector3.UP * lift, view_size)
		if score > best_score:
			best = [pos, i, s]
			best_score = score
	return best


## A spot on open sea at least SHORE_MARGIN + `margin` past the shoreline.
func _sea_spot(rng: RandomNumberGenerator, margin: float, far := 110.0, view_size := 0.0, lift := 1.0) -> Vector3:
	if view_size > 0.0:
		return _best_in_view(func() -> Vector3: return _sea_spot(rng, margin, far), view_size, lift)
	for attempt in 60:
		var heading := deg_to_rad(_scenery.sea_heading) + rng.randf_range(-0.4, 0.4) * deg_to_rad(_scenery.sea_arc) / 2.0
		var d := Vector2.from_angle(heading)
		var w := Countryside.sea_weight_off(_scenery, d * 1000.0)
		if w < 0.95:
			continue
		var r := Countryside.shore_reach(_half, d, w) + SHORE_MARGIN + margin + rng.randf_range(0.0, far)
		var p := _centre + d * r
		if Landmark.on_road_band(_track, p, margin + 12.0):
			continue
		return Vector3(p.x, Countryside.SEA_LEVEL, p.y)
	return Vector3.INF


## Every place a landmark (or the countryside lake) offers for `anchor`:
## [{"position", "radius", "dir", "landmark"}], in track space.
func anchor_points(anchor: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# "dino_lake#2": only that one of the landmark's anchors (its shore).
	if "#" in anchor:
		var parts := anchor.split("#")
		var all := anchor_points(parts[0])
		var index := int(parts[1])
		for a in all:
			if int(a.get("index", -1)) == index:
				out.append(a)
		return out
	if anchor == "canopy" or anchor == "big_leaf":
		return _perches(anchor)
	if anchor == "lake" and _country:
		for l: Dictionary in _country.landmarks:
			if l["name"] == "lake":
				out.append({"position": (l["position"] as Vector3) + Vector3.UP * 0.05, "radius": float(l["radius"]) * 0.6,
					"dir": Vector3.FORWARD, "landmark": null})
		return out
	for l in _landmarks:
		var node: Landmark = l["node"]
		if String(node.kind) == anchor:
			for a: Dictionary in node.life_anchors:
				var d := a.duplicate()
				d["landmark"] = node
				out.append(d)
	return out


## Perches: single spots a creature sits on, each with the "yaw" that turns
## its face (-Z) to the road and a little toward the cars coming. "canopy":
## the bare middle of each canopy arch's side branches; "big_leaf": a leaf of
## each big-leaf plant. Only spots 3 m past the wall line (A3) and off the
## start area are kept; radius 0, so the creature sits exactly there.
func _perches(anchor: String) -> Array[Dictionary]:
	var spots: Array[Vector3] = []
	if anchor == "canopy" and not canopy_arches.is_empty():
		var trunk_x := Canopy.trunk_offset(_track)
		for arch in canopy_arches:
			for side: float in [-1.0, 1.0]:
				spots.append(arch * JungleProps.canopy_perch(trunk_x, side))
	elif anchor == "big_leaf":
		for set in _scenery.props:
			if set and set.builder == "big_leaf":
				var seat := JungleProps.leaf_seat()
				for at in _scatter.positions_for(set):
					spots.append(at * seat)
	var out: Array[Dictionary] = []
	var start := _track.get_node_or_null("StartArea") as StartArea
	for p in spots:
		# WALL_MARGIN past the wall line: clear_of_track keeps the wall's
		# thickness and a 1 m gap, so a 2.1 m circle reaches 3.1 m past it.
		if not _scatter.clear_of_track(p, WALL_MARGIN - 0.9) \
				or not _clear_of_landmarks(Vector2(p.x, p.z), 0.5, 0.0, 0.0):
			continue
		if start and start.covers(p, 1.0):
			continue
		var i := _track.nearest_index(p)
		var to_road := _track.samples[i] - p
		to_road.y = 0.0
		var face := to_road.normalized() - _track.tangents[i] * 0.6
		out.append({"position": p, "radius": 0.0, "dir": face.normalized(), "landmark": null,
			"perch": true, "yaw": atan2(-face.x, -face.z)})
	return out


## An unused perch from `anchors` for one creature, the best seen of
## VIEW_TRIES with `view_size`; none within PERCH_SPREAD metres of a perch
## already taken, so creatures spread round the lap. Marks it in `used`.
func _perch_spot(rng: RandomNumberGenerator, anchors: Array[Dictionary], used: Array[Vector3], view_size: float,
		lift: float) -> Dictionary:
	var best := {}
	var best_score := -1
	for k in (VIEW_TRIES if view_size > 0.0 else 4):
		var d: Dictionary = anchors[rng.randi() % anchors.size()]
		var p: Vector3 = d["position"]
		var taken := false
		for u in used:
			if u.distance_to(p) < PERCH_SPREAD:
				taken = true
				break
		if taken:
			continue
		var score := view_score(p + Vector3.UP * lift, view_size) if view_size > 0.0 else 0
		if score > best_score:
			best = d
			best_score = score
	if not best.is_empty():
		used.append(best["position"])
	return best


## A point inside one of `anchors`, at least `keep` metres in from its edge;
## with `view_size`, the best seen of VIEW_TRIES.
func _anchor_spot(rng: RandomNumberGenerator, anchors: Array[Dictionary], keep: float, view_size := 0.0, lift := 1.0) -> Dictionary:
	if anchors.is_empty():
		return {}
	if view_size > 0.0:
		var best := {}
		var best_score := -1
		for k in VIEW_TRIES:
			var d := _anchor_spot(rng, anchors, keep)
			var score := view_score((d["position"] as Vector3) + Vector3.UP * lift, view_size)
			if score > best_score:
				best = d
				best_score = score
		return best
	var a: Dictionary = anchors[rng.randi() % anchors.size()]
	var room := maxf(float(a["radius"]) - keep, 0.0)
	var ang := rng.randf() * TAU
	var r := sqrt(rng.randf()) * room
	var d := a.duplicate()
	d["position"] = (a["position"] as Vector3) + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
	return d


## Top of a landmark (track space), from its meshes.
static func _landmark_top(landmark: Landmark) -> float:
	var top := 0.0
	for child in landmark.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh:
			var box := (child as MeshInstance3D).get_aabb()
			top = maxf(top, (landmark.transform * (child as MeshInstance3D).transform * box).end.y)
	return top


## Whether a circle of `radius` at `p` (track space, from above) flying as
## low as `low` keeps `gap` metres from every landmark that reaches that high.
func _clear_of_landmarks(p: Vector2, radius: float, low: float, gap: float, skip: Landmark = null) -> bool:
	for l in _landmarks:
		if l["node"] == skip or float(l["top"]) + gap < low:
			continue
		for f: Vector3 in l["footprints"]:
			if Vector2(f.x, f.y).distance_to(p) < f.z + radius + gap:
				return false
	return true


## A centre for a flock flying at `height` round circles up to `radius`:
## off the road band when it flies below 12 m, clear of tall landmarks.
func _air_centre(rng: RandomNumberGenerator, height: float, radius: float, view_size := 0.0) -> Vector3:
	if view_size > 0.0:
		return _best_in_view(func() -> Vector3:
			var p := _air_centre(rng, height, radius)
			return p if _clear_of_landmark_meshes(p, radius + 8.0, height - 6.0) else Vector3.INF, view_size, height, radius)
	var best := Vector3(_centre.x, 0.0, _centre.y)
	for attempt in 80:
		var a := rng.randf() * TAU
		var p := _centre + Vector2.from_angle(a) * rng.randf_range(0.1, 0.75) * _min_half()
		best = Vector3(p.x, 0.0, p.y)
		if height - 4.0 < 12.0 and Landmark.on_road_band(_track, p, radius + 3.0):
			continue
		if not _clear_of_landmarks(p, radius, height - 4.0, 6.0):
			continue
		return best
	return best


# --- In view (LifeSpec.in_view) ------------------------------------------------

## The best seen of VIEW_TRIES spots from `pick` (Vector3.INF: none), scored
## `lift` metres up; with `ring`, round a circle that wide, as a flock flies.
func _best_in_view(pick: Callable, size: float, lift: float, ring := 0.0) -> Vector3:
	var best := Vector3.INF
	var best_score := -1
	for k in VIEW_TRIES:
		var p: Vector3 = pick.call()
		if p == Vector3.INF:
			continue
		var score := 0
		if ring > 0.0:
			for a in 4:
				score += view_score(p + Vector3(cos(a * PI / 2.0) * ring, lift, sin(a * PI / 2.0) * ring), size)
		else:
			score = view_score(p + Vector3.UP * lift, size)
		if score > best_score:
			best = p
			best_score = score
	return best


## How many chase-camera spots round the lap see `p` (a thing `size` metres
## across): in the view cone, near enough not to be a speck, and past every
## prop and landmark between, each taken as a circle as tall as it stands.
func view_score(p: Vector3, size: float) -> int:
	if _eyes.is_empty():
		_build_view()
	var reach := minf(size * VIEW_SPECK, VIEW_FAR)
	var cos_side := cos(deg_to_rad(VIEW_HALF_WIDTH))
	var tan_up := tan(deg_to_rad(VIEW_UP))
	var flat_p := Vector2(p.x, p.z)
	var score := 0
	for e in _eyes:
		var eye: Vector3 = e[0]
		var flat := flat_p - Vector2(eye.x, eye.z)
		var dist := flat.length()
		if dist < 2.0 or dist > reach:
			continue
		if flat.dot(e[1]) < dist * cos_side or p.y - eye.y > dist * tan_up:
			continue
		if _view_clear(eye, p):
			score += 1
	return score


func _view_clear(eye: Vector3, p: Vector3) -> bool:
	var a := Vector2(eye.x, eye.z)
	var b := Vector2(p.x, p.z)
	var length := a.distance_to(b)
	var seen := {}
	var steps := ceili(length / (VIEW_CELL * 0.5))
	for k in steps + 1:
		var at := a.lerp(b, float(k) / steps)
		var cell := Vector2i(floori(at.x / VIEW_CELL), floori(at.y / VIEW_CELL))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var key := cell + Vector2i(dx, dz)
				if seen.has(key):
					continue
				seen[key] = true
				for c: Vector4 in _blockers.get(key, []):
					var centre := Vector2(c.x, c.y)
					# Whatever stands on the spot itself (its own landmark, the
					# tree it hovers by) does not hide it.
					if centre.distance_to(b) < c.z + 0.5:
						continue
					var q := Geometry2D.get_closest_point_to_segment(centre, a, b)
					if q.distance_to(centre) >= c.z:
						continue
					var f := a.distance_to(q) / maxf(length, 0.01)
					if lerpf(eye.y, p.y, f) < c.w:
						return false
	return true


func _build_view() -> void:
	var every := maxi(roundi(VIEW_STEP / _track.sample_spacing), 1)
	for i in range(0, _track.sample_count(), every):
		var fwd := Vector2(_track.tangents[i].x, _track.tangents[i].z).normalized()
		var at := _track.samples[i] - Vector3(fwd.x, 0.0, fwd.y) * VIEW_BACK + Vector3.UP * VIEW_HEIGHT
		_eyes.append([at, fwd])
	for set in _scenery.props:
		if set == null:
			continue
		var box := set.resolve_mesh().get_aabb()
		if box.end.y < 1.0:
			continue
		for at in _scatter.positions_for(set):
			var sc := at.basis.get_scale().x
			# Trunks and canopies are not solid: take the middle of the prop.
			var r := maxf(box.size.x, box.size.z) * 0.5 * sc * (0.9 if set.frontage else 0.75)
			var c := _scatter.transform * (at * box.get_center())
			_add_blocker(Vector4(c.x, c.z, r, box.end.y * sc))
	# Landmarks by their meshes: the top of each LANDMARK_CELL square they
	# cover (footprints also claim open water and sand, which hide nothing).
	var tops := _landmark_tops
	for l in _landmarks:
		var node: Landmark = l["node"]
		for child in node.get_children():
			var mi := child as MeshInstance3D
			if mi == null or mi.mesh == null or mi.name == "Far" or mi.get_aabb().size.y < 0.6:
				continue
			var xf := node.transform * mi.transform
			var verts := mi.mesh.get_faces()
			for k in range(0, verts.size(), 3):
				var c := xf * ((verts[k] + verts[k + 1] + verts[k + 2]) / 3.0)
				for v in [xf * verts[k], xf * verts[k + 1], xf * verts[k + 2], c]:
					var key := Vector2i(floori((v as Vector3).x / LANDMARK_CELL), floori((v as Vector3).z / LANDMARK_CELL))
					tops[key] = maxf(float(tops.get(key, 0.0)), (v as Vector3).y)
	for key: Vector2i in tops:
		if float(tops[key]) > 0.6:
			_add_blocker(Vector4((key.x + 0.5) * LANDMARK_CELL, (key.y + 0.5) * LANDMARK_CELL, LANDMARK_CELL * 0.5, tops[key]))


## Whether no landmark mesh reaches above `low` within `reach` of `p` (from
## above): a flock circling there keeps clear of bridges and towers whose
## footprints do not show them.
func _clear_of_landmark_meshes(p: Vector3, reach: float, low: float) -> bool:
	if _eyes.is_empty():
		_build_view()
	var n := ceili(reach / LANDMARK_CELL)
	var c := Vector2i(floori(p.x / LANDMARK_CELL), floori(p.z / LANDMARK_CELL))
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var key := c + Vector2i(dx, dz)
			if float(_landmark_tops.get(key, 0.0)) > low and Vector2((key.x + 0.5) * LANDMARK_CELL - p.x, (key.y + 0.5) * LANDMARK_CELL - p.z).length() < reach + LANDMARK_CELL:
				return false
	return true


func _add_blocker(c: Vector4) -> void:
	var lo := Vector2i(floori((c.x - c.z) / VIEW_CELL), floori((c.y - c.z) / VIEW_CELL))
	var hi := Vector2i(floori((c.x + c.z) / VIEW_CELL), floori((c.y + c.z) / VIEW_CELL))
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var key := Vector2i(x, z)
			if not _blockers.has(key):
				_blockers[key] = []
			_blockers[key].append(c)


## A thing's size for in_view scoring (0 when the spec does not ask).
func _view_size(spec: LifeSpec) -> float:
	if not spec.in_view:
		return 0.0
	return LifeMeshes.get_mesh(spec.kind).get_aabb().size.length() * spec.size


# --- Shader motions --------------------------------------------------------------

func _multimesh(mesh: Mesh, n: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = n
	return mm


func _instance(name_: String, mm: MultiMesh, mat: Material) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = name_
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _color_for(spec: LifeSpec, k: int) -> Color:
	if spec.colors.is_empty():
		return Color.WHITE
	return spec.colors[k % spec.colors.size()]


## circle: flocks round a centre. "flock" is the countryside's two flocks
## (phase V3): over the first countryside landmark, or the ground's middle,
## and the second across from it; on themed worlds, with no countryside
## landmarks, the second flock gets a centre of its own (L0b). Any other
## anchor picks free centres, or circles over a landmark's life anchor.
func _build_circle(spec: LifeSpec, rng: RandomNumberGenerator, n: int) -> void:
	var height := BIRD_HEIGHT if spec.height < 0.0 else spec.height
	var scale := 1.3 * spec.size
	var flocks: Array[Vector3] = []
	var skip: Landmark = null
	if spec.anchor == "flock":
		var first := Vector3(_centre.x, 0.0, _centre.y)
		if _country and not _country.landmarks.is_empty():
			first = _country.landmarks[0]["position"]
			flocks = [first + Vector3.UP * height, Vector3(_centre.x, 0.0, _centre.y) * 2.0 - first + Vector3.UP * (height + 6.0)]
		else:
			var own := RandomNumberGenerator.new()
			own.seed = rng.seed + 5
			var second := _air_centre(own, height + 6.0, 21.0, _view_size(spec))
			flocks = [first + Vector3.UP * height, second + Vector3.UP * (height + 6.0)]
	elif spec.anchor == "sky":
		var own := RandomNumberGenerator.new()
		own.seed = rng.seed + 5
		var r := (16.0 if spec.radius < 0.0 else spec.radius) * scale
		for f in (1 if n <= 8 else 2):
			flocks.append(_air_centre(own, height, r, _view_size(spec)) + Vector3.UP * (height + f * 5.0))
	else:
		var anchors := anchor_points(spec.anchor)
		if anchors.is_empty():
			push_warning("Life: no anchor '%s' for %s" % [spec.anchor, spec.kind])
			return
		var spot := anchors[0]
		skip = spot["landmark"]
		flocks = [(spot["position"] as Vector3) + Vector3.UP * height]
		_add_base(spec, spot["position"])
	var mesh := LifeMeshes.get_mesh(spec.kind)
	var paint := spec.colors.size() == 1
	var mm := _multimesh(mesh, n, not paint)
	var xforms: Array[Transform3D] = []
	var customs := PackedColorArray()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for k in n:
		var flock := flocks[k % flocks.size()]
		var at := flock + Vector3(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0), rng.randf_range(-3.0, 3.0))
		var radius := rng.randf_range(9.0, 16.0) if spec.radius < 0.0 else spec.radius * rng.randf_range(0.7, 1.0)
		var speed := rng.randf_range(0.32, 0.48) * (1.0 if k % flocks.size() == 0 else -1.0) * spec.speed
		if spec.anchor != "flock" and spec.anchor != "sky":
			at = flock + Vector3(0.0, rng.randf_range(-0.2, 0.2), 0.0)
		var xform := Transform3D(Basis().scaled(Vector3.ONE * scale), at)
		var phase := rng.randf() * TAU
		var wobble := rng.randf_range(0.8, 2.0) if spec.anchor in ["flock", "sky"] else 0.1
		if spec.anchor != "flock":
			# The shader works in the mesh's own units: keep the circle and
			# the wobble in metres however big the creature is drawn.
			radius /= scale
			wobble /= scale
		var custom := Color(radius, speed, phase, wobble)
		mm.set_instance_transform(k, xform)
		mm.set_instance_custom_data(k, custom)
		if not paint:
			mm.set_instance_color(k, _color_for(spec, k))
		xforms.append(xform)
		customs.append(custom)
		var reach := radius * scale + 1.5 * scale
		lo = Vector3(minf(lo.x, at.x - reach), minf(lo.y, at.y - 3.0 * scale), minf(lo.z, at.z - reach))
		hi = Vector3(maxf(hi.x, at.x + reach), maxf(hi.y, at.y + 3.0 * scale), maxf(hi.z, at.z + reach))
	# The shader flies them round their circles, so cull by the whole flight.
	mm.custom_aabb = AABB(lo - Vector3.ONE * 2.0, hi - lo + Vector3.ONE * 4.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/birds.gdshader")
	mat.set_shader_parameter("mesh_colors", not paint)
	if paint:
		mat.set_shader_parameter("color", spec.colors[0])
	var node := _instance("Circle_%s" % spec.kind, mm, mat)
	var rec := _record(spec, node, mesh, xforms, customs, {}, 1 if spec.base_kind != "" else 0)
	rec["flocks"] = flocks
	rec["anchor_landmark"] = skip


## hover: little loops near the ground over spots: the flower patches
## ("flowers", as the countryside butterflies were), the ground beyond the
## walls ("ground_ring") or a landmark's life anchor. One MultiMesh per
## 48 m chunk, each seen within 40 m.
func _build_hover(spec: LifeSpec, rng: RandomNumberGenerator, n: int) -> void:
	var patches: Array[Vector3] = []
	var skip: Landmark = null
	var lift := maxf(spec.height, 0.0)
	if spec.anchor == "flowers":
		for set in _scenery.props:
			if set and set.builder == "flower_patch":
				for x in _scatter.positions_for(set):
					patches.append(x.origin)
				break
		if spec.in_view:
			# The patches the road sees best first, taken in turn.
			var view := _view_size(spec)
			var scored: Array[Array] = []
			for p in patches:
				scored.append([view_score(p + Vector3.UP * (lift + 0.7), view), p])
			scored.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
			patches.clear()
			for item in scored:
				patches.append(item[1])
	elif spec.anchor == "ground_ring":
		var spot_rng := RandomNumberGenerator.new()
		spot_rng.seed = rng.seed + 9
		for k in maxi(n / 2 + 1, 1):
			if spec.in_view:
				var spot := _pavement_spot(spot_rng, 2.2 * spec.size, _view_size(spec), lift + 0.7)
				if not spot.is_empty():
					patches.append(spot[0])
				continue
			var p := _ground_spot(spot_rng, 2.0 * spec.size)
			if p != Vector3.INF:
				patches.append(p)
	else:
		var anchors := anchor_points(spec.anchor)
		var spot_rng := RandomNumberGenerator.new()
		spot_rng.seed = rng.seed + 9
		for k in maxi(n / 2 + 1, 1):
			var d := _anchor_spot(spot_rng, anchors, 2.0 * spec.size, _view_size(spec), lift + 0.7)
			if not d.is_empty():
				patches.append(d["position"])
				skip = d["landmark"]
	if patches.is_empty():
		return
	var chunks := {}
	var step := 1 if spec.in_view else maxi(patches.size() * 2 / maxi(n, 1), 1)
	var made := 0
	var k := 0
	var palette: Array = BUTTERFLY_COLORS if spec.colors.is_empty() and spec.kind == "butterfly" else Array(spec.colors)
	if palette.is_empty():
		palette = [Color.WHITE]
	while made < n and k < patches.size():
		var patch := patches[k] + Vector3.UP * lift
		k += step
		for b in 2:
			var at := patch + Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6))
			# The loops reach 2.1 m round the spot: keep them WALL_MARGIN past
			# the walls, nudging spots on the flower patches by the walls out.
			at = _push_from_walls(at, 2.2 * spec.size)
			var key := Vector2i(floori(at.x / BUTTERFLY_CHUNK), floori(at.z / BUTTERFLY_CHUNK))
			if not chunks.has(key):
				chunks[key] = []
			var color: Color = palette[rng.randi() % palette.size()]
			chunks[key].append([at, color, rng.randf()])
			made += 1
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/butterflies.gdshader")
	var mesh := LifeMeshes.get_mesh(spec.kind)
	var keys := chunks.keys()
	keys.sort()
	var xforms: Array[Transform3D] = []
	var customs := PackedColorArray()
	var holder := Node3D.new()
	holder.name = "Hover_%s" % spec.kind
	add_child(holder)
	var range_end := BUTTERFLY_RANGE * maxf(spec.size, 1.0)
	for key: Vector2i in keys:
		var list: Array = chunks[key]
		var centre := Vector3.ZERO
		for item: Array in list:
			centre += item[0]
		centre /= list.size()
		# Instance colours (white) on, so COLOR is the mesh's own on the
		# Compatibility renderer too.
		var mm := _multimesh(mesh, list.size(), true)
		for j in list.size():
			var lin: Color = (list[j][1] as Color).srgb_to_linear()
			var local := Transform3D(Basis().scaled(Vector3.ONE * spec.size), (list[j][0] as Vector3) - centre)
			var custom := Color(lin.r, lin.g, lin.b, list[j][2])
			mm.set_instance_transform(j, local)
			mm.set_instance_custom_data(j, custom)
			mm.set_instance_color(j, Color.WHITE)
			xforms.append(Transform3D(local.basis, local.origin + centre))
			customs.append(custom)
		mm.custom_aabb = AABB(Vector3(-BUTTERFLY_CHUNK, -1.0, -BUTTERFLY_CHUNK), Vector3(BUTTERFLY_CHUNK * 2.0, 4.0 * maxf(spec.size, 1.0), BUTTERFLY_CHUNK * 2.0))
		var flies := MultiMeshInstance3D.new()
		flies.name = "Hover_%d_%d" % [key.x, key.y]
		flies.position = centre
		flies.multimesh = mm
		flies.material_override = mat
		flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flies.visibility_range_end = range_end
		flies.visibility_range_end_margin = 5.0
		flies.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		holder.add_child(flies)
	var rec := _record(spec, holder, mesh, xforms, customs)
	rec["anchor_landmark"] = skip


## leap: out of the water and back, from homes on open sea ("sea"), the
## countryside lake ("lake") or a landmark's water anchor.
func _build_leap(spec: LifeSpec, rng: RandomNumberGenerator, n: int) -> void:
	var length := (4.0 * spec.size) if spec.radius < 0.0 else spec.radius
	var high := (1.8 * spec.size) if spec.height < 0.0 else spec.height
	var anchors: Array[Dictionary] = []
	if spec.anchor != "sea":
		anchors = anchor_points(spec.anchor)
	if spec.anchor != "sea" and anchors.is_empty():
		push_warning("Life: no anchor '%s' for %s" % [spec.anchor, spec.kind])
		return
	if spec.anchor == "sea" and not _scenery.sea:
		return
	var homes: Array[Vector3] = []
	var dirs: Array[float] = []
	var skip: Landmark = null
	for k in n:
		var yaw := rng.randf() * TAU
		var flip := PI if rng.randf() < 0.5 else 0.0
		var home := Vector3.INF
		if spec.anchor == "sea":
			home = _sea_spot(rng, length, 45.0, _view_size(spec), high)
			if home != Vector3.INF:
				# Along the shore, so no leap heads at the road (A3).
				var out := Vector2(home.x, home.z) - _centre
				yaw = atan2(out.x, out.y) + PI / 2.0 + flip
		else:
			var d := _anchor_spot(rng, anchors, length * 0.6 + 0.5, _view_size(spec), high)
			if not d.is_empty():
				home = d["position"]
				skip = d["landmark"]
				var along: Vector3 = d.get("dir", Vector3.ZERO)
				if spec.base_kind != "":
					# A fishbowl: jump straight up out of the middle of it.
					home = (anchors[0]["position"] as Vector3) + Vector3.UP * LifeMeshes.get_mesh(spec.base_kind).get_aabb().end.y * spec.size * 0.8
				elif along.length_squared() > 0.5 and float(d.get("length", 0.0)) > float(d["radius"]):
					yaw = atan2(-along.x, -along.z) + flip
		if home == Vector3.INF:
			continue
		homes.append(home)
		dirs.append(yaw)
	if spec.base_kind != "" and not anchors.is_empty():
		_add_base(spec, anchors[0]["position"])
	if homes.is_empty():
		return
	var mesh := LifeMeshes.get_mesh(spec.kind)
	var mm := _multimesh(mesh, homes.size(), true)
	var xforms: Array[Transform3D] = []
	var customs := PackedColorArray()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for k in homes.size():
		var xform := Transform3D(Basis(Vector3.UP, dirs[k]).scaled(Vector3.ONE * spec.size), homes[k])
		var period := 1.2 + spec.interval * rng.randf_range(0.6, 1.4)
		var custom := Color(length / spec.size, high / spec.size, rng.randf(), period)
		mm.set_instance_transform(k, xform)
		mm.set_instance_custom_data(k, custom)
		mm.set_instance_color(k, _color_for(spec, k))
		xforms.append(xform)
		customs.append(custom)
		lo = lo.min(homes[k] - Vector3(length, 8.0, length))
		hi = hi.max(homes[k] + Vector3(length, high + 3.0, length))
	mm.custom_aabb = AABB(lo, hi - lo)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/life/leap.gdshader")
	var period_scale := 2.0 if _calm else 1.0
	mat.set_shader_parameter("period_scale", period_scale)
	var node := _instance("Leap_%s" % spec.kind, mm, mat)
	var rec := _record(spec, node, mesh, xforms, customs, {"leap_time": 1.2, "period_scale": period_scale}, 1 if spec.base_kind != "" else 0)
	rec["anchor_landmark"] = skip


## wander: to and fro along a short line on the ground beyond the walls
## ("ground_ring"), on open sea ("sea"), on the countryside lake ("lake") or
## at a landmark's life anchor.
func _build_wander(spec: LifeSpec, rng: RandomNumberGenerator, n: int) -> void:
	var walk := 2.0 if spec.radius < 0.0 else spec.radius
	var anchors: Array[Dictionary] = []
	if spec.anchor not in ["ground_ring", "sea"]:
		anchors = anchor_points(spec.anchor)
		if anchors.is_empty():
			push_warning("Life: no anchor '%s' for %s" % [spec.anchor, spec.kind])
			return
	if spec.anchor == "sea" and not _scenery.sea:
		return
	var body := LifeMeshes.get_mesh(spec.kind).get_aabb().size.length() * 0.5 * spec.size
	var homes: Array[Vector3] = []
	var dirs: Array[float] = []
	# Perches (canopy branches, leaves): one creature each, facing the road.
	var perched := not anchors.is_empty() and bool(anchors[0].get("perch", false))
	if perched and not _perches_taken.has(spec.anchor):
		_perches_taken[spec.anchor] = [] as Array[Vector3]
	var used: Array[Vector3] = _perches_taken.get(spec.anchor, [] as Array[Vector3])
	var yaws: Array[float] = []
	var skip: Landmark = null
	# Walkers come in little groups, a few metres apart.
	var group := Vector3.INF
	var lead: Array = []
	for k in n:
		var home := Vector3.INF
		if spec.anchor == "ground_ring" and spec.in_view:
			# On the pavement in front of the houses, a few metres apart.
			var spot := _pavement_spot(rng, walk + body, _view_size(spec), body) if k % 3 == 0 or lead.is_empty() \
				else _pavement_spot(rng, walk + body, 0.0, body, lead[1], lead[2])
			if k % 3 == 0 or lead.is_empty():
				lead = spot
			if not spot.is_empty():
				home = spot[0]
		elif spec.anchor == "ground_ring":
			if group == Vector3.INF or k % 3 == 0:
				group = _ground_spot(rng, walk + body + 5.0, Vector2(6.0, 20.0))
			if group != Vector3.INF:
				home = group + Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0))
		elif spec.anchor == "sea":
			home = _sea_spot(rng, walk + body, 110.0, _view_size(spec), body)
		elif perched:
			var d := _perch_spot(rng, anchors, used, _view_size(spec), body)
			if not d.is_empty():
				home = d["position"]
				yaws.append(float(d["yaw"]))
		else:
			var d := _anchor_spot(rng, anchors, walk + body * 0.5, _view_size(spec), body)
			if not d.is_empty():
				home = d["position"]
				skip = d["landmark"]
				if spec.offset > 0.0:
					# On the rim round the anchor (a fountain's edge), not in it.
					var a := rng.randf() * TAU
					home = (anchors[0]["position"] as Vector3) + Vector3(cos(a), 0.0, sin(a)) * float(anchors[0]["radius"]) * spec.offset
		if home == Vector3.INF:
			continue
		home.y += maxf(spec.height, 0.0)
		homes.append(home)
		var yaw := rng.randf() * TAU
		dirs.append(yaws[yaws.size() - 1] if perched else yaw)
	if homes.is_empty():
		return
	var mesh := LifeMeshes.get_mesh(spec.kind)
	var mm := _multimesh(mesh, homes.size(), true)
	var xforms: Array[Transform3D] = []
	var customs := PackedColorArray()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for k in homes.size():
		var xform := Transform3D(Basis(Vector3.UP, dirs[k]).scaled(Vector3.ONE * spec.size), homes[k])
		var custom := Color(walk * rng.randf_range(0.6, 1.0) / spec.size, rng.randf_range(0.25, 0.45) * spec.speed,
			rng.randf() * TAU, spec.hop / spec.size)
		mm.set_instance_transform(k, xform)
		mm.set_instance_custom_data(k, custom)
		mm.set_instance_color(k, _color_for(spec, k))
		xforms.append(xform)
		customs.append(custom)
		lo = lo.min(homes[k] - Vector3(walk + body, 1.0, walk + body))
		hi = hi.max(homes[k] + Vector3(walk + body, body * 2.0 + spec.hop + 1.0, walk + body))
	mm.custom_aabb = AABB(lo, hi - lo)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/life/wander.gdshader")
	mat.set_shader_parameter("wiggle", spec.wiggle)
	if spec.roll:
		mat.set_shader_parameter("roll_radius", mesh.get_aabb().size.y * 0.5)
	var node := _instance("Wander_%s" % spec.kind, mm, mat)
	node.visibility_range_end = 160.0 * maxf(spec.size, 1.0)
	node.visibility_range_end_margin = 10.0
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var rec := _record(spec, node, mesh, xforms, customs, {"step_rate": 6.0})
	rec["anchor_landmark"] = skip


# --- Node motions -----------------------------------------------------------------

func _mover(spec: LifeSpec, mode: LifeMover.Mode, n: int) -> LifeMover:
	var mover := LifeMover.new()
	mover.name = "%s_%s" % [spec.motion.capitalize(), spec.kind]
	mover.mode = mode
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = LifeMeshes.get_mesh(spec.kind)
	mm.instance_count = n
	mover.multimesh = mm
	if spec.kind in ["balloon", "sailboat"]:
		# The old balloon and boats' own look (Countryside._landmark_material).
		mover.material_override = Countryside._landmark_material()
	else:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/tracks/scenery/prop.gdshader")
		mover.material_override = mat
	mover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec.shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mover


func _finish_mover(spec: LifeSpec, mover: LifeMover, reach: AABB, extra_calls := 0) -> Dictionary:
	mover.multimesh.custom_aabb = reach
	add_child(mover)
	var xforms: Array[Transform3D] = []
	for i in mover.params.size():
		xforms.append(mover.transform_at(i, 0.0))
	var rec := _record(spec, mover, mover.multimesh.mesh, xforms, PackedColorArray(), {}, extra_calls)
	rec["mover"] = mover
	return rec


## drift: slow laps far overhead. Several drifters share the lap, spread
## round it and a few metres apart in height.
func _build_drift(spec: LifeSpec, rng: RandomNumberGenerator, n: int) -> void:
	var mover := _mover(spec, LifeMover.Mode.DRIFT, n)
	var height := DRIFT_HEIGHT if spec.height < 0.0 else spec.height
	var centre := Vector3(_centre.x, 0.0, _centre.y)
	if spec.offset > 0.0:
		var a := rng.randf() * TAU
		centre += Vector3(cos(a), 0.0, sin(a)) * spec.offset * _min_half()
	var radius := _min_half() * spec.reach
	var angle0 := float(absi(_scatter.track_seed()) % 628) / 100.0
	var lo := centre - Vector3(radius, 0.0, radius) + Vector3(-30.0, height - 20.0, -30.0)
	var hi := centre + Vector3(radius, 0.0, radius) + Vector3(30.0, height + 40.0, 30.0)
	for k in n:
		mover.params.append([centre, radius, height + k * 4.0, angle0 + TAU * k / n, TAU / 300.0 * spec.speed])
		mover.scales.append(spec.size)
	_finish_mover(spec, mover, AABB(lo, hi - lo))


## sail: boats to and fro on an arc out at sea ("sea", the old boats), or
## along a line on a landmark's water anchor (a river).
func _build_sail(spec: LifeSpec, rng: RandomNumberGenerator, n: int) -> void:
	if spec.anchor == "sea":
		if not _scenery.sea:
			return
		var mover := _mover(spec, LifeMover.Mode.SAIL_ARC, n)
		var centre := Vector3(_centre.x, Countryside.SEA_LEVEL + maxf(spec.height, 0.0), _centre.y)
		var far := 0.0
		var view := _view_size(spec)
		for k in n:
			var heading := deg_to_rad(_scenery.sea_heading) + rng.randf_range(-0.35, 0.35) * deg_to_rad(_scenery.sea_arc) / 2.0
			var radius := _rect_reach(Vector2.from_angle(heading)) + rng.randf_range(70.0, 220.0)
			if view > 0.0:
				# The arc that the road sees best, nearer the shore.
				var best := -1
				for attempt in VIEW_TRIES * 3:
					var h := deg_to_rad(_scenery.sea_heading) + rng.randf_range(-0.5, 0.5) * deg_to_rad(_scenery.sea_arc) / 2.0
					var d := Vector2.from_angle(h)
					var w := Countryside.sea_weight_off(_scenery, d * 1000.0)
					if w < 0.95:
						continue
					var r := Countryside.shore_reach(_half, d, w) + SHORE_MARGIN + view + rng.randf_range(0.0, 160.0)
					var at := _centre + d * r
					var score := view_score(Vector3(at.x, Countryside.SEA_LEVEL + minf(view * 0.25, 1.0), at.y), view)
					if score > best:
						best = score
						heading = h
						radius = r
			var swing := rng.randf_range(0.04, 0.09)
			var phase := rng.randf() * TAU
			var s := rng.randf_range(1.0, 1.6) * spec.size
			mover.params.append([centre, heading, radius, swing, phase])
			mover.scales.append(s)
			far = maxf(far, radius + 30.0)
		_finish_mover(spec, mover, AABB(centre - Vector3(far, 5.0, far), Vector3(far * 2.0, 40.0, far * 2.0)))
		return
	var anchors := anchor_points(spec.anchor)
	if anchors.is_empty():
		push_warning("Life: no anchor '%s' for %s" % [spec.anchor, spec.kind])
		return
	if spec.in_view:
		# Busiest-seen water first.
		var view := _view_size(spec)
		var scored: Array[Array] = []
		for a in anchors:
			var mid: Vector3 = a["position"]
			var along: Vector3 = (a["dir"] as Vector3).normalized() * float(a.get("length", a["radius"])) * 0.6
			var lift := Vector3.UP * minf(view * 0.25, 1.0)
			var score := view_score(mid + lift, view) + view_score(mid + along + lift, view) + view_score(mid - along + lift, view)
			# A lane another boat already sails goes last, so two never share it.
			if _used_lanes.has(mid.round()):
				score -= 10000
			scored.append([score, a])
		scored.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		anchors.clear()
		for item in scored:
			anchors.append(item[1])
	var mover := _mover(spec, LifeMover.Mode.SAIL_LINE, n)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var skip: Landmark = null
	for k in n:
		var a: Dictionary = anchors[k % anchors.size()]
		skip = a["landmark"]
		_used_lanes[(a["position"] as Vector3).round()] = true
		var dir: Vector3 = a["dir"]
		var bow := LifeMeshes.get_mesh(spec.kind).get_aabb().size.z * 0.5 * spec.size
		var half := maxf(float(a.get("length", a["radius"])) - bow, 0.0)
		var mid: Vector3 = (a["position"] as Vector3) + Vector3.UP * maxf(spec.height, 0.0)
		mover.params.append([mid, dir.normalized() * half, rng.randf() * TAU, dir.normalized()])
		mover.scales.append(spec.size)
		lo = lo.min(mid - Vector3(half + 15.0, 3.0, half + 15.0))
		hi = hi.max(mid + Vector3(half + 15.0, 20.0, half + 15.0))
	var rec := _finish_mover(spec, mover, AABB(lo, hi - lo))
	rec["anchor_landmark"] = skip


## flypast: straight passes across the sky over the far end of the track's
## longest straight, so a racer on it sees each one cross the top of the
## screen. Lines keep FLYPAST_LANDMARK_GAP sideways from every landmark
## taller than the flight.
func _build_flypast(spec: LifeSpec, rng: RandomNumberGenerator, n: int) -> void:
	var height := FLYPAST_HEIGHT if spec.height < 0.0 else spec.height
	var lines := flypast_lines(height, spec.climb)
	if lines.is_empty():
		push_warning("Life: no clear line for the %s flypast" % spec.kind)
		return
	var mover := _mover(spec, LifeMover.Mode.FLYPAST, n)
	mover.lines = lines
	mover.climb = spec.climb
	mover.pass_time = 11.0 / spec.speed
	mover.interval = spec.interval * (2.0 if _calm else 1.0)
	for k in n:
		mover.params.append([rng.randf() * (mover.interval + mover.pass_time)])
		mover.scales.append(spec.size)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for line in lines:
		for p in line:
			lo = lo.min(p - Vector3(30.0, 20.0, 30.0))
			hi = hi.max(p + Vector3(30.0, 20.0 + maxf(spec.climb, 0.0), 30.0))
	var extra := 0
	if spec.kind == "jet" and _contrails:
		var trail := MeshInstance3D.new()
		trail.name = "Contrail"
		trail.mesh = _contrail_mesh()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/tracks/scenery/life/contrail.gdshader")
		trail.material_override = mat
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trail.top_level = true
		trail.visible = false
		mover.add_child(trail)
		mover.trail = trail
		mover.tail = mover.multimesh.mesh.get_aabb().end.z
		extra = 1
	_finish_mover(spec, mover, AABB(lo, hi - lo), extra)


## Two lines for flypasts at `height`, [from, to] in track space: across the
## sky ahead of the far end of the longest straight, square to it and turned
## a little. Lines that pass within FLYPAST_LANDMARK_GAP of a landmark that
## reaches up to the flight are skipped.
func flypast_lines(height: float, climb := 0.0) -> Array[PackedVector3Array]:
	var straight := longest_straight()
	var out: Array[PackedVector3Array] = []
	var end_i: int = straight.y
	var fwd := _track.tangents[end_i]
	fwd.y = 0.0
	fwd = fwd.normalized()
	var flat := Vector3(_track.samples[end_i].x, 0.0, _track.samples[end_i].z)
	var reach := _half.length() + FLYPAST_REACH
	for ahead: float in [70.0, 110.0, 40.0, 150.0, 200.0, 0.0]:
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
			var across := fwd.cross(Vector3.UP).normalized().rotated(Vector3.UP, turn)
			var mid := flat + fwd * ahead
			var a := mid - across * reach + Vector3.UP * height
			var b := mid + across * reach + Vector3.UP * height
			if _line_clear(a, b, minf(height, height + climb)):
				out.append(PackedVector3Array([a, b]))
				if out.size() == 2:
					return out
	return out


func _line_clear(a: Vector3, b: Vector3, low: float) -> bool:
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	for l in _landmarks:
		if float(l["top"]) < low - 5.0:
			continue
		for f: Vector3 in l["footprints"]:
			var p := Vector2(f.x, f.y)
			if Geometry2D.get_closest_point_to_segment(p, a2, b2).distance_to(p) < f.z + FLYPAST_LANDMARK_GAP:
				return false
	return true


## The longest run of the lap that bends least, as (first, last) sample
## indices (last may wrap round past the end).
func longest_straight() -> Vector2i:
	var n := _track.sample_count()
	var best := Vector2i(0, 0)
	var best_len := -1
	var start := -1
	for k in n * 2:
		var i := k % n
		var straight := absf(_track.curvature_at(i)) < 0.004
		if straight and start < 0:
			start = k
		if (not straight or k == n * 2 - 1) and start >= 0:
			var length := k - start
			if length > best_len and length <= n:
				best_len = length
				best = Vector2i(start % n, (k - 1) % n)
			start = -1
	return best


func _contrail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var pts: Array[Vector3] = [Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, 1), Vector3(-0.5, 0, 1)]
	var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
	for idx: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[idx])
		st.add_vertex(pts[idx])
	return st.commit()


## A still mesh at an anchor (a fishbowl on the desk).
func _add_base(spec: LifeSpec, at: Vector3) -> void:
	if spec.base_kind == "":
		return
	var base := MeshInstance3D.new()
	base.name = "Base_%s" % spec.base_kind
	base.mesh = LifeMeshes.get_mesh(spec.base_kind)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/tracks/scenery/prop.gdshader")
	base.material_override = mat
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.position = at
	base.scale = Vector3.ONE * spec.size
	add_child(base)
