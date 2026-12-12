class_name GroupScreen
extends MenuScreen
## First step of the track pick (content plan A7), after the racer pick:
## two big tiles, Nature Worlds and City Tour. No reading needed: a hill with
## a tree, a row of buildings. A monster truck race skips this page and goes
## straight to the arenas (Menu.open_track_pick).

var _nature: BigButton
var _city: BigButton


func _ready() -> void:
	add_child(make_back_button())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_nature = _tile(&"nature", Color("8fd3b6"))
	_nature.pressed.connect(_on_pick.bind(WorldTheme.Group.NATURE))
	row.add_child(_nature)
	_city = _tile(&"city", Color("c3a6e6"))
	_city.pressed.connect(_on_pick.bind(WorldTheme.Group.CITY))
	row.add_child(_city)
	_city.disabled = TrackPick.worlds(WorldTheme.Group.CITY).is_empty()


func default_focus() -> Control:
	if Game.track_id != "" and not _city.disabled \
			and TrackPick.theme_of(Game.track_id).group == WorldTheme.Group.CITY:
		return _city
	return _nature


## The two tiles, in order: nature, city.
func tiles() -> Array[BigButton]:
	return [_nature, _city]


func _tile(kind: StringName, color: Color) -> BigButton:
	var tile := BigButton.new()
	tile.icon_kind = kind
	tile.tile_color = color
	tile.custom_minimum_size = Vector2(300, 300)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tile


func _on_pick(group: WorldTheme.Group) -> void:
	Sfx.play_ui(&"ui_select")
	if group == WorldTheme.Group.CITY:
		menu.push(CityMapScreen.new())
	else:
		menu.push(WorldScreen.new())
