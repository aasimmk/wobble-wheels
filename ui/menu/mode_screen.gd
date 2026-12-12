class_name ModeScreen
extends MenuScreen
## First step of the racer pick (racers plan, A5): two big tiles, Drive and
## Fly. Drive shows a car turning on its stand over a road; Fly shows a
## flying kid over a cloud. Picking one opens the KindScreen for that
## category (car or monster truck; wings or jetpack). Player 1 picks for the
## whole race. Focus starts on the category of the last race's kind.

const TILE := Vector2(340, 350)
const COLORS := {RacerKind.DRIVE: Color("f6bd60"), RacerKind.FLY: Color("a0c4ff")}
const ICONS := {RacerKind.DRIVE: &"road", RacerKind.FLY: &"cloud"}
## The racer kind shown turning on each tile.
const SHOWN := {RacerKind.DRIVE: RacerKind.CAR, RacerKind.FLY: RacerKind.FLYER}

var _tiles: Array[BigButton] = []


func _ready() -> void:
	add_child(make_back_button())
	add_child(make_player_badge(0))
	var centre := make_content_centre()
	add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 60)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(row)
	for mode in RacerKind.MODES:
		var def := KindScreen.first_of(SHOWN[mode])
		var tile := KindScreen.racer_tile(def, COLORS[mode], ICONS[mode], TILE)
		tile.pressed.connect(_on_pick.bind(mode))
		row.add_child(tile)
		_tiles.append(tile)


func default_focus() -> Control:
	var kind := Game.race_kind
	if not RacerKind.is_kind(kind):
		var picked := Game.car_ids[0] if Game.car_ids[0] != "" else Game.car_id
		kind = Game.car_def(picked).get_kind() if picked != "" and Game.CARS.has(picked) else RacerKind.CAR
	return tile_for(RacerKind.mode_of(kind))


## The tile for `mode` (RacerKind.DRIVE or RacerKind.FLY).
func tile_for(mode: StringName) -> BigButton:
	return _tiles[maxi(RacerKind.MODES.find(mode), 0)]


func _on_pick(mode: StringName) -> void:
	Sfx.play_ui(&"ui_select")
	var kinds := KindScreen.new()
	kinds.mode = mode
	menu.push(kinds)
