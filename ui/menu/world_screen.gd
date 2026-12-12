class_name WorldScreen
extends MenuScreen
## Nature worlds (content plan A7): a grid of world tiles, each showing its
## signature picture in its own colour. A world with one track starts the
## car pick; one with several opens their track tiles. The 3D view behind
## the menu shows the world in focus. A trophy badge shows the best trophy
## won on any of the world's tracks (Trophies), and a weather sign in the
## opposite corner shows a world where it rains or snows (WeatherSign).

## Five across: eleven worlds make three rows beside the Back button.
const COLUMNS := 5
## Largest tile side; tiles shrink when more worlds would not fit.
const TILE := 196.0
const SEPARATION := 24

var _tiles: Array[BigButton] = []
var _worlds: Array[Dictionary] = []


func _ready() -> void:
	add_child(make_back_button())
	var centre := make_content_centre()
	add_child(centre)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", SEPARATION)
	grid.add_theme_constant_override("v_separation", SEPARATION)
	centre.add_child(grid)
	_worlds = TrackPick.worlds(WorldTheme.Group.NATURE)
	var side := tile_side(_worlds.size())
	for world in _worlds:
		var theme: WorldTheme = world["theme"]
		var tile := BigButton.new()
		tile.icon_kind = theme.tile_icon
		tile.tile_color = theme.world_color
		tile.custom_minimum_size = Vector2(side, side)
		var tracks: Array[String] = world["tracks"]
		# The world's best trophy over all its tracks (review G5).
		TrophyBadge.attach(tile, Trophies.best_of(tracks))
		# Rain or snow there: a sign in the opposite corner (weather plan, W3).
		WeatherSign.attach(tile, theme)
		tile.pressed.connect(_on_pick.bind(tracks))
		tile.focus_entered.connect(_on_focus.bind(tracks[0]))
		tile.mouse_entered.connect(_on_focus.bind(tracks[0]))
		grid.add_child(tile)
		_tiles.append(tile)


## The tile side that fits `count` worlds in CONTENT_AREA, at most TILE.
static func tile_side(count: int) -> float:
	var rows := maxi(ceili(float(count) / COLUMNS), 1)
	var fit_x := (CONTENT_AREA.x - SEPARATION * (COLUMNS - 1)) / COLUMNS
	var fit_y := (CONTENT_AREA.y - SEPARATION * (rows - 1)) / rows
	return floorf(minf(TILE, minf(fit_x, fit_y)))


func default_focus() -> Control:
	for i in _worlds.size():
		if Game.track_id in _worlds[i]["tracks"]:
			return _tiles[i]
	return _tiles[0] if not _tiles.is_empty() else null


func _on_focus(id: String) -> void:
	Sfx.play_ui(&"ui_move")
	if menu:
		menu.preview(id)


func _on_pick(tracks: Array[String]) -> void:
	Sfx.play_ui(&"ui_select")
	if tracks.size() == 1:
		menu.pick_track(tracks[0])
	else:
		var screen := TrackScreen.new()
		screen.track_ids = tracks
		menu.push(screen)
