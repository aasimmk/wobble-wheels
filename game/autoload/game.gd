extends Node
## Race settings shared between the menus and the race. Per-race choices
## live here; saved preferences (laps default, AI count, volumes) live in the
## Settings autoload and are copied in when a race is set up from the menu.

enum Mode {
	## One car, no countdown, no opponents: the original test drive, used by
	## the driving tests and the developer switches.
	FREE_DRIVE,
	## A full race: grid, countdown, AI cars, laps, finish screen.
	RACE,
}

## Track scenes in tracks/, in menu order. The first one is the default.
const TRACKS: Array[String] = ["greybox_01", "greybox_02", "greybox_03", "greybox_04", "beach", "jungle", "space", "arctic", "desert_canyon", "volcano", "candy_land", "toy_room", "paris", "london", "new_york", "tokyo", "sydney", "rome", "cairo", "dino_valley", "underwater", "dubai", "agra", "mumbai", "rio", "san_francisco",
	"arena_ranch", "arena_night", "arena_mud", "arena_snow"]
## Racers in game/cars/roster/, in menu order (content plan A6): the cars, then
## the monster trucks, flying kids and jetpack heroes (racers plan, Part B).
## The car pick shows them by kind, and every race is one kind. The first one is the default.
const CARS: Array[String] = ["pip", "kessler_k7", "brenner_r4", "corsaro_v", "ashby_gt", "redrock_69", "kaze_z", "volt_one", "mudlark", "lumiere_16", "rally_fox",
	"boulder", "rumbletum", "gumboot", "tumbledown", "wren", "whirly", "kite_kid", "jet_juno", "zip_zola", "dot_dash"]
## Scene the menus live in.
const MENU_SCENE := "res://game/ui/menu/menu.tscn"
## Scene a race (or a free drive) runs in.
const RACE_SCENE := "res://game/race/main.tscn"
## Most AI cars in one race.
const MAX_AI := 5

var mode := Mode.FREE_DRIVE

var player_count := 1:
	set(value):
		player_count = clampi(value, 1, InputRouter.MAX_PLAYERS)
		if player_count == 1:
			InputRouter.use_solo_defaults()
		else:
			InputRouter.use_versus_defaults()

var laps := 3
var ai_count := 4:
	set(value):
		ai_count = clampi(value, 0, MAX_AI)
## How fast the AI cars may go, as a multiple of their normal rubber-band
## limits (Settings "game/opponent_speed" picks one of
## SettingsDefaults.opponent_speed_scales).
var ai_speed := 1.0
## Every car's top speed and acceleration, as a multiple of its CarStats
## (Settings "game/race_speed" picks one of SettingsDefaults.race_speed_scales).
var race_speed := 1.0
## Split-screen halves side by side instead of top and bottom.
var split_vertical := false
## Car picked by each player on the car pick (content plan A7). Empty: car_id.
var car_ids: Array[String] = ["", ""]
## Paint picked by each player. Alpha 0: the player's slot colour.
var car_colors: Array[Color] = [Color(0, 0, 0, 0), Color(0, 0, 0, 0)]
## Skin tone picked by each player for character racers, an index into
## CharacterModel.SKIN_TONES (racers plan, A5). Saved as "playerN/skin_tone".
var skin_tones: Array[int] = [2, 2]
## Outfit (suit and helmet) picked by each player for character racers, an
## index below CharacterModel.OUTFIT_COUNT (racers plan, phase 3). Saved as
## "playerN/outfit".
var outfits: Array[int] = [0, 0]
## Racer kind of this race (RacerKind): player 1 picks it once for everyone
## on the kind step, and the AI field is the same kind. Empty: player 1's
## racer's kind (developer switches).
var race_kind: StringName = &""
var track_id := ""
## The car everyone races (no car-pick screen yet). Empty: the first in CARS.
var car_id := ""


func _ready() -> void:
	for key in [&"game/laps", &"game/ai_count", &"game/opponent_speed", &"game/race_speed", &"game/split_vertical",
			&"player1/skin_tone", &"player2/skin_tone", &"player1/outfit", &"player2/outfit"]:
		_on_setting_changed(key)
	Settings.changed.connect(_on_setting_changed)


