extends Node
## Headless checks for the countryside scenery (roadmap step 11: phase V3 and
## content plan A3). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/scenery_smoke.tscn
## Exits 0 on success, 1 on failure. Plain headless style like the other
## smoke tests.
##
## On every track: each scattered prop and landmark is outside the road,
## verge and wall of every part of the track (checked by brute force against
## every stretch of the centre line, not with PropScatter's own grid), off
## every shortcut and out of the lobes a shortcut crosses, not under a bridge
## and not on the start area; what is drawn matches positions_for(); the
## placements are the same in a second build; and nothing has collision.

## Slack the brute-force checks allow below PropScatter's own gaps, so the
## test checks the rule (outside the wall) and not the exact margin.
const WALL_THICKNESS := 0.5
## A watchdog: if the checks have not finished by then, fail rather than hang.
const TIMEOUT_SECONDS := 240.0

var _failures := 0
var _checks := 0
var _done := false
## The bird, butterfly, balloon and boat placements the old Countryside
## fields built, recorded before the ambient life migration (life plan L0).
const LIFE_GOLDEN := "res://tests/data/life_l0_golden.json"
var _golden: Variant


func _ready() -> void:
	get_tree().create_timer(TIMEOUT_SECONDS).timeout.connect(_on_timeout)
	# The life record below was taken at High.
	Quality.forced_level = "high"
	_golden = JSON.parse_string(FileAccess.get_file_as_string(LIFE_GOLDEN))
	for track_id in Game.TRACKS:
		await _check_track(track_id)
	# Guard against a run that dies part way (a runtime error aborts a
	# function silently): every track must have run all its checks.
	_expect(_checks >= Game.TRACKS.size() * 10, "reached the end after %d checks" % _checks)
	_done = true
	print("scenery_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _on_timeout() -> void:
	if not _done:
		print("FAIL scenery_smoke did not finish within %.0f s" % TIMEOUT_SECONDS)
		get_tree().quit(1)


func _check_track(track_id: String) -> void:
	print("  [%s]" % track_id)
	var packed := load("res://game/tracks/%s.tscn" % track_id) as PackedScene
	var started := Time.get_ticks_usec()
	var track := packed.instantiate() as Track
	add_child(track)
	var build_ms := (Time.get_ticks_usec() - started) / 1000.0
	await get_tree().process_frame
	_expect(track.scenery != null, "has scenery (track build %.0f ms in all)" % build_ms)
	if track.scenery == null:
		track.queue_free()
		return
	var scatter := track.get_node_or_null("Scenery/Props") as PropScatter
	var country := track.get_node_or_null("Scenery/Countryside") as Countryside
	_expect(scatter != null and country != null, "built Scenery/Props and Scenery/Countryside")
	if scatter == null or country == null:
		track.queue_free()
		return

	var lobes := _shortcut_lobes(track)
	if not track.paths.is_empty():
		_expect(not lobes.is_empty(), "found the lobe(s) the shortcut crosses (%d)" % lobes.size())
	var start := track.get_node("StartArea") as StartArea

	# Beach landmarks marked keep_on_land stop at the shoreline (Rio's umbrellas).
	for landmark in Landmark.all_on(track):
		if not landmark.keep_on_land:
			continue
		var wet := 0
		for f in landmark.footprints:
			if Countryside.in_sea(track, Vector2(f.x, f.y), 0.0):
				wet += 1
		_expect(wet == 0, "%s keeps every footprint out of the sea (%d of %d wet)" % [landmark.kind, wet, landmark.footprints.size()])

	# Every prop of every set, then every landmark.
	var total := 0
	var placed := {}
	for set in track.scenery.props:
		var transforms := scatter.positions_for(set)
		placed[set.id] = transforms
		total += transforms.size()
		_expect(transforms.size() >= 10, "%s: %d placed" % [set.id, transforms.size()])
		var bad := 0
		var first_bad := ""
		for at in transforms:
			var radius := set.footprint * at.basis.get_scale().x
			var why := _problem(track, lobes, start, at.origin, radius)
			if why != "":
				bad += 1
				if first_bad == "":
					first_bad = "%s at (%.1f, %.1f)" % [why, at.origin.x, at.origin.z]
		_expect(bad == 0, "%s: all clear of road, verge, wall, shortcut, lobes, bridge, start%s" % [
			set.id, "" if bad == 0 else " - %d not, first %s" % [bad, first_bad]])
		# What is drawn is what was checked.
		var drawn := _drawn_transforms(scatter, set.id)
		if _has_instance_data(drawn):
			_expect(_same_transforms(drawn, transforms), "%s: the MultiMeshes draw exactly those %d" % [set.id, transforms.size()])
		else:
			# The headless (dummy) renderer keeps no per-instance data, so
			# only the counts can be compared there.
			_expect(drawn.size() == transforms.size(), "%s: the MultiMeshes hold %d instances (headless: counts only)" % [set.id, drawn.size()])
	_expect(country.landmarks.size() == track.scenery.landmarks.size(),
		"landmarks placed: %s" % ", ".join(PackedStringArray(country.landmarks.map(func(l: Dictionary) -> String: return l["name"]))))
	for landmark in country.landmarks:
		var why := _problem(track, lobes, start, landmark["position"], landmark["radius"])
		_expect(why == "", "%s clear%s" % [landmark["name"], "" if why == "" else " - " + why])
	print("    %d props in all" % total)
	_check_life_migration(track_id, track, scatter, country)
	if Game.is_arena(track_id):
		_check_arena(track)

	# No collision anywhere in the scenery.
	var scenery_root := track.get_node("Scenery")
	var bodies := scenery_root.find_children("*", "CollisionObject3D", true, false)
	var shapes := scenery_root.find_children("*", "CollisionShape3D", true, false)
	_expect(bodies.is_empty() and shapes.is_empty(), "no collision in the scenery (%d bodies, %d shapes)" % [bodies.size(), shapes.size()])

	# A second build of the same track places everything the same.
	var again := packed.instantiate() as Track
	add_child(again)
	await get_tree().process_frame
	var scatter2 := again.get_node("Scenery/Props") as PropScatter
	var same := true
	for set in track.scenery.props:
		if scatter2.positions_for(set) != placed[set.id]:
			same = false
	var country2 := again.get_node("Scenery/Countryside") as Countryside
	_expect(same and str(country2.landmarks) == str(country.landmarks), "a second build places everything the same")
	again.queue_free()
	track.queue_free()
	await get_tree().process_frame


## Ambient life plan L0: the life list builds the flocks, butterflies,
## balloon and boats exactly where the old Scenery fields did. The one
## planned change (L0b) is the second flock on themed worlds, which now has
## a centre of its own: there the flock's shape round its centre is compared.
## The flocks' look is free to change (gulls, pigeons, parrots from L1 on);
## their flight is not. Worlds that had none may gain them (Arctic's terns,
## Candy Land's and Dino Valley's butterflies). Butterflies over flower patches by the walls are nudged out up to 4 m so
## their loops keep 3 m past the wall line (A3).
## Arena plan, A3 and A9: the stands stand at least 6 m beyond the walls
## and no stand, crowd member or tower is inside the floor or the walls;
## nothing of the bowl has collision.
func _check_arena(track: Track) -> void:
	var kit := track.theme.arena_kit
	var arena := track.get_node_or_null("Arena") as Node3D
	_expect(arena != null, "arena: built the stadium kit")
	if arena == null:
		return
	_expect(kit.setback >= 6.0, "arena: stands %.1f m beyond the walls (at least 6)" % kit.setback)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for tops in track.wall_tops:
		for p in tops:
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var floor_rect := Rect2(lo, hi - lo)
	var inside := 0
	var meshes := 0
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		# The dome spans the bowl and the blimp flies over it, by design; the
		# four towers share one mesh whose box spans the floor.
		if m.name in ["Dome", "Towers", "Lamps"] or m.get_parent().name in ["Blimp", "Sails"]:
			continue
		meshes += 1
		var box := m.global_transform * m.get_aabb()
		if Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)).abs().intersects(floor_rect.grow(-0.01)):
			inside += 1
	var seats: PackedVector3Array = arena.get_meta("seats", PackedVector3Array())
	for p in seats:
		if floor_rect.grow(kit.setback - 0.5).has_point(Vector2(p.x, p.z)):
			inside += 1
	_expect(meshes > 0 and seats.size() > 0 and inside == 0,
		"arena: %d stand meshes and %d seats, none inside the floor or walls (%d)" % [meshes, seats.size(), inside])
	var bodies := arena.find_children("*", "CollisionObject3D", true, false)
	_expect(bodies.is_empty(), "arena: no collision in the stadium kit (%d bodies)" % bodies.size())
	var dome := arena.get_node_or_null("Dome") as MeshInstance3D
	if dome != null:
		# A dome is an open shell: no face lies flat at its base, where it would
		# cover the ground and fight it for depth (Frost Dome's infield).
		var arrays := dome.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var flat := 0
		for i in range(0, index.size(), 3):
			if absf(verts[index[i]].y) < 0.001 and absf(verts[index[i + 1]].y) < 0.001 and absf(verts[index[i + 2]].y) < 0.001:
				flat += 1
		_expect(flat == 0, "arena: the dome has no floor at its base (%d flat triangles)" % flat)


