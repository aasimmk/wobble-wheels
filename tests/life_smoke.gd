extends Node
## Headless checks for ambient life (ambient life plan, A6). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/life_smoke.tscn
## Exits 0 on success, 1 on failure. Plain headless style like the other
## smoke tests. `-- --track=beach` checks one track.
##
## On every track, at High, each LifeSpec builds, its mesh stays inside its
## A4 triangle budget, night_only and day_only follow the theme, and the
## world's life stays inside the A5 budget (8 draw calls, 8,000 triangles).
## Then every instance's path is worked out on the CPU (LifeMotion, the
## shaders' twin) every half second over 120 s of life clock and held to the
## A3 limits:
##   - nothing over the road band (road, verges, walls) below 12 m;
##   - drift and flypast fly 30-60 m up (Toy Room: inside the room and under
##     100 m) and keep 20 m sideways from any landmark that reaches their
##     height;
##   - nothing that flies (circle, drift, flypast) comes within 5 m of a
##     landmark's mesh, apart from the landmark it lives on;
##   - wander and hover keep 3 m past the wall line, off every landmark
##     footprint but their own and off the start area;
##   - leapers stay on open sea 20 m past the shoreline or inside their
##     landmark's water;
##   - nothing below 30 m heads straight at the road: no near-straight 4 s
##     stretch ends more than 20 m nearer it, within 40 m of it;
##   - nothing blinks: no life shader changes its glow over time, leapers
##     only appear and vanish deep under the water, flypasts only far past
##     the ground, and at most one shooting star every 6 s.
## Last, line of sight (see _check_sight): every kind must be seen from the
## road on SIGHT_MIN_SHARE of the lap, past the props and landmarks, and the
## world's life on SIGHT_WORLD_SHARE of it. `--sight-debug` prints what blocks
## each kind; `--shot-dir=DIR` (with a window) saves a still of each.

const SECONDS := 120.0
const STEP := 0.5
const LOW_LIMIT := 12.0
const FLY_LOW := 30.0
const FLY_HIGH := 60.0
const TOY_ROOM_HIGH := 100.0
const LANDMARK_GAP := 5.0
const SIDEWAYS_GAP := 20.0
const WALL_MARGIN := 3.0
const SHORE_MARGIN := 20.0
const APPROACH_WINDOW := 4.0
## A stretch counts as straight when its ends are this share of its length apart.
const STRAIGHTNESS := 0.95
const APPROACH_LIMIT := 20.0
const APPROACH_NEAR := 40.0
const FLYPAST_HIDE_DISTANCE := 300.0
const DRAW_CALL_BUDGET := 8
const TRIANGLE_BUDGET := 8000
const LIFE_SHADERS: Array[String] = ["res://game/tracks/scenery/birds.gdshader", "res://game/tracks/scenery/butterflies.gdshader",
	"res://game/tracks/scenery/life/leap.gdshader", "res://game/tracks/scenery/life/wander.gdshader",
	"res://game/tracks/scenery/life/contrail.gdshader", "res://game/tracks/scenery/prop.gdshader"]
## Grid cell for the road and landmark lookups, metres.
const CELL := 16.0
const MESH_CELL := 5.0
const TIMEOUT_SECONDS := 900.0
## Line of sight: chase-camera spots every SIGHT_STEP metres round the lap,
## EYE_BACK behind and EYE_HEIGHT above the road; the view reaches
## SIGHT_HALF_WIDTH degrees either side of the road ahead, SIGHT_UP above
## and SIGHT_DOWN below level; a thing farther than SIGHT_SPECK times its
## size is a speck.
const SIGHT_LAYER := 1 << 19
const SIGHT_STEP := 12.0
const EYE_BACK := 5.5
const EYE_HEIGHT := 2.5
const SIGHT_HALF_WIDTH := 50.0
const SIGHT_UP := 20.0
const SIGHT_DOWN := 40.0
const SIGHT_SPECK := 100.0
const SIGHT_TIMES := 6
const SIGHT_INSTANCES := 8
const SIGHT_MIN_SHARE := 0.05
const SIGHT_WORLD_SHARE := 0.25

