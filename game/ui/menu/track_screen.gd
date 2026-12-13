class_name TrackScreen
extends MenuScreen
## Track pick inside one world: one big tile per track showing its shape from
## above. The 3D view behind the menu swaps to the track in focus (after a
## short pause, so sweeping across the row doesn't load every track).
## Pressing a tile goes on to the car pick. Opened by WorldScreen for a world
## with several tracks (or with --page=track, every track). A trophy badge in
## a tile's corner shows the best finish kept for that track (Trophies), and
## a weather sign in the opposite corner rain or snow there (WeatherSign).

const COLUMNS := 4

## Tracks to offer, in order. Default: every track.
var track_ids: Array[String] = Game.TRACKS.duplicate()

var _tiles: Array[BigButton] = []


func _ready() -> void:
	add_child(make_back_button())
	var centre := make_content_centre()
	add_child(centre)
	# One row for a world's few tracks; for more (the every-track page), the
	# grid whose tiles come out biggest inside the smallest window.
	var row := GridContainer.new()
	row.columns = mini(track_ids.size(), COLUMNS)
	var side := 250.0
	var gap := 28
	if track_ids.size() > COLUMNS:
		gap = 16
		side = 0.0
		for columns in range(COLUMNS, track_ids.size() + 1):
			var rows := ceili(float(track_ids.size()) / columns)
			var fit := minf((CONTENT_AREA.x - gap * (columns - 1)) / columns, (CONTENT_AREA.y - gap * (rows - 1)) / rows)
			if fit > side:
				side = minf(fit, 220.0)
				row.columns = columns
	row.add_theme_constant_override("h_separation", gap)
	row.add_theme_constant_override("v_separation", gap)
	centre.add_child(row)
	for id in track_ids:
		var tile := BigButton.new()
		tile.icon_kind = &""
		tile.tile_color = UiTheme.PAPER
		tile.custom_minimum_size = Vector2(side, side)
		var map := TrackMap.new()
		map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
		map.track_id = id
		tile.add_child(map)
		TrophyBadge.attach(tile, Trophies.place(id))
		WeatherSign.attach(tile, TrackPick.theme_of(id))
		tile.pressed.connect(_on_pick.bind(id))
		tile.focus_entered.connect(_on_focus.bind(id))
		tile.mouse_entered.connect(_on_focus.bind(id))
		row.add_child(tile)
		_tiles.append(tile)


func default_focus() -> Control:
	var index := track_ids.find(Game.track_id)
	return _tiles[maxi(index, 0)]


func _on_focus(id: String) -> void:
	Sfx.play_ui(&"ui_move")
	if menu:
		menu.preview(id)


func _on_pick(id: String) -> void:
	Sfx.play_ui(&"ui_select")
	menu.pick_track(id)
