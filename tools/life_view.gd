extends Node3D
## A still of one kind of ambient life where it lives (ambient life plan,
## L1 and L2 reviews), seen from the road like a racer would:
##   godot --path . res://tools/life_view.tscn -- --track=beach --kind=dolphin \
##       --screenshot=/abs/path.png [--time=12] [--wait=1] [--quality=low]
## Builds the track alone, pins the life clock at a moment the first
## instance of `kind` is in view (or --time), and puts a camera 3 m over the
## nearest road point (--from=far: 40 m further back; --from=near: 15 m from
## it and 6 m up) looking at it.

func _ready() -> void:
	var track_id: String = DevTools.args.get("track", "beach")
	var kind: String = DevTools.args.get("kind", "")
	var track := (load("res://game/tracks/%s.tscn" % track_id) as PackedScene).instantiate() as Track
	add_child(track)
	await get_tree().process_frame
	var life := track.get_node("Scenery/Life") as Life
	var rec: Dictionary = {}
	for r in life.records:
		if r["kind"] == kind or kind == "":
			rec = r
			break
	if rec.is_empty():
		print("[life_view] no %s on %s; kinds: %s" % [kind, track_id, ", ".join(PackedStringArray(life.records.map(func(r: Dictionary) -> String: return r["kind"])))])
		get_tree().quit(1)
		return
	var t := float(DevTools.args.get("time", "-1"))
	if t < 0.0:
		t = 0.0
		var best := -INF
		for s in 240:
			var at := s * 0.5
			if not LifeMotion.is_shown(rec, 0, at):
				continue
			var p := LifeMotion.position(rec, 0, at)
			# Prefer moments high in a leap or in the middle of a pass.
			var score := p.y if rec["motion"] == "leap" else -absf(at - 60.0)
			if rec["motion"] == "flypast":
				var mover: LifeMover = rec["mover"]
				score = -absf(fposmod(at + float(mover.params[0][0]), mover.interval + mover.pass_time) - mover.pass_time * 0.45)
			if score > best:
				best = score
				t = at
	Life.pin_clock(t)
	var target := LifeMotion.position(rec, 0, t)
	var nearest := track.nearest_index(Vector3(target.x, 0.0, target.z))
	var eye := track.samples[nearest] + Vector3.UP * 3.0
	if DevTools.args.get("from", "") == "near":
		# 15 m from it toward the road and 6 m up: to judge the thing itself.
		var flat := Vector3(eye.x - target.x, 0.0, eye.z - target.z).normalized()
		eye = target + flat * 15.0 + Vector3.UP * 6.0
	elif DevTools.args.get("from", "") == "far":
		eye += (eye - Vector3(target.x, eye.y, target.z)).normalized() * 40.0 + Vector3.UP * 4.0
	var camera := Camera3D.new()
	camera.fov = float(DevTools.args.get("fov", "60"))
	camera.far = 3000.0
	add_child(camera)
	camera.look_at_from_position(eye, target)
	camera.current = true
	print("[life_view] %s on %s at %.1f s: %s, %.0f m from the camera" % [kind, track_id, t, target.snapped(Vector3.ONE * 0.1), eye.distance_to(target)])
