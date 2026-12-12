class_name CityMapScreen
extends MenuScreen
## City Tour (content plan A7): a flat cartoon world map with a pin per city,
## a light geography moment. Each pin is a big tile showing the city's
## picture (WorldTheme.tile_icon) on a stem over a dot on the map
## (WorldTheme.map_position); pressing it starts the car pick. The 3D view
## behind the menu shows the city in focus. A trophy badge in a pin's corner
## shows the best finish kept for that city (Trophies), and a raindrop in
## the opposite corner a city where it rains (WeatherSign).

const PIN := 104.0
## Space kept between two pin tiles, in pixels.
const GAP := 8.0

var _map: WorldMap
var _pins: Array[BigButton] = []
var _tracks: Array[String] = []


func _ready() -> void:
	add_child(make_back_button())
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_map = WorldMap.new()
	_map.custom_minimum_size = Vector2(940, 500)
	centre.add_child(_map)
	for world in TrackPick.worlds(WorldTheme.Group.CITY):
		var theme: WorldTheme = world["theme"]
		for id: String in world["tracks"]:
			var pin := BigButton.new()
			pin.icon_kind = theme.tile_icon
			pin.tile_color = theme.world_color
			pin.custom_minimum_size = Vector2(PIN, PIN)
			TrophyBadge.attach(pin, Trophies.place(id))
			WeatherSign.attach(pin, theme)
			pin.pressed.connect(_on_pick.bind(id))
			pin.focus_entered.connect(_on_focus.bind(id))
			pin.mouse_entered.connect(_on_focus.bind(id))
			_map.add_child(pin)
			_pins.append(pin)
			_tracks.append(id)
	_map.resized.connect(_place_pins)
	_place_pins()


func default_focus() -> Control:
	var index := _tracks.find(Game.track_id)
	return _pins[maxi(index, 0)] if not _pins.is_empty() else null


## Each pin's tile stands over its city on a stem. Cities close together
## (London and Paris) would stack their tiles, so overlapping tiles are
## pushed apart and the stem bends from the city dot to its moved tile.
func _place_pins() -> void:
	var spots := PackedVector2Array()
	var rects: Array[Rect2] = []
	for i in _pins.size():
		spots.append(TrackPick.theme_of(_tracks[i]).map_position)
		var spot := spots[i] * _map.size
		rects.append(Rect2(spot - Vector2(PIN / 2.0, PIN + _map.stem), Vector2(PIN, PIN)))
	rects = spread(rects, Rect2(Vector2.ZERO, _map.size), GAP)
	var anchors := PackedVector2Array()
	for i in _pins.size():
		_pins[i].position = rects[i].position
		_pins[i].size = rects[i].size
		anchors.append(rects[i].position + Vector2(PIN / 2.0, PIN))
	_map.anchors = anchors
	_map.spots = spots


## Pushes overlapping rectangles apart sideways (half each way, so tiles stay
## above their cities) until none overlap or the passes run out, keeping all
## inside `bounds`. A pair already pushed against the edge of `bounds` moves
## up and down instead. Kept apart by `gap` pixels.
static func spread(rects: Array[Rect2], bounds: Rect2, gap: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r in rects:
		out.append(_clamped(r, bounds))
	for pass_ in 40:
		var moved := false
		for i in out.size():
			for j in range(i + 1, out.size()):
				var a := out[i].grow(gap / 2.0)
				var b := out[j].grow(gap / 2.0)
				if not a.intersects(b):
					continue
				moved = true
				var dx := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
				var dy := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
				var push := Vector2((dx / 2.0 + 0.5) * (-1.0 if a.get_center().x <= b.get_center().x else 1.0), 0.0)
				if pass_ >= 20:
					push = Vector2(0.0, (dy / 2.0 + 0.5) * (-1.0 if a.get_center().y <= b.get_center().y else 1.0))
				out[i] = _clamped(Rect2(out[i].position + push, out[i].size), bounds)
				out[j] = _clamped(Rect2(out[j].position - push, out[j].size), bounds)
		if not moved:
			break
	return out


static func _clamped(r: Rect2, bounds: Rect2) -> Rect2:
	return Rect2(r.position.clamp(bounds.position, bounds.end - r.size), r.size)


func _on_focus(id: String) -> void:
	Sfx.play_ui(&"ui_move")
	if menu:
		menu.preview(id)


func _on_pick(id: String) -> void:
	Sfx.play_ui(&"ui_select")
	menu.pick_track(id)
