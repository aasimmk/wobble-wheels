class_name LifeMotion
## The shader motions of ambient life worked out on the CPU (ambient life
## plan, A6): the same paths as birds.gdshader (circle), butterflies.gdshader
## (hover), leap.gdshader and wander.gdshader, so life_smoke can check where
## life goes without reading MultiMesh data back (a headless run reads it as
## zeros). Node motions (drift, sail, flypast) answer for themselves through
## LifeMover.position_at().
##
## Every function takes the instance's transform and custom data as Life
## built them and the life clock in seconds, and returns the position of the
## instance's origin in the MultiMesh's space.


## Where `record` (one entry of Life.records) puts instance `i` at time `t`.
static func position(record: Dictionary, i: int, t: float) -> Vector3:
	var xform: Transform3D = record["xforms"][i] if i < record["xforms"].size() else Transform3D()
	var custom: Color = record["customs"][i] if i < record["customs"].size() else Color()
	var u: Dictionary = record.get("uniforms", {})
	match String(record["motion"]):
		"circle": return circle(xform, custom, t)
		"hover": return hover(xform, custom, t)
		"leap": return leap(xform, custom, t, u.get("leap_time", 1.2), u.get("period_scale", 1.0))
		"wander": return wander(xform, custom, t, u.get("step_rate", 6.0))
	var mover: LifeMover = record.get("mover")
	return mover.position_at(i, t) if mover else xform.origin


## Whether instance `i` of `record` shows at time `t` (a leaper waiting under
## the water or a plane between passes does not).
static func is_shown(record: Dictionary, i: int, t: float) -> bool:
	match String(record["motion"]):
		"leap":
			var u: Dictionary = record.get("uniforms", {})
			return leap_shown(record["customs"][i], t, u.get("leap_time", 1.2), u.get("period_scale", 1.0))
		"drift", "sail", "flypast":
			return (record["mover"] as LifeMover).is_shown(i, t)
	return true


static func circle(xform: Transform3D, custom: Color, t: float) -> Vector3:
	var a := t * custom.g + custom.b
	return xform * Vector3(cos(a) * custom.r, sin(t * 0.45 + custom.b) * custom.a, sin(a) * custom.r)


static func hover(xform: Transform3D, custom: Color, t: float) -> Vector3:
	var ph := custom.a * 6.2831
	var wander := Vector3(sin(t * 0.7 + ph) * 1.3 + sin(t * 1.9 + ph * 2.0) * 0.35,
		0.7 + 0.35 * sin(t * 1.3 + ph * 3.0),
		cos(t * 0.6 + ph * 1.7) * 1.3)
	return xform * wander


static func _leap_u(custom: Color, t: float, leap_time: float, period_scale: float) -> float:
	var period := custom.a * period_scale
	var c := fposmod(t / period + custom.b, 1.0) * period
	return c / leap_time - 0.25


static func leap(xform: Transform3D, custom: Color, t: float, leap_time := 1.2, period_scale := 1.0) -> Vector3:
	var u := _leap_u(custom, t, leap_time, period_scale)
	if u > 1.25:
		return xform * Vector3(0.0, -6.0, 0.0)
	var y := custom.g * 4.0 * u * (1.0 - u) - 0.3
	return xform * Vector3(0.0, y, -(u - 0.5) * custom.r)


static func leap_shown(custom: Color, t: float, leap_time := 1.2, period_scale := 1.0) -> bool:
	return _leap_u(custom, t, leap_time, period_scale) <= 1.25


static func wander(xform: Transform3D, custom: Color, t: float, step_rate := 6.0) -> Vector3:
	var s := t * custom.g + custom.b
	var hop := custom.a * absf(sin(s * step_rate))
	return xform * Vector3(0.0, hop, -sin(s) * custom.r)