## Saved preferences flow into the per-race choices. Developer switches
## (DevTools) are applied after this and win until the setting changes.
func _on_setting_changed(key: StringName) -> void:
	match key:
		&"game/laps":
			laps = Settings.get_value(key)
		&"game/ai_count":
			ai_count = Settings.get_value(key)
		&"game/opponent_speed":
			ai_speed = Settings.DEFAULTS.opponent_speed_scales[Settings.get_value(key)]
		&"game/race_speed":
			race_speed = Settings.DEFAULTS.race_speed_scales[Settings.get_value(key)]
		&"game/split_vertical":
			split_vertical = Settings.get_value(key)
		&"player1/skin_tone":
			skin_tones[0] = Settings.get_value(key)
		&"player2/skin_tone":
			skin_tones[1] = Settings.get_value(key)
		&"player1/outfit":
			outfits[0] = Settings.get_value(key)
		&"player2/outfit":
			outfits[1] = Settings.get_value(key)


## The CarDef for `id` (default: the chosen car, else the first in CARS),
## or null if there is no such car.
func car_def(id := "") -> CarDef:
	if id == "":
		id = car_id if car_id != "" else CARS[0]
	var path := "res://game/cars/roster/%s.tres" % id
	if not ResourceLoader.exists(path):
		push_error("no car '%s' in game/cars/roster/" % id)
		return null
	return load(path) as CarDef


## The CarDef player `slot` drives: their pick, else the default car. A pick
## of another kind than the race's (a car left over from a circuit race when
## an arena is picked, say) gives way to the race kind's first racer.
func player_car_def(slot: int) -> CarDef:
	var def := _picked_def(slot)
	var kind := field_kind()
	if def and def.get_kind() != kind:
		var ids := racers_of(kind)
		if not ids.is_empty():
			return car_def(ids[0])
	return def


## The CarDef player `slot` picked, whatever its kind (else the default car).
func _picked_def(slot: int) -> CarDef:
	if slot >= 0 and slot < car_ids.size() and car_ids[slot] != "":
		return car_def(car_ids[slot])
	return car_def()


## True if `id` (default: the chosen track) is a monster truck arena (arena
## plan, A1): its theme's group is ARENA.
func is_arena(id := "") -> bool:
	if id == "":
		id = track_id if track_id != "" else TRACKS[0]
	return TrackPick.theme_of(id).group == WorldTheme.Group.ARENA


## The racer kind every racer in the race shares (racers plan: one kind per
## race). Player 1 picks it on the kind step; empty: player 1's racer's kind.
## Trucks race only in arenas and arenas hold only trucks (arena plan): an
## arena is always a truck race, and a circuit race never is (a truck pick
## there falls back to cars).
func field_kind() -> StringName:
	if is_arena():
		return RacerKind.TRUCK
	var kind := race_kind
	if not RacerKind.is_kind(kind):
		var def := _picked_def(0)
		kind = def.get_kind() if def else RacerKind.CAR
	return RacerKind.CAR if kind == RacerKind.TRUCK else kind


## Laps for a race on a track with `theme`: the lap setting plus the theme's
## extra_laps, which every theme leaves at 0 (weather and laps plan, Part B).
func race_laps(theme: WorldTheme) -> int:
	return laps + (theme.extra_laps if theme else 0)


## Every racer id of `kind`, in Game.CARS order.
func racers_of(kind: StringName) -> Array[String]:
	var ids: Array[String] = []
	for id in CARS:
		if car_def(id).get_kind() == kind:
			ids.append(id)
	return ids


## The CarDef AI racer `index` (0, 1, ...) drives: the race's kind in turn,
## after the kind's first racer, so a race shows the different racers. A
## kind with fewer racers than AI slots repeats them (ai_field() gives each
## repeat its own look).
func ai_car_def(index: int) -> CarDef:
	var ids := racers_of(field_kind())
	if ids.is_empty():
		return car_def()
	return car_def(ids[(index + 1) % ids.size()])


## The paint player `slot` races in: their pick, else their slot colour.
func player_paint(slot: int) -> Color:
	if slot >= 0 and slot < car_colors.size() and car_colors[slot].a > 0.0:
		return car_colors[slot]
	return UiTheme.PLAYER_COLORS[clampi(slot, 0, UiTheme.PLAYER_COLORS.size() - 1)]


