class_name KindScreen
extends MenuScreen
## Second step of the racer pick (racers plan, A5): after Drive or Fly
## (ModeScreen), two big tiles, one per kind in that category. Drive offers
## a car and a monster truck; Fly offers a flying kid and a jetpack hero.
## Each tile shows a racer of that kind turning on a little stand above the
## kind's picture, so no reading is needed. Picking one sets the race's kind
## (Game.race_kind) and opens player 1's CarScreen filtered to that kind.
## The kind is picked once for the race: with two players, player 2 then
## picks their own racer of the same kind.

const TILE := Vector2(300, 310)
## Tile colour of each kind.
const COLORS := {
	RacerKind.CAR: Color("8ecae6"), RacerKind.TRUCK: Color("f2b880"),
	RacerKind.FLYER: Color("8fd3b6"), RacerKind.JETPACK: Color("f4a3c0"),
}
const ICONS := {RacerKind.CAR: &"car", RacerKind.TRUCK: &"truck", RacerKind.FLYER: &"wings", RacerKind.JETPACK: &"jetpack"}

## The category on offer (RacerKind.DRIVE or RacerKind.FLY).
var mode: StringName = RacerKind.DRIVE

var _kinds: Array[StringName] = []
var _tiles: Array[BigButton] = []


func _ready() -> void:
	add_child(make_back_button())
	add_child(make_player_badge(0))
	var centre := make_content_centre()
	add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(row)
	_kinds = RacerKind.kinds_of(mode)
	for kind in _kinds:
		var tile := racer_tile(first_of(kind), COLORS[kind], ICONS[kind], TILE)
		tile.pressed.connect(_on_pick.bind(kind))
		row.add_child(tile)
		_tiles.append(tile)


func default_focus() -> Control:
	var kind := Game.race_kind
	if not RacerKind.is_kind(kind):
		var picked := Game.car_ids[0] if Game.car_ids[0] != "" else Game.car_id
		kind = Game.car_def(picked).get_kind() if picked != "" and Game.CARS.has(picked) else RacerKind.CAR
	return _tiles[maxi(_kinds.find(kind), 0)]


## The kinds on offer, in tile order.
func kinds() -> Array[StringName]:
	return _kinds


## The tile for `kind`, or null when this page does not offer it.
func tile_for(kind: StringName) -> BigButton:
	var i := _kinds.find(kind)
	return _tiles[i] if i >= 0 else null


## The first racer of `kind` in Game.CARS, shown on its tile.
static func first_of(kind: StringName) -> CarDef:
	for id in Game.CARS:
		var def := Game.car_def(id)
		if def.get_kind() == kind:
			return def
	return null


## A tile of `color` with racer `def` turning on a stand above `icon`, in
## player 1's paint (cars and trucks), skin tone and outfit. Used here and
## on the Drive or Fly page.
static func racer_tile(def: CarDef, color: Color, icon: StringName, tile_size: Vector2) -> BigButton:
	var tile := BigButton.new()
	tile.icon_kind = &""
	tile.tile_color = color
	tile.custom_minimum_size = tile_size
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	column.add_theme_constant_override("separation", 0)
	tile.add_child(column)
	var table := CarTurntable.new()
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.custom_minimum_size = Vector2(0, 150)
	if def:
		table.paint = UiTheme.PLAYER_COLORS[0] if RacerKind.has_wheels(def.get_kind()) else def.default_color
		table.skin = Game.skin_color(0)
		table.outfit = Game.outfit(0)
		table.def = def
	column.add_child(table)
	var picture := Icon.make(icon, 84)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	return tile


func _on_pick(kind: StringName) -> void:
	Sfx.play_ui(&"ui_select")
	Game.race_kind = kind
	var cars := CarScreen.new()
	cars.slot = 0
	cars.kind = kind
	menu.push(cars)