var _failures := 0
var _checks := 0
var _done := false
## The track's landmarks: [{"node", "kind", "top", "footprints"}].
var _marks: Array[Dictionary] = []
var _track: Track
var _debug_sight := false
var _sight_why := {}
var _shape_names: Array[String] = []
## The last sighting: [eye, forward, time index, target]; and for --shot-dir
## the best one per record (the nearest).
var _last_seen: Array = []
var _shots: Array[Array] = []
var _times_for := {}


func _ready() -> void:
	get_tree().create_timer(TIMEOUT_SECONDS).timeout.connect(_on_timeout)
	Quality.forced_level = "high"
	_check_shaders()
	var only: String = DevTools.args.get("track", "")
	var tracks: Array = Game.TRACKS if only == "" else [only]
	for track_id: String in tracks:
		await _check_track(track_id)
	_expect(_checks >= tracks.size() * 4, "reached the end after %d checks" % _checks)
	_done = true
	Quality.forced_level = ""
	print("life_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _on_timeout() -> void:
	if not _done:
		print("FAIL life_smoke did not finish within %.0f s" % TIMEOUT_SECONDS)
		get_tree().quit(1)


## No life shader lets its glow or alpha follow the clock: nothing blinks.
func _check_shaders() -> void:
	for path in LIFE_SHADERS:
		var code := (load(path) as Shader).code
		var bad := ""
		for line in code.split("\n"):
			var l := line.strip_edges()
			if (l.begins_with("EMISSION") or l.begins_with("ALPHA")) and ("life_clock" in l or "TIME" in l):
				bad = l
		_expect(bad == "", "%s: steady glow and alpha%s" % [path.get_file(), "" if bad == "" else " - " + bad])


func _check_track(track_id: String) -> void:
	print("  [%s]" % track_id)
	var track := (load("res://game/tracks/%s.tscn" % track_id) as PackedScene).instantiate() as Track
	add_child(track)
	_track = track
	await get_tree().process_frame
	var life := track.get_node_or_null("Scenery/Life") as Life
	_expect(life != null, "built Scenery/Life")
	if life == null:
		track.queue_free()
		return
	var scenery := track.scenery
	var night := track.theme != null and track.theme.time_of_day == WorldTheme.TimeOfDay.NIGHT
	var scatter := track.get_node("Scenery/Props") as PropScatter
	var road := _road_grid(track)
	var meshes := _landmark_points(track)
	var points := 0
	for key: Vector3i in meshes["cells"]:
		for l: Landmark in meshes["cells"][key]:
			points += (meshes["cells"][key][l] as PackedVector3Array).size()
	print("    (%d landmarks sampled at %d points)" % [Landmark.all_on(track).size(), points])
	var start := track.get_node("StartArea") as StartArea
	var toy_room := track_id == "toy_room"
	_marks.clear()
	for landmark in Landmark.all_on(track):
		_marks.append({"node": landmark, "kind": String(landmark.kind), "top": Life._landmark_top(landmark), "footprints": landmark.footprints})

	# Every spec builds what it should, and only at its time of day.
	var built := {}
	for rec in life.records:
		built[rec["spec"]] = rec
	for spec in scenery.life:
		if spec == null:
			continue
		var wanted := spec.count > 0 and not (spec.night_only and not night) and not (spec.day_only and night) \
			and not track_id in spec.skip_tracks
		var rec: Dictionary = built.get(spec, {})
		var got: int = rec.get("count", 0)
		_expect((got > 0) == wanted, "%s %s: %s" % [spec.kind, spec.motion,
			("%d built" % got) if wanted else ("not built (%s)" % ("left out here" if track_id in spec.skip_tracks else "day" if spec.night_only else "night"))])
	var calls := 0
	var tris := 0
	for rec in life.records:
		var kind: String = rec["kind"]
		var mesh: Mesh = rec["mesh"]
		var count := LifeMeshes.triangle_count(mesh)
		_expect(mesh is ArrayMesh and count > 0 and count <= LifeMeshes.budget(kind),
			"%s mesh: %d triangles, budget %d" % [kind, count, LifeMeshes.budget(kind)])
		calls += rec["draw_calls"]
		tris += rec["triangles"]
	_expect(calls <= DRAW_CALL_BUDGET and tris <= TRIANGLE_BUDGET,
		"life budget: %d draw calls (at most %d), %d triangles (at most %d)" % [calls, DRAW_CALL_BUDGET, tris, TRIANGLE_BUDGET])

	for rec in life.records:
		_check_paths(track, life, rec, road, meshes, start, scatter, toy_room)
	if Game.is_arena(track_id):
		_check_arena_life(track)
	else:
		await _check_sight(track, life)
	await _take_shots(track_id)
	track.queue_free()
	await get_tree().process_frame


## Arena plan, A8: an arena's life is its stadium kit's (the crowd's wave,
## flags on the stand roofs, a blimp over an open-air arena), in plain
## sight round the whole floor, so the Life sight share does not apply.
## The blimp keeps at least 12 m over the road (A3) and a dome's roof is at
## least ArenaKit.MIN_ROOF up; nothing of it crosses the floor lower down.
func _check_arena_life(track: Track) -> void:
	var kit := track.theme.arena_kit
	var arena := track.get_node_or_null("Arena")
	_expect(arena != null, "arena: built the stadium kit")
	if arena == null:
		return
	_expect(arena.has_node("Crowd") or arena.has_node("PaintedCrowd"), "arena: a crowd on the stands")
	_expect(arena.has_node("RoofFlags"), "arena: flags on the stand roofs")
	var highest_road := -INF
	for p in track.samples:
		highest_road = maxf(highest_road, p.y)
	if kit.dome:
		var dome := arena.get_node_or_null("Dome") as Node3D
		_expect(dome != null and dome.scale.y >= ArenaKit.MIN_ROOF, "arena: the dome roof is %.0f m up (at least %.0f)" % [dome.scale.y if dome else 0.0, ArenaKit.MIN_ROOF])
		_expect(not arena.has_node("Blimp"), "arena: no blimp under a dome")
	elif kit.blimp:
		var blimp := arena.get_node_or_null("Blimp") as Node3D
		_expect(blimp != null and blimp.global_position.y - highest_road >= 12.0,
			"arena: the blimp circles %.0f m over the road (at least 12)" % [blimp.global_position.y - highest_road if blimp else 0.0])


func _check_paths(track: Track, life: Life, rec: Dictionary, road: Dictionary, meshes: Dictionary,
		start: StartArea, scatter: PropScatter, toy_room: bool) -> void:
	var spec: LifeSpec = rec["spec"]
	var motion: String = rec["motion"]
	var name_ := "%s %s" % [spec.kind, motion]
	var own: Landmark = rec.get("anchor_landmark")
	var band := track.road_width / 2.0 + track.verge_width + PropScatter.WALL_THICKNESS
	var problems := {}
	var flies := motion in ["circle", "drift", "flypast"]
	var grounded := motion in ["wander", "hover"]
	var anchors: Array[Dictionary] = []
	if spec.anchor not in ["sky", "flock", "sea", "ground_ring", "flowers"]:
		anchors = life.anchor_points(spec.anchor)
	var steps := int(SECONDS / STEP)
	var lowest := INF
	var highest := -INF
	for i in rec["count"]:
		var road_d := PackedFloat32Array()
		var ys := PackedFloat32Array()
		var at := PackedVector3Array()
		var shown_before := LifeMotion.is_shown(rec, i, 0.0)
		for s in steps + 1:
			var t := s * STEP
			var p := LifeMotion.position(rec, i, t)
			var shown := LifeMotion.is_shown(rec, i, t)
			var d := _road_distance(road, p)
			road_d.append(d)
			ys.append(p.y if shown else INF)
			at.append(p)
			if shown != shown_before:
				_blink_check(rec, i, t, road, problems)
			shown_before = shown
			if not shown:
				continue
			lowest = minf(lowest, p.y)
			highest = maxf(highest, p.y)
			if p.y < LOW_LIMIT and d < band:
				problems["over the road band at %.1f m up" % p.y] = true
			if motion in ["drift", "flypast"]:
				var top := TOY_ROOM_HIGH if toy_room else FLY_HIGH + maxf(spec.climb, 0.0) + 2.0
				if p.y < FLY_LOW - 2.0 or p.y > top:
					problems["flies at %.0f m, outside %.0f-%.0f m" % [p.y, FLY_LOW, top]] = true
				if toy_room and not scatter.ground_rect.has_point(Vector2(p.x, p.z)):
					problems["leaves the Toy Room"] = true
				var tall := _near_tall_landmark(life, p)
				if tall != "":
					problems["within %.0f m sideways of the %s" % [SIDEWAYS_GAP, tall]] = true
			if flies:
				var near := _near_landmark_mesh(meshes, p, own)
				if near != "":
					problems["within %.0f m of the %s mesh" % [LANDMARK_GAP, near]] = true
			if grounded:
				if anchors.is_empty() or own == null:
					if d < band + WALL_MARGIN - 0.05:
						problems["%.1f m from the road centre, inside the wall margin" % d] = true
					var on := _on_footprint(life, p, own)
					if on != "":
						problems["on the %s footprint" % on] = true
				if start.covers(p, 0.0):
					problems["on the start area"] = true
			if motion == "leap" and p.y > -0.5:
				if spec.anchor == "sea":
					var off := Vector2(p.x, p.z) - scatter.ground_rect.get_center()
					var dir := off.normalized()
					var w := Countryside.sea_weight_off(track.scenery, off)
					if w < 0.9 or off.length() < Countryside.shore_reach(scatter.ground_rect.size / 2.0, dir, w) + SHORE_MARGIN - 0.5:
						problems["leaps less than %.0f m past the shoreline" % SHORE_MARGIN] = true
				elif not _inside_anchor(anchors, p):
					problems["leaps outside its water"] = true
		# Heading straight at the road while low: a near-straight stretch
		# (circling flocks turn away) that ends much nearer it.
		var window := int(APPROACH_WINDOW / STEP)
		for s in steps + 1 - window:
			var y0 := ys[s]
			var y1 := ys[s + window]
			if minf(y0, y1) >= FLY_LOW or y0 == INF or y1 == INF:
				continue
			var arc := 0.0
			for k in window:
				arc += at[s + k].distance_to(at[s + k + 1])
			if at[s].distance_to(at[s + window]) < arc * STRAIGHTNESS:
				continue
			if road_d[s] - road_d[s + window] > APPROACH_LIMIT and road_d[s + window] < APPROACH_NEAR:
				problems["heads %.0f m at the road in %.0f s below %.0f m" % [road_d[s] - road_d[s + window], APPROACH_WINDOW, FLY_LOW]] = true
	if spec.kind == "shooting_star":
		var mover: LifeMover = rec["mover"]
		if rec["count"] > 1 or mover.interval + mover.pass_time < 6.0:
			problems["more than one shooting star every 6 s"] = true
	var keys := problems.keys()
	_expect(keys.is_empty(), "%s (%d): A3 limits over %.0f s, %.1f-%.1f m up%s" % [name_, rec["count"], SECONDS,
		lowest, highest, "" if keys.is_empty() else " - " + "; ".join(PackedStringArray(keys.slice(0, 4)))])


## A leaper or a flypast appearing or vanishing must do it out of sight:
## leapers deep under the water, flypasts far past the ground.
func _blink_check(rec: Dictionary, i: int, t: float, road: Dictionary, problems: Dictionary) -> void:
	match String(rec["motion"]):
		"leap":
			var custom: Color = rec["customs"][i]
			var xform: Transform3D = rec["xforms"][i]
			var scale := xform.basis.get_scale().x
			var edge := (-1.25 * custom.g - 0.3) * scale
			var half := (rec["mesh"] as Mesh).get_aabb().size.length() * 0.5 * scale
			if edge + half > 0.0:
				problems["shows above the water as it appears (%.1f m)" % (edge + half)] = true
		"flypast":
			var mover: LifeMover = rec["mover"]
			for line in mover.lines:
				for p in line:
					var near := INF
					for q in _track.samples:
						near = minf(near, Vector2(q.x - p.x, q.z - p.z).length())
					if near < FLYPAST_HIDE_DISTANCE:
						problems["appears %.0f m from the road" % near] = true
		_:
			problems["vanishes at %.1f s" % t] = true


# --- Line of sight from the road --------------------------------------------------

## Life the racers never see is wasted, and frontage hides a lot of it. From
## a chase-camera spot every SIGHT_STEP metres round the lap, a spec counts as
## seen when one of its instances, at one of a few sampled times, sits inside
## the camera's view cone, near enough to be more than a speck and inside its
## draw range, with a clear ray past every prop and landmark mesh. Each spec
## must be seen from SIGHT_MIN_SHARE of the lap, and the world's life from
## SIGHT_WORLD_SHARE of it.
func _check_sight(track: Track, life: Life) -> void:
	_debug_sight = DevTools.args.has("sight-debug")
	_shape_names.clear()
	var space := track.get_world_3d().space
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_space(body, space)
	PhysicsServer3D.body_set_collision_layer(body, SIGHT_LAYER)
	PhysicsServer3D.body_set_collision_mask(body, 0)
	var shapes: Array[RID] = []
	var keep: Array[Shape3D] = []
	var occluders := 0
	# Props from their placements: a headless run reads MultiMesh data back
	# as zeros.
	var scatter := track.get_node("Scenery/Props") as PropScatter
	for set in track.scenery.props:
		if set == null:
			continue
		var faces := set.resolve_mesh().get_faces()
		for at in scatter.positions_for(set):
			if _add_mesh(body, faces, scatter.transform * at, keep):
				occluders += 1
				_shape_names.append(set.id)
	for node in _occluders(track):
		var mi := node as MeshInstance3D
		if _add_mesh(body, mi.mesh.get_faces(), mi.global_transform, keep):
			occluders += 1
			_shape_names.append(str(mi.get_parent().name) + "/" + str(mi.name))
	await get_tree().physics_frame
	var state := PhysicsServer3D.space_get_direct_state(space)
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = SIGHT_LAYER
	query.hit_back_faces = true
	query.hit_from_inside = true
	var eyes: Array[Array] = []
	var every := maxi(roundi(SIGHT_STEP / track.sample_spacing), 1)
	for i in range(0, track.sample_count(), every):
		var fwd := track.tangents[i]
		fwd.y = 0.0
		fwd = fwd.normalized()
		eyes.append([track.samples[i] - fwd * EYE_BACK + Vector3.UP * EYE_HEIGHT, fwd])
	var any_seen := PackedByteArray()
	any_seen.resize(eyes.size())
	var report := PackedStringArray()
	for rec in life.records:
		var targets := _sight_targets(rec)
		var seen := 0
		var shot: Array = []
		for e in eyes.size():
			if _sees(state, query, eyes[e][0], eyes[e][1], targets):
				seen += 1
				any_seen[e] = 1
				if shot.is_empty() or (_last_seen[0] as Vector3).distance_to(_last_seen[3]) < (shot[0] as Vector3).distance_to(shot[3]):
					shot = _last_seen
		if not shot.is_empty():
			_shots.append([rec, shot, _sight_times(rec)[shot[2]]])
		var share := float(seen) / eyes.size()
		if _debug_sight:
			var why := PackedStringArray()
			for key: String in _sight_why:
				var idx := int(key.get_slice(" ", 3))
				why.append("%s(%s)=%d" % [key, _shape_names[idx] if idx < _shape_names.size() else "?", _sight_why[key]])
			print("      DBG %s near=%s: %s" % [rec["kind"], _nearest(eyes, targets), ", ".join(why)])
			print("      DBG   homes %s" % [(rec["xforms"] as Array).map(func(x: Transform3D) -> Vector3: return x.origin.round())])
			_sight_why.clear()
		report.append("%s %.0f%%" % [rec["kind"], share * 100.0])
		_expect(share >= SIGHT_MIN_SHARE, "%s %s: seen from the road on %.0f%% of the lap (at least %.0f%%)" % [rec["kind"], rec["motion"], share * 100.0, SIGHT_MIN_SHARE * 100.0])
	var world := 0
	for b in any_seen:
		world += b
	var world_share := float(world) / maxi(eyes.size(), 1)
	_expect(world_share >= SIGHT_WORLD_SHARE, "life seen from %.0f%% of the lap (at least %.0f%%; %d occluders)" % [world_share * 100.0, SIGHT_WORLD_SHARE * 100.0, occluders])
	PhysicsServer3D.free_rid(body)
	keep.clear()


func _sight_times(rec: Dictionary) -> Array:
	return _times_for.get(rec["kind"] + String(rec["motion"]), [0.0])


## --shot-dir=DIR (run without --headless): a still per kind from the
## nearest road spot that sees it, framed like the chase camera (68 degrees,
## looking down the road a little below level).
func _take_shots(track_id: String) -> void:
	var dir: String = DevTools.args.get("shot-dir", "")
	if dir == "" or DisplayServer.get_name() == "headless":
		_shots.clear()
		return
	var camera := Camera3D.new()
	camera.fov = 68.0
	camera.far = 3000.0
	add_child(camera)
	camera.current = true
	for item in _shots:
		var rec: Dictionary = item[0]
		var seen: Array = item[1]
		Life.pin_clock(float(item[2]))
		var eye: Vector3 = seen[0]
		var fwd: Vector3 = seen[1]
		camera.look_at_from_position(eye, eye + fwd * 5.5 + Vector3.DOWN * 1.4)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path := "%s/%s_%s.png" % [dir, track_id, rec["kind"]]
		get_viewport().get_texture().get_image().save_png(path)
		print("    shot %s (%.0f m away)" % [path, eye.distance_to(seen[3])])
	camera.queue_free()
	Life.clock_pinned = false
	_shots.clear()


## Meshes that hide what is behind them: every MeshInstance3D under Scenery
## (but the life) and under each landmark (but its far LOD). Props come from
## their placements instead.
func _occluders(track: Track) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [track.get_node("Scenery")]
	for landmark in Landmark.all_on(track):
		if not track.get_node("Scenery").is_ancestor_of(landmark):
			stack.append(landmark)
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Life or n.name == "Far":
			continue
		if n is GeometryInstance3D and not (n as GeometryInstance3D).visible:
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var box: AABB = (n as VisualInstance3D).get_aabb()
			# Flat sheets (sea, lawns, water) hide nothing standing on them.
			if box.size.y > 0.6:
				out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out


func _nearest(eyes: Array[Array], targets: Array[Array]) -> String:
	var best := INF
	for e in eyes:
		for list: Array in targets:
			for item: Array in list:
				best = minf(best, (e[0] as Vector3).distance_to(item[0]))
	var item0: Array = targets[0][0] if not targets.is_empty() and not (targets[0] as Array).is_empty() else [Vector3.ZERO, 0.0, 0.0]
	return "%.0f m (size %.1f, range %.0f)" % [best, item0[1], item0[2]]


## Adds `faces` (a mesh's triangles) at `at` to the sight body, the scale
## baked in because physics shapes take rigid transforms.
func _add_mesh(body: RID, faces: PackedVector3Array, at: Transform3D, keep: Array[Shape3D]) -> bool:
	if faces.is_empty():
		return false
	var sc := at.basis.get_scale()
	if not sc.is_equal_approx(Vector3.ONE):
		faces = faces.duplicate()
		for f in faces.size():
			faces[f] = faces[f] * sc
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	keep.append(shape)
	PhysicsServer3D.body_add_shape(body, shape.get_rid(), Transform3D(at.basis.orthonormalized(), at.origin))
	return true


## Points to look for, one list per sampled time: [[position, size, range]].
## Leapers are looked for at the top of their jump, flypasts while they fly.
func _sight_targets(rec: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	var mesh: Mesh = rec["mesh"]
	var size := mesh.get_aabb().size.length()
	# Aim at the middle of the body, not its feet or keel.
	var middle := maxf(mesh.get_aabb().get_center().y, 0.1)
	var node: Node = rec["node"]
	var reach := INF
	if node is GeometryInstance3D and (node as GeometryInstance3D).visibility_range_end > 0.0:
		reach = (node as GeometryInstance3D).visibility_range_end
	elif rec["motion"] == "hover":
		reach = Life.BUTTERFLY_RANGE * maxf((rec["spec"] as LifeSpec).size, 1.0)
	var n: int = rec["count"]
	var pick := maxi(n / SIGHT_INSTANCES, 1)
	var times: Array[float] = []
	if rec["motion"] == "flypast":
		for s in 240:
			if LifeMotion.is_shown(rec, 0, s * 0.5):
				times.append(s * 0.5)
		var thin: Array[float] = []
		for k in range(0, times.size(), maxi(times.size() / 12, 1)):
			thin.append(times[k])
		times = thin
	else:
		for s in SIGHT_TIMES:
			times.append(s * 60.0 / SIGHT_TIMES)
	_times_for[rec["kind"] + String(rec["motion"])] = times
	for t in times:
		var list: Array = []
		for i in range(0, n, pick):
			var p: Vector3
			var s: float = size
			var scale := 1.0
			if rec["motion"] == "leap":
				var custom: Color = rec["customs"][i]
				var xform: Transform3D = rec["xforms"][i]
				p = xform * Vector3(0.0, custom.g - 0.3, 0.0)
				scale = xform.basis.get_scale().x
				s *= scale
			else:
				if not LifeMotion.is_shown(rec, i, t):
					continue
				p = LifeMotion.position(rec, i, t)
				var xform: Transform3D = rec["xforms"][i]
				scale = xform.basis.get_scale().x
				if rec.has("mover"):
					scale = (rec["mover"] as LifeMover).scales[i]
				s *= scale
			list.append([p + Vector3.UP * middle * scale, s, reach])
		out.append(list)
		if rec["motion"] == "leap":
			break
	return out


func _sees(state: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D, eye: Vector3, fwd: Vector3, targets: Array[Array]) -> bool:
	var cos_side := cos(deg_to_rad(SIGHT_HALF_WIDTH))
	for ti in targets.size():
		var list: Array = targets[ti]
		for item: Array in list:
			var p: Vector3 = item[0]
			var d := p - eye
			var dist := d.length()
			if dist < 1.0 or dist > minf(float(item[2]), float(item[1]) * SIGHT_SPECK):
				continue
			var flat := Vector3(d.x, 0.0, d.z)
			if flat.length() < 0.5 or flat.normalized().dot(fwd) < cos_side:
				continue
			var up := rad_to_deg(atan2(d.y, flat.length()))
			if up > SIGHT_UP or up < -SIGHT_DOWN:
				continue
			query.from = eye
			query.to = p
			var hit := state.intersect_ray(query)
			if hit.is_empty():
				_last_seen = [eye, fwd, ti, p]
				return true
			if _debug_sight:
				var key := "blocked by shape %d" % int(hit["shape"])
				_sight_why[key] = int(_sight_why.get(key, 0)) + 1
	return false


# --- Road, landmarks and anchors ------------------------------------------------

## The centre line in a grid of CELL metres: {Vector2i: PackedVector2Array}.
func _road_grid(track: Track) -> Dictionary:
	var grid := {}
	for q in track.samples:
		var key := Vector2i(floori(q.x / CELL), floori(q.z / CELL))
		var list: PackedVector2Array = grid.get(key, PackedVector2Array())
		list.append(Vector2(q.x, q.z))
		grid[key] = list
	return grid


## Flat distance from `p` to the nearest centre-line sample (up to about
## 3 cells; further is reported as 999).
func _road_distance(grid: Dictionary, p: Vector3) -> float:
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	var best := INF
	var flat := Vector2(p.x, p.z)
	for ring in 4:
		for dx in range(-ring, ring + 1):
			for dz in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var cell: Variant = grid.get(c + Vector2i(dx, dz))
				if cell == null:
					continue
				for q in cell as PackedVector2Array:
					best = minf(best, q.distance_squared_to(flat))
		if best < INF and sqrt(best) <= ring * CELL:
			return sqrt(best)
	return 4.0 * CELL if best == INF else minf(sqrt(best), 4.0 * CELL)


## Points over every landmark mesh, about 1.5 m apart, in a grid of
## MESH_CELL: {"cells": {Vector3i: [PackedVector3Array, Landmark]...}}.
func _landmark_points(track: Track) -> Dictionary:
	var cells := {}
	for landmark in Landmark.all_on(track):
		var near := landmark.get_node_or_null("Near") as MeshInstance3D
		if near == null or near.mesh == null:
			continue
		var xform := landmark.transform * near.transform
		for s in near.mesh.get_surface_count():
			var arrays := near.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: Variant = arrays[Mesh.ARRAY_INDEX]
			var order := PackedInt32Array(idx) if idx != null and (idx as PackedInt32Array).size() > 0 else PackedInt32Array(range(verts.size()))
			for k in range(0, order.size() - 2, 3):
				var a := xform * verts[order[k]]
				var b := xform * verts[order[k + 1]]
				var c := xform * verts[order[k + 2]]
				var steps := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 1.5), 1, 60)
				for u in steps + 1:
					for v in steps + 1 - u:
						var p := a + (b - a) * (float(u) / steps) + (c - a) * (float(v) / steps)
						var key := Vector3i(floori(p.x / MESH_CELL), floori(p.y / MESH_CELL), floori(p.z / MESH_CELL))
						if not cells.has(key):
							cells[key] = {}
						var by: Dictionary = cells[key]
						var list: PackedVector3Array = by.get(landmark, PackedVector3Array())
						list.append(p)
						by[landmark] = list
	return {"cells": cells}


