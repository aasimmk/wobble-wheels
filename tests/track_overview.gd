extends Node3D
## Checks a track layout and optionally saves a top-down picture of it.
##   godot --path . res://tests/track_overview.tscn -- --track=greybox_01 [--out=/abs/path.png] [--table=1]
## --table prints the centre line every 10 m with the corner radius there, for
## placing features by distance.
## Headless runs print the checks only. Exits 1 if a check fails:
##   - tightest corner must leave room for the inner wall (radius > road/2 + verge + 4 m)
##   - separate parts of the loop must not overlap (walls at least 6 m apart),
##     unless one passes over the other as a bridge (Track.BRIDGE_CLEARANCE)
##   - no hill steeper than 22%


func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			var parts := arg.trim_prefix("--").split("=", true, 1)
			args[parts[0]] = parts[1]
	var track: Track = load("res://game/tracks/%s.tscn" % args.get("track", "greybox_01")).instantiate()
	add_child(track)

	var n := track.sample_count()
	var half := track.road_width / 2.0 + track.verge_width
	var min_radius := INF
	var min_radius_at := Vector3.ZERO
	var step := 3
	for i in n:
		var a := track.samples[posmod(i - step, n)]
		var b := track.samples[i]
		var c := track.samples[(i + step) % n]
		var area := absf((b - a).cross(c - a).y) / 2.0
		if area < 0.001:
			continue
		var r := a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (4.0 * area)
		if r < min_radius:
			min_radius = r
			min_radius_at = b

	# Closest approach between parts of the loop that are far apart along it.
	var min_gap := INF
	var min_gap_at := Vector3.ZERO
	var skip := roundi((half * 4.0) / track.sample_spacing)
	for i in n:
		for j in range(i + skip, n):
			if n - (j - i) < skip:
				continue
			if absf(track.samples[i].y - track.samples[j].y) >= Track.BRIDGE_CLEARANCE:
				continue
			var d := Vector2(track.samples[i].x - track.samples[j].x, track.samples[i].z - track.samples[j].z).length()
			if d < min_gap:
				min_gap = d
				min_gap_at = track.samples[i]

	var steepest := 0.0
	var steepest_at := Vector3.ZERO
	for i in n:
		var a := track.samples[i]
		var b := track.samples[(i + 1) % n]
		var slope := absf(b.y - a.y) / Vector2(b.x - a.x, b.z - a.z).length()
		if slope > steepest:
			steepest = slope
			steepest_at = a
	var slope_ok := steepest <= 0.22

	var radius_ok := min_radius > half + 4.0
	var gap_ok := min_gap > half * 2.0 + 6.0
	print("track: %s" % track.name)
	print("  length          %.0f m (%d samples)" % [track.length, n])
	print("  tightest corner %.1f m radius at (%.0f, %.0f)  need > %.1f  %s" % [
		min_radius, min_radius_at.x, min_radius_at.z, half + 4.0, "ok" if radius_ok else "FAIL"])
	print("  closest parts   %.1f m apart at (%.0f, %.0f)  need > %.1f  %s" % [
		min_gap, min_gap_at.x, min_gap_at.z, half * 2.0 + 6.0, "ok" if gap_ok else "FAIL"])
	print("  steepest hill   %.0f%% at (%.0f, %.0f)  need <= 22%%  %s" % [
		steepest * 100.0, steepest_at.x, steepest_at.z, "ok" if slope_ok else "FAIL"])

	if args.has("table"):
		# Every 10 m: where it is and how much it turns (radius; "-" is straight).
		print("  dist     x      z      y   radius")
		var every := roundi(10.0 / track.sample_spacing)
		for i in range(0, n, every):
			var a := track.samples[posmod(i - step, n)]
			var b := track.samples[i]
			var c := track.samples[(i + step) % n]
			var turn := (b - a).cross(c - b).y
			var area := absf((b - a).cross(c - a).y) / 2.0
			var r := a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (4.0 * area) if area > 0.001 else INF
			var label := "-" if r > 150.0 else "%.0f %s" % [r, "right" if turn < 0.0 else "left"]
			print("  %4.0f %6.0f %6.0f %6.1f   %s" % [track.distances[i], b.x, b.z, b.y, label])

	if args.has("out") and DisplayServer.get_name() != "headless":
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in track.samples:
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(hi.y - lo.y, (hi.x - lo.x) * 9.0 / 16.0) + half * 2.0 + 10.0
		cam.position = Vector3((lo.x + hi.x) / 2.0, 200.0, (lo.y + hi.y) / 2.0)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		cam.far = 500.0
		add_child(cam)
		cam.make_current()
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args["out"])
		print("  picture         %s" % args["out"])
	get_tree().quit(0 if radius_ok and gap_ok and slope_ok else 1)
