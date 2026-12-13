class_name TrackMap
extends Control
## A track's shape seen from above, drawn from its control points, for the
## track picture tiles: grey road with a white edge, a dirt line for each
## shortcut, the chequered start line and, where one part of the road passes
## over another, the bridge drawn on top. Read from the .tscn without
## instancing it, so tiles cost nothing to build.

const ROAD := Color("6d6a66")
const EDGE := Color.WHITE
const DIRT := Color("b5835a")

var track_id := "":
	set(value):
		track_id = value
		_load()
		queue_redraw()

var _points := PackedVector2Array()
var _heights := PackedFloat32Array()
var _shortcuts: Array[PackedVector2Array] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	if _points.size() < 4:
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in _points:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var span := hi - lo
	var pad := minf(size.x, size.y) * 0.12
	var fit := minf((size.x - pad * 2.0) / maxf(span.x, 1.0), (size.y - pad * 2.0) / maxf(span.y, 1.0))
	var offset := (size - span * fit) / 2.0
	var map := func(p: Vector2) -> Vector2: return offset + (p - lo) * fit
	var width := clampf(fit * 12.0, 6.0, 22.0)

	var low := PackedVector2Array()
	var high: Array[PackedVector2Array] = []
	var run := PackedVector2Array()
	for i in _points.size():
		var q: Vector2 = map.call(_points[i])
		low.append(q)
		if _heights[i] > 2.0:
			run.append(q)
		elif run.size() > 0:
			run.append(q)
			high.append(run)
			run = PackedVector2Array()
	if run.size() > 0:
		high.append(run)
	low.append(low[0])

	for cut in _shortcuts:
		var mapped := PackedVector2Array()
		for p in cut:
			mapped.append(map.call(p))
		draw_polyline(mapped, DIRT, width * 0.8, true)
	draw_polyline(low, EDGE, width + 6.0, true)
	draw_polyline(low, ROAD, width, true)
	for bridge in high:
		draw_polyline(bridge, UiTheme.INK, width + 10.0, true)
		draw_polyline(bridge, EDGE, width + 6.0, true)
		draw_polyline(bridge, ROAD, width, true)
	# Chequered start line across the road at the first point.
	var a := low[0]
	var dir := (low[1] - low[0]).normalized()
	var across := Vector2(-dir.y, dir.x)
	var cells := 4
	var cell := (width + 6.0) / cells
	for row in 2:
		for c in cells:
			var corner := a + across * (c * cell - (width + 6.0) / 2.0) + dir * (row * cell - cell)
			var square := PackedVector2Array([corner, corner + across * cell, corner + across * cell + dir * cell, corner + dir * cell])
			draw_colored_polygon(square, Color.BLACK if (row + c) % 2 else Color.WHITE)


## Reads control points, heights and shortcuts from the track scene's root
## node without instancing it.
func _load() -> void:
	_points.clear()
	_heights.clear()
	_shortcuts.clear()
	var packed := load("res://game/tracks/%s.tscn" % track_id) as PackedScene
	if packed == null:
		return
	var state := packed.get_state()
	var control := PackedVector2Array()
	var heights := PackedFloat32Array()
	var features: Array = []
	for i in state.get_node_property_count(0):
		match state.get_node_property_name(0, i):
			&"control_points":
				control = state.get_node_property_value(0, i)
			&"heights":
				heights = state.get_node_property_value(0, i)
			&"features":
				features = state.get_node_property_value(0, i)
	if control.size() < 4:
		return
	# Same smooth curve as Track: centripetal Catmull-Rom, 12 steps per span.
	var n := control.size()
	for i in n:
		var p0 := control[posmod(i - 1, n)]
		var p1 := control[i]
		var p2 := control[(i + 1) % n]
		var p3 := control[(i + 2) % n]
		for s in 12:
			_points.append(Track._catmull_rom(p0, p1, p2, p3, s / 12.0))
			var h := 0.0
			if heights.size() == n:
				h = lerpf(heights[i], heights[(i + 1) % n], smoothstep(0.0, 1.0, s / 12.0))
			_heights.append(h)
	# Shortcuts: a straight dirt line between where they leave and rejoin.
	var length := 0.0
	var cumulative := PackedFloat32Array([0.0])
	for i in _points.size():
		length += _points[i].distance_to(_points[(i + 1) % _points.size()])
		cumulative.append(length)
	for feature in features:
		if feature is TrackShortcut:
			var cut := feature as TrackShortcut
			_shortcuts.append(PackedVector2Array([_point_at(cut.distance, cumulative), _point_at(cut.end_distance, cumulative)]))


func _point_at(at: float, cumulative: PackedFloat32Array) -> Vector2:
	var length := cumulative[cumulative.size() - 1]
	var d := fposmod(at, length)
	for i in _points.size():
		if cumulative[i + 1] >= d:
			return _points[i]
	return _points[0]
