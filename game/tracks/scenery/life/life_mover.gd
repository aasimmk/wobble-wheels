class_name LifeMover
extends MultiMeshInstance3D
## The node motions of ambient life (ambient life plan, A2): drift, sail and
## flypast. However many instances a LifeSpec asks for, they are one
## MultiMesh (one draw call), and _process sets each instance's transform
## from the shared life clock, so a still taken with the clock pinned is the
## same every run. position_at() and is_shown() give the same answers for
## any time, for life_smoke.
##
##   drift    a slow lap round a wide circle far overhead, bobbing gently
##            (balloons, blimps, satellites); one lap in about five minutes.
##   sail     to and fro on an arc out at sea, or along a line on a river,
##            bobbing (boats, ferries).
##   flypast  a straight line across the whole sky, then out of sight until
##            the next pass, which comes back the other way or along the
##            other line (planes, jets, a toy rocket, shooting stars). It
##            starts and ends hundreds of metres past the ground's edge and
##            grows in and out over the first and last tenth of the line, so
##            it never pops into view.

enum Mode { DRIFT, SAIL_ARC, SAIL_LINE, FLYPAST }

var mode := Mode.DRIFT
## Per instance, by mode:
##   DRIFT     [centre: Vector3, radius, height, angle0, speed (rad/s)]
##   SAIL_ARC  [centre: Vector3, heading, radius, swing, phase]
##   SAIL_LINE [middle: Vector3, along: Vector3 (half the line), phase, heading]
##   FLYPAST   [phase (s)]
var params: Array[Array] = []
var scales := PackedFloat32Array()
## Flypast lines, [from, to] pairs of points (track space), and timing.
var lines: Array[PackedVector3Array] = []
var pass_time := 11.0
var interval := 50.0
var climb := 0.0
## A contrail behind each flypast instance (null for none), and how far
## behind the origin the tail is.
var trail: MeshInstance3D
var tail := 0.0
const TRAIL_LENGTH := 160.0


func _ready() -> void:
	# The life clock already moves each instance smoothly every frame, so
	# physics interpolation has nothing to add, and with it on, setting
	# MultiMesh transforms from _process warns on every call.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_update(Life.clock)


func _process(_delta: float) -> void:
	_update(Life.clock)


func _update(t: float) -> void:
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, transform_at(i, t))
	if trail:
		var x := transform_at(0, t)
		var travelled := _travelled(0, t)
		var length := minf(travelled, TRAIL_LENGTH)
		trail.visible = length > 1.0 and is_shown(0, t)
		if trail.visible:
			var back := x.basis.z.normalized()
			var basis := Basis(x.basis.x.normalized(), x.basis.y.normalized(), back)
			trail.transform = Transform3D(basis * Basis.from_scale(Vector3(2.0 * x.basis.get_scale().x, 1.0, length)), x.origin + back * tail * x.basis.get_scale().x)


func position_at(i: int, t: float) -> Vector3:
	return transform_at(i, t).origin


func is_shown(i: int, t: float) -> bool:
	return transform_at(i, t).basis.get_scale().x > 0.0001


func transform_at(i: int, t: float) -> Transform3D:
	var p: Array = params[i]
	var s: float = scales[i]
	match mode:
		Mode.DRIFT:
			var angle := fmod(float(p[3]) + float(p[4]) * t, TAU)
			var pos: Vector3 = p[0] + Vector3(cos(angle) * float(p[1]), float(p[2]) + sin(t * 0.4) * 1.5, sin(angle) * float(p[1]))
			return Transform3D(Basis(Vector3.UP, -angle * 0.5).scaled(Vector3.ONE * s), pos)
		Mode.SAIL_ARC:
			var phase: float = p[4]
			var u := t * 0.05 + phase
			var a := float(p[1]) + sin(u) * float(p[3])
			var pos: Vector3 = p[0] + Vector3(cos(a), 0.0, sin(a)) * float(p[2]) + Vector3.UP * sin(t * 0.9 + phase) * 0.15
			var rot := Vector3(0.0, -a + (PI if cos(u) < 0.0 else 0.0), sin(t * 0.7 + phase) * 0.04)
			return Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3.ONE * s), pos)
		Mode.SAIL_LINE:
			var phase: float = p[2]
			var u := t * 0.04 + phase
			var along: Vector3 = p[1]
			var pos: Vector3 = p[0] + along * sin(u) + Vector3.UP * sin(t * 0.9 + phase) * 0.1
			# Bow along the way it is going, turning round smoothly at each end.
			var turn := PI * (1.0 - smoothstep(-0.25, 0.25, cos(u)))
			var heading: Vector3 = p[3] if p.size() > 3 else along.normalized()
			var basis := Basis(Vector3.UP, turn) * Basis.looking_at(heading, Vector3.UP)
			return Transform3D(basis * Basis.from_scale(Vector3.ONE * s), pos)
		Mode.FLYPAST:
			var cycle := interval + pass_time
			var local := fposmod(t + float(p[0]), cycle)
			if local >= pass_time or lines.is_empty():
				return Transform3D(Basis.from_scale(Vector3.ZERO), _line_point(i, t, 0.0))
			var f := local / pass_time
			var line := _line(i, t)
			var from := line[0]
			var to := line[1]
			var pos := from.lerp(to, f) + Vector3.UP * climb * f
			var dir := (to - from + Vector3.UP * climb).normalized()
			var grow := smoothstep(0.0, 0.1, f) * smoothstep(1.0, 0.9, f)
			return Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3.ONE * s * maxf(grow, 0.0002)), pos)
	return Transform3D()


## The line pass `t` of flypast instance `i` follows, from and to.
func _line(i: int, t: float) -> PackedVector3Array:
	var cycle := interval + pass_time
	var n := floori((t + float(params[i][0])) / cycle)
	var line := lines[posmod(n, lines.size())]
	if posmod(n, 2) == 1:
		return PackedVector3Array([line[1], line[0]])
	return line


func _line_point(i: int, t: float, f: float) -> Vector3:
	if lines.is_empty():
		return Vector3.ZERO
	var line := _line(i, t)
	return line[0].lerp(line[1], f)


## Metres flown since this pass began (0 between passes).
func _travelled(i: int, t: float) -> float:
	if mode != Mode.FLYPAST or lines.is_empty():
		return 0.0
	var cycle := interval + pass_time
	var local := fposmod(t + float(params[i][0]), cycle)
	if local >= pass_time:
		return 0.0
	var line := _line(i, t)
	return line[0].distance_to(line[1]) * local / pass_time