## How each of `count` AI racers looks (default: ai_count), as dictionaries
## {def: CarDef, paint: Color, skin: Color, outfit: int}. No two racers on the
## grid look the same, players included: a racer that appears twice gets a
## different paint each time and, for characters, a different skin tone or
## outfit as well.
func ai_field(count := -1) -> Array[Dictionary]:
	if count < 0:
		count = ai_count
	# Looks already on the grid, by racer id: [paint, tone, outfit].
	var taken := {}
	for slot in player_count:
		var def := player_car_def(slot)
		if def:
			_take(taken, def.id, [player_paint(slot), clampi(skin_tones[slot], 0, CharacterModel.SKIN_TONES.size() - 1), outfit(slot)])
	var field: Array[Dictionary] = []
	for i in count:
		var def := ai_car_def(i)
		var same: Array = taken.get(def.id, [])
		var paint := _free_paint(def, i, same)
		var tone := -1
		var suit := 0
		if not RacerKind.has_wheels(def.get_kind()):
			var pick := _free_suit(def, same.size(), same)
			tone = int(pick[0])
			suit = int(pick[1])
		_take(taken, def.id, [paint, tone, suit])
		var skin := CharacterModel.SKIN_TONES[tone] if tone >= 0 else Color(0, 0, 0, 0)
		field.append({def = def, paint = paint, skin = skin, outfit = suit})
	return field


func _take(taken: Dictionary, id: String, look: Array) -> void:
	if not taken.has(id):
		taken[id] = []
	(taken[id] as Array).append(look)


## The first paint, from AI racer `i`'s own colour on, that no racer with
## the same id already wears.
func _free_paint(def: CarDef, i: int, same: Array) -> Color:
	var options: Array[Color] = []
	for k in UiTheme.AI_COLORS.size():
		options.append(UiTheme.AI_COLORS[(i + k) % UiTheme.AI_COLORS.size()])
	for c in def.color_options:
		options.append(c)
	options.append_array(UiTheme.PLAYER_COLORS)
	for c in options:
		if not same.any(func(look: Array) -> bool: return (look[0] as Color).is_equal_approx(c)):
			return c
	return options[i % options.size()]


## A [skin tone, outfit] pair no character with the same id already has:
## the racer's own tone first, the outfits taking turns with each copy, then
## the other tones.
func _free_suit(def: CarDef, copy: int, same: Array) -> Array:
	var home := _default_tone(def)
	var tones := CharacterModel.SKIN_TONES.size()
	for step in tones:
		var tone := (home + step * 2) % tones
		for k in CharacterModel.OUTFIT_COUNT:
			var suit := (copy + k) % CharacterModel.OUTFIT_COUNT
			if not same.any(func(look: Array) -> bool: return look[1] == tone and look[2] == suit):
				return [tone, suit]
	return [home, 0]


## The skin tone a character racer wears when nobody picks one.
func _default_tone(def: CarDef) -> int:
	var tone := 2
	if def.model_script:
		var model: Object = def.model_script.new()
		if "default_skin" in model:
			tone = int(model.get("default_skin"))
		if model is Node:
			(model as Node).free()
	return clampi(tone, 0, CharacterModel.SKIN_TONES.size() - 1)


## The skin colour player `slot` picked (character racers only).
func skin_color(slot: int) -> Color:
	var tone := skin_tones[slot] if slot >= 0 and slot < skin_tones.size() else 2
	return CharacterModel.SKIN_TONES[clampi(tone, 0, CharacterModel.SKIN_TONES.size() - 1)]


## The outfit player `slot` picked (character racers only).
func outfit(slot: int) -> int:
	var pick := outfits[slot] if slot >= 0 and slot < outfits.size() else 0
	return clampi(pick, 0, CharacterModel.OUTFIT_COUNT - 1)


## Start a race with the current settings.
func start_race() -> void:
	mode = Mode.RACE
	get_tree().paused = false
	get_tree().change_scene_to_file(RACE_SCENE)


func go_to_menu() -> void:
	get_tree().paused = false
	if ResourceLoader.exists(MENU_SCENE):
		get_tree().change_scene_to_file(MENU_SCENE)
	else:
		get_tree().reload_current_scene()