func _check_life_migration(track_id: String, track: Track, scatter: PropScatter, country: Countryside) -> void:
	var life := track.get_node_or_null("Scenery/Life") as Life
	_expect(life != null, "built Scenery/Life")
	# Arenas came after L0 and have no record; their life (crowd, roof flags,
	# blimp) is the stadium kit's, checked below and in life_smoke.
	if life != null and Game.is_arena(track_id):
		return
	if life == null or not _golden is Dictionary or not (_golden as Dictionary).has(track_id):
		_expect(false, "life record for %s" % track_id)
		return
	var old: Dictionary = str_to_var(_golden[track_id])
	var by_seed := {}
	for rec in life.records:
		by_seed[(rec["spec"] as LifeSpec).seed_offset] = rec
	var mismatches: Array[String] = []
	# Flocks.
	var birds: Array = old.get("birds", [])
	if not birds.is_empty():
		var rec: Dictionary = by_seed.get(77, {})
		if rec.is_empty() or rec["count"] != birds.size():
			mismatches.append("flock count %d, was %d" % [rec.get("count", 0), birds.size()])
		else:
			var flocks: Array = rec["flocks"]
			var h := (flocks[0] as Vector3).y
			var middle := scatter.ground_rect.get_center()
			var old_second := Vector3(middle.x, 0.0, middle.y) * 2.0 - (flocks[0] as Vector3 - Vector3.UP * h) + Vector3.UP * (h + 6.0)
			var shift := Vector3.ZERO if not country.landmarks.is_empty() else (flocks[1] as Vector3) - old_second
			for k in birds.size():
				var was: Vector3 = birds[k][0]
				var now: Vector3 = (rec["xforms"][k] as Transform3D).origin
				if k % 2 == 1:
					now -= shift
				if not now.is_equal_approx(was) or not (rec["customs"][k] as Color).is_equal_approx(birds[k][1]):
					mismatches.append("bird %d at %s, was %s" % [k, now, was])
					break
	# Butterflies.
	var flies: Array = old.get("butterflies", [])
	if not flies.is_empty():
		var rec: Dictionary = by_seed.get(55, {})
		if rec.is_empty() or rec["count"] != flies.size():
			mismatches.append("butterflies %d, were %d" % [rec.get("count", 0), flies.size()])
		else:
			# Butterflies by the walls are nudged out (A3: 3 m past the wall
			# line), never more than 4 m; the rest stay put.
			var nudged := 0
			for k in flies.size():
				# A nudged butterfly can land in the next chunk, so match each
				# old one by its colour and phase rather than by its place.
				var best := INF
				for j in rec["count"]:
					if (rec["customs"][j] as Color).is_equal_approx(flies[k][1]):
						best = minf(best, (rec["xforms"][j] as Transform3D).origin.distance_to(flies[k][0]))
				if best > 0.001:
					nudged += 1
				if best > 4.0:
					mismatches.append("butterfly %d moved %.1f m" % [k, best])
					break
			if nudged > 0:
				print("    (%d butterflies nudged out from the walls)" % nudged)
	# The balloon.
	var balloon: Array = old.get("balloon", [])
	if not balloon.is_empty() or by_seed.has(13):
		var rec: Dictionary = by_seed.get(13, {})
		if rec.is_empty() or balloon.is_empty():
			mismatches.append("balloon %s, was %s" % [not rec.is_empty(), not balloon.is_empty()])
		else:
			var p: Array = (rec["mover"] as LifeMover).params[0]
			for j in 4:
				if not is_equal_approx(float(p[j]) if j > 0 else 0.0, float(balloon[j]) if j > 0 else 0.0) or (j == 0 and not (p[0] as Vector3).is_equal_approx(balloon[0])):
					mismatches.append("balloon %s, was %s" % [p, balloon])
					break
	# Boats.
	var boats: Array = old.get("boats", [])
	if not boats.is_empty() or by_seed.has(31):
		var rec: Dictionary = by_seed.get(31, {})
		if rec.is_empty() or rec["count"] != boats.size():
			mismatches.append("boats %d, were %d" % [rec.get("count", 0), boats.size()])
		else:
			var mover: LifeMover = rec["mover"]
			for k in boats.size():
				var p: Array = mover.params[k]
				var b: Array = boats[k]
				var same: bool = (p[0] as Vector3).is_equal_approx(b[0]) and is_equal_approx(p[1], b[1]) and is_equal_approx(p[2], b[2]) \
					and is_equal_approx(p[3], b[3]) and is_equal_approx(p[4], b[4]) and is_equal_approx(mover.scales[k], b[5])
				if not same:
					mismatches.append("boat %d %s, was %s" % [k, p, b])
					break
	_expect(mismatches.is_empty(), "life built where the old fields put it (%d flock, %d butterflies, %s balloon, %d boats)%s" % [
		birds.size(), flies.size(), "a" if not balloon.is_empty() else "no", boats.size(),
		"" if mismatches.is_empty() else ": " + "; ".join(mismatches)])