## The kind of a landmark (other than `own`) whose mesh is within
## LANDMARK_GAP of `p`, or "".
func _near_landmark_mesh(meshes: Dictionary, p: Vector3, own: Landmark) -> String:
	var cells: Dictionary = meshes["cells"]
	var c := Vector3i(floori(p.x / MESH_CELL), floori(p.y / MESH_CELL), floori(p.z / MESH_CELL))
	var gap_sq := LANDMARK_GAP * LANDMARK_GAP
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				var by: Variant = cells.get(c + Vector3i(dx, dy, dz))
				if by == null:
					continue
				for landmark: Landmark in by:
					if landmark == own:
						continue
					for q in by[landmark] as PackedVector3Array:
						if q.distance_squared_to(p) < gap_sq:
							return String(landmark.kind)
	return ""


## A landmark (other than the toy room's walls round everything) that
## reaches `p`'s height and stands within SIDEWAYS_GAP of it, or "".
func _near_tall_landmark(life: Life, p: Vector3) -> String:
	for m in _marks:
		if m["kind"] == "room_walls" or float(m["top"]) < p.y - 5.0:
			continue
		for f: Vector3 in m["footprints"]:
			if Vector2(f.x, f.y).distance_to(Vector2(p.x, p.z)) < f.z + SIDEWAYS_GAP - 1.0:
				return m["kind"]
	return ""


func _on_footprint(life: Life, p: Vector3, own: Landmark) -> String:
	for m in _marks:
		if m["node"] == own or m["kind"] == "room_walls":
			continue
		for f: Vector3 in m["footprints"]:
			if Vector2(f.x, f.y).distance_to(Vector2(p.x, p.z)) < f.z:
				return m["kind"]
	return ""


func _inside_anchor(anchors: Array[Dictionary], p: Vector3) -> bool:
	for a in anchors:
		var c: Vector3 = a["position"]
		if Vector2(c.x - p.x, c.z - p.z).length() <= float(a["radius"]) + 0.5:
			return true
	return false


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("    ok   %s" % what)
	else:
		_failures += 1
		print("    FAIL %s" % what)
