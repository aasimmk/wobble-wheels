class_name ArenaScreen
extends MenuScreen
## Monster truck arenas (arena plan, A2): one big poster tile per arena, in
## its show's two colours, with the stadium picture and a weather sign (sun,
## moon, rain, snow) so no reading is needed. A focused tile loads the arena
## behind the menu and plays its crowd quietly, so a child hears the
## difference too. The racer pick opens this page for a monster truck race
## (Menu.open_track_pick); picking a tile starts the race.

const TILE := 236.0
const SEPARATION := 28
## Level of the focused arena's crowd under the menu music, in dB.
const CROWD_DB := -20.0

var _tiles: Array[BigButton] = []
var _ids: Array[String] = []
var _crowd: AudioStreamPlayer


func _ready() -> void:
	add_child(make_back_button())
	_crowd = AudioStreamPlayer.new()
	_crowd.name = "Crowd"
	_crowd.bus = &"UI"
	_crowd.volume_db = CROWD_DB
	add_child(_crowd)
	var centre := make_content_centre()
	add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SEPARATION)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(row)
	for world in TrackPick.worlds(WorldTheme.Group.ARENA):
		var theme: WorldTheme = world["theme"]
		var tracks: Array[String] = world["tracks"]
		var tile := poster(theme, Vector2(TILE, TILE))
		TrophyBadge.attach(tile, Trophies.best_of(tracks))
		tile.pressed.connect(_on_pick.bind(tracks[0]))
		tile.focus_entered.connect(_on_focus.bind(tracks[0], theme))
		tile.mouse_entered.connect(_on_focus.bind(tracks[0], theme))
		row.add_child(tile)
		_tiles.append(tile)
		_ids.append(tracks[0])


func default_focus() -> Control:
	var i := _ids.find(Game.track_id)
	if i >= 0:
		return _tiles[i]
	return _tiles[0] if not _tiles.is_empty() else null


func _exit_tree() -> void:
	if _crowd:
		_crowd.stop()


## Every arena tile, in Game.TRACKS order.
func tiles() -> Array[BigButton]:
	return _tiles


## The track id of each tile, in the same order.
func track_ids() -> Array[String]:
	return _ids


## A poster tile for an arena: its show colour, a band of its second colour
## low down, the stadium picture and the arena's weather sign in the corner.
static func poster(theme: WorldTheme, tile_size: Vector2) -> BigButton:
	var tile := BigButton.new()
	tile.icon_kind = &""
	tile.tile_color = theme.world_color
	tile.custom_minimum_size = tile_size
	var band := ColorRect.new()
	band.name = "Band"
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.color = theme.poster_color if theme.poster_color.a > 0.0 else theme.world_color.darkened(0.25)
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 0.62
	band.anchor_bottom = 0.78
	band.offset_left = 10
	band.offset_right = -10
	tile.add_child(band)
	var picture := Icon.make(&"stadium", tile_size.x * 0.62)
	picture.name = "Stadium"
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	picture.offset_left = -tile_size.x * 0.31
	picture.offset_right = tile_size.x * 0.31
	picture.offset_top = -tile_size.y * 0.36
	picture.offset_bottom = tile_size.y * 0.26
	picture.color = band.color
	tile.add_child(picture)
	var sign_icon := Icon.make(sign_kind(theme), tile_size.x * 0.28)
	sign_icon.name = "Weather"
	sign_icon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	sign_icon.offset_left = -tile_size.x * 0.33
	sign_icon.offset_top = -tile_size.y * 0.33
	sign_icon.offset_right = -tile_size.x * 0.05
	sign_icon.offset_bottom = -tile_size.y * 0.05
	tile.add_child(sign_icon)
	return tile


## The poster's weather sign: rain or snow when the arena has it this time
## (WeatherSign.kind_for()), else its own picture (sun, moon). Where that
## picture is itself rain or snow and the Surprise roll came up clear, the sun.
static func sign_kind(theme: WorldTheme) -> StringName:
	var weather := WeatherSign.kind_for(theme)
	if weather != &"":
		return weather
	if theme.tile_icon == &"raindrop" or theme.tile_icon == &"snowflake":
		return &"sun"
	return theme.tile_icon


func _on_focus(id: String, theme: WorldTheme) -> void:
	Sfx.play_ui(&"ui_move")
	if menu:
		menu.preview(id)
	if theme.ambient_loop != "" and ResourceLoader.exists(theme.ambient_loop):
		var stream := load(theme.ambient_loop) as AudioStream
		if _crowd.stream != stream or not _crowd.playing:
			_crowd.stream = stream
			_crowd.play()


func _on_pick(id: String) -> void:
	Sfx.play_ui(&"ui_select")
	_crowd.stop()
	menu.pick_track(id)