## Why `pos` (radius `radius`) breaks a scenery rule, or "" if it does not.
## Brute force over every stretch of the centre line and every path.
func _problem(track: Track, lobes: Array[PackedVector2Array], start: StartArea, pos: Vector3, radius: float) -> String:
	var p := Vector2(pos.x, pos.z)
	var n := track.sample_count()
	var outer := track.road_width / 2.0 + track.verge_width
	var elevated := TrackBarriers.elevated_samples(track)
	for i in n:
		var j := (i + 1) % n
		var a := Vector2(track.samples[i].x, track.samples[i].z)
		var b := Vector2(track.samples[j].x, track.samples[j].z)
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
		if d < outer + WALL_THICKNESS + radius:
			return "inside road/verge/wall near sample %d (%.1f m from the centre line)" % [i, d]
		# Under a bridge or raised road: its deck and pillars reach past the walls.
		if (elevated[i] or elevated[j]) and d < outer + WALL_THICKNESS + 3.0 + radius:
			return "under the bridge near sample %d" % i
	for path in track.paths:
		var points: PackedVector3Array = path["points"]
		for k in points.size() - 1:
			var a := Vector2(points[k].x, points[k].z)
			var b := Vector2(points[k + 1].x, points[k + 1].z)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < path["width"] / 2.0 + 1.0 + radius:
				return "on a shortcut"
	for lobe in lobes:
		if Geometry2D.is_point_in_polygon(p, lobe):
			return "inside a lobe the shortcut crosses"
	if start.covers(pos, radius):
		return "on the start area"
	return ""


## Loops of the centre line (split where it crosses itself, seen from above)
## that contain part of a shortcut. Brute force, independent of PropScatter.
func _shortcut_lobes(track: Track) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if track.paths.is_empty():
		return out
	var n := track.sample_count()
	var flat := PackedVector2Array()
	for p in track.samples:
		flat.append(Vector2(p.x, p.z))
	var loops: Array[PackedVector2Array] = []
	for i in n:
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			if Geometry2D.segment_intersects_segment(flat[i], flat[(i + 1) % n], flat[j], flat[(j + 1) % n]) != null:
				loops.append(flat.slice(i + 1, j + 1))
				var rest := flat.slice(j + 1)
				rest.append_array(flat.slice(0, i + 1))
				loops.append(rest)
	if loops.is_empty():
		loops.append(flat)
	for loop in loops:
		for path in track.paths:
			var points: PackedVector3Array = path["points"]
			var mid := points[points.size() / 2]
			if Geometry2D.is_point_in_polygon(Vector2(mid.x, mid.z), loop):
				out.append(loop)
				break
	return out


## Track-space transforms of every instance in the MultiMeshes of set `id`.
func _drawn_transforms(scatter: PropScatter, id: String) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for child in scatter.get_children():
		if child is MultiMeshInstance3D and child.name.begins_with(id + "_"):
			var mmi := child as MultiMeshInstance3D
			for k in mmi.multimesh.instance_count:
				out.append(mmi.transform * mmi.multimesh.get_instance_transform(k))
	return out


func _has_instance_data(drawn: Array[Transform3D]) -> bool:
	for t in drawn:
		if t.basis != Basis():
			return true
	return false


func _same_transforms(a: Array[Transform3D], b: Array[Transform3D]) -> bool:
	if a.size() != b.size():
		return false
	var key := func(t: Transform3D) -> String: return "%.2f,%.2f" % [t.origin.x, t.origin.z]
	var left := a.map(key)
	var right := b.map(key)
	left.sort()
	right.sort()
	return left == right


func _expect(ok: bool, label: String) -> void:
	_checks += 1
	print("    %s %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		_failures += 1
