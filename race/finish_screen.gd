class_name FinishScreen
extends CanvasLayer
## Results after a race: every car in finishing order, as a row with its place
## (gold, silver, bronze for the top three), a car in its colour, who drove it
## (P1, P2 or a robot for the AI), the stars a player collected and the time.
## Two big buttons beside the list: play again (focused first) and back to
## the menu. Player rows sit on a strip in their colour. The buttons
## wake up after INPUT_DELAY so a player still holding accelerate (Space is
## also "accept") doesn't skip the results by accident.
##
## When the race's stars opened a car (StarBank), a gold "new car" card pops
## in above the buttons once the rows are in: an open lock, a star and the
## new car turning on its stand (up to three). Its border glows gold and
## back slowly, one cycle every PULSE_SECONDS: a soft pulse well under the
## three-flashes-a-second rule, and with Calm screen on it holds still.
##
## Racers plan, phase 3: each player's racer stands beside the trophy on a
## little stand in their colour (player 1 on the left, player 2 on the
## right), in their paint, skin tone and outfit. Once the rows are in it
## turns to face the camera and plays its kind's VictoryPose: a car hops
## onto its back wheels and spins, a truck bounces, a flyer cheers and rolls,
## a jetpack hero cheers and lifts off on its jets. Under Calm screen it only
## rises a little and cheers.
##
## Review G5: each player who finished sees their finish bonus beside their
## stars (a chequered flag and "+4"), the stars StarBank.finish_bonus() added.
## When the race won a better trophy for the track than the one kept
## (Trophies), a trophy badge in the medal's colour pops onto the row of each
## player who earned it, with the bonus-star sound and one slow wiggle (just
## the pop under Calm screen). It never blinks.

## Seconds before the buttons take presses.
const INPUT_DELAY := 1.0
## Most new cars the card shows (each is a little 3D stand).
const MAX_NEW_CARS := 3
## One glow cycle of the new-car card's border, in seconds.
const PULSE_SECONDS := 1.2
const NEW_CAR_GOLD := Color("ffd23f")
## Each player's victory stand.
const PODIUM_SIZE := Vector2(204, 130)
## The new-trophy badge on a player's row.
const TROPHY_SIZE := 56.0

signal play_again_pressed
signal menu_pressed

var _play_again: BigButton
var _new_car_card: Control
var _new_car_ids: Array[String] = []
var _pulse: Tween
var _podium: Array[CarTurntable] = []
var _trophies: Array[TrophyBadge] = []
var _bonuses: Dictionary[int, int] = {}


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


## Show the results; `opened` lists the cars this race's stars unlocked, and
## `new_trophy` the place of a new best trophy on this track (0 for none).
func show_results(order: Array[Racer], race: RaceManager, opened: Array[CarDef] = [], new_trophy := 0) -> void:
	var root := Control.new()
	root.name = "Root"
	root.theme = UiTheme.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.1, 0.2, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	center.add_child(panel)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 36)
	panel.add_child(split)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	split.add_child(column)

	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation", 10)
	var players: Array[Racer] = []
	for racer in order:
		if racer.is_human():
			players.append(racer)
	players.sort_custom(func(a: Racer, b: Racer) -> bool: return a.player_slot < b.player_slot)
	title.add_child(_podium_stand(players[0]) if players.size() > 0 else Icon.make(&"flag", 56))
	title.add_child(Icon.make(&"trophy", 72, UiTheme.MEDALS[0]))
	title.add_child(_podium_stand(players[1]) if players.size() > 1 else Icon.make(&"flag", 56))
	column.add_child(title)

	var rows: Array[Control] = []
	for racer in order:
		var row := _row(racer, race, new_trophy)
		column.add_child(row)
		rows.append(row)

	# Buttons in a column to the right of the list, so seven rows still fit
	# a 720-pixel-high window.
	var buttons := VBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 32)
	split.add_child(buttons)
	if not opened.is_empty():
		_new_car_card = _make_new_car_card(opened)
		buttons.add_child(_new_car_card)
	_play_again = _button(&"retry", UiTheme.GOOD)
	_play_again.name = "PlayAgain"
	_play_again.pressed.connect(_on_play_again)
	buttons.add_child(_play_again)
	var menu := _button(&"home", UiTheme.BUTTON)
	menu.name = "Home"
	menu.pressed.connect(_on_menu)
	buttons.add_child(menu)

	root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.35)
	_drop_in(rows)
	_pose_after(0.3 + 0.07 * rows.size())
	if not _trophies.is_empty():
		_pop_in_trophies(0.4 + 0.07 * rows.size())
	if _new_car_card:
		_pop_in_card(0.45 + 0.07 * rows.size() + (0.5 if not _trophies.is_empty() else 0.0))
	for button: BigButton in [_play_again, menu]:
		button.disabled = true
	await get_tree().create_timer(INPUT_DELAY, true).timeout
	if not is_inside_tree():
		return
	for button: BigButton in [_play_again, menu]:
		button.disabled = false
	_play_again.grab_focus()


func focus_play_again() -> void:
	_play_again.grab_focus()


## Ids of the cars the new-car card shows (empty: no card).
func new_car_ids() -> Array[String]:
	return _new_car_ids.duplicate()


## True while the card's border glow is running (never with Calm screen).
func is_pulsing() -> bool:
	return _pulse != null and _pulse.is_valid() and _pulse.is_running()


## The new-trophy badges on the players' rows (empty: no new best).
func new_trophies() -> Array[TrophyBadge]:
	return _trophies.duplicate()


## The finish bonus shown in player `slot`'s row (0 when none is shown).
func bonus_shown(slot: int) -> int:
	return _bonuses.get(slot, 0)


## The players' stands beside the trophy, player 1 first.
func podium() -> Array[CarTurntable]:
	return _podium.duplicate()


## A player's racer on a little stand framed in their colour.
func _podium_stand(racer: Racer) -> Control:
	var frame := PanelContainer.new()
	frame.name = "Podium%d" % (racer.player_slot + 1)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiTheme.panel_style(UiTheme.player_panel_color(racer.player_slot), 18, 4)
	style.border_color = UiTheme.PLAYER_COLORS[racer.player_slot]
	style.set_border_width_all(4)
	frame.add_theme_stylebox_override("panel", style)
	var table := CarTurntable.new()
	table.custom_minimum_size = PODIUM_SIZE
	table.paint = racer.car.paint if is_instance_valid(racer.car) else racer.color
	table.skin = Game.skin_color(racer.player_slot)
	table.outfit = Game.outfit(racer.player_slot)
	table.def = Game.player_car_def(racer.player_slot)
	frame.add_child(table)
	_podium.append(table)
	return frame


## Each player's racer strikes its pose once the rows are in.
func _pose_after(delay: float) -> void:
	get_tree().create_timer(delay, true).timeout.connect(func() -> void:
		for table in _podium:
			if is_instance_valid(table):
				table.celebrate(Feel.is_calm()))


## Gold card: an open lock and a star over the new cars turning on stands.
func _make_new_car_card(opened: Array[CarDef]) -> Control:
	var card := PanelContainer.new()
	card.name = "NewCar"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiTheme.panel_style(Color(0.1, 0.12, 0.25, 0.85), 22, 10)
	style.border_color = NEW_CAR_GOLD
	style.set_border_width_all(6)
	style.shadow_color = Color(NEW_CAR_GOLD, 0.0)
	style.shadow_size = 14
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 6)
	head.add_child(Icon.make(&"star", 44, NEW_CAR_GOLD))
	head.add_child(Icon.make(&"lock_open", 60, NEW_CAR_GOLD))
	head.add_child(Icon.make(&"star", 44, NEW_CAR_GOLD))
	column.add_child(head)
	var cars := HBoxContainer.new()
	cars.alignment = BoxContainer.ALIGNMENT_CENTER
	cars.add_theme_constant_override("separation", 0)
	column.add_child(cars)
	var shown := opened.slice(0, MAX_NEW_CARS)
	var stand_size := Vector2(240, 150) if shown.size() == 1 else Vector2(150, 100)
	for def: CarDef in shown:
		var table := CarTurntable.new()
		table.custom_minimum_size = stand_size
		table.paint = def.default_color
		table.def = def
		cars.add_child(table)
		_new_car_ids.append(def.id)
	return card


## The card pops in after the rows, with the bonus-star sound; then, unless
## Calm screen is on, its border glows gold and back.
func _pop_in_card(delay: float) -> void:
	var card := _new_car_card
	card.offset_transform_enabled = true
	card.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	card.offset_transform_scale = Vector2(0.5, 0.5)
	card.modulate.a = 0.0
	var tw := card.create_tween().set_parallel()
	tw.tween_property(card, "modulate:a", 1.0, 0.2).set_delay(delay)
	tw.tween_property(card, "offset_transform_scale", Vector2.ONE, 0.4).set_delay(delay) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		card.offset_transform_scale = Vector2.ONE
		Sfx.play_ui(&"bonus_star")
		if not Feel.is_calm():
			_start_pulse())


func _start_pulse() -> void:
	var style := _new_car_card.get_theme_stylebox("panel") as StyleBoxFlat
	_pulse = _new_car_card.create_tween().set_loops()
	var half := PULSE_SECONDS * 0.5
	_pulse.tween_property(style, "shadow_color", Color(NEW_CAR_GOLD, 0.7), half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse.tween_property(style, "shadow_color", Color(NEW_CAR_GOLD, 0.0), half) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The new-trophy badges pop in after the rows with the bonus-star sound,
## overshooting a little; unless Calm screen is on, each then wiggles once,
## slowly. Each ends exactly at rest.
func _pop_in_trophies(delay: float) -> void:
	get_tree().create_timer(delay, true).timeout.connect(func() -> void:
		if is_inside_tree():
			Sfx.play_ui(&"bonus_star"))
	for badge in _trophies:
		badge.offset_transform_enabled = true
		badge.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		badge.offset_transform_scale = Vector2.ZERO
		var tw := badge.create_tween()
		tw.tween_property(badge, "offset_transform_scale", Vector2.ONE, 0.45).set_delay(delay) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if not Feel.is_calm():
			for angle: float in [-0.25, 0.2, 0.0]:
				tw.tween_property(badge, "offset_transform_rotation", angle, 0.22) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void:
			badge.offset_transform_scale = Vector2.ONE
			badge.offset_transform_rotation = 0.0)


## Rows pop in one after another, top first (offset transform only, so the
## layout never moves; each ends exactly at rest).
func _drop_in(rows: Array[Control]) -> void:
	for i in rows.size():
		var row := rows[i]
		row.offset_transform_enabled = true
		row.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		row.offset_transform_scale = Vector2(0.6, 0.6)
		row.modulate.a = 0.0
		var tw := row.create_tween().set_parallel()
		var delay := 0.15 + 0.07 * i
		tw.tween_property(row, "modulate:a", 1.0, 0.15).set_delay(delay)
		tw.tween_property(row, "offset_transform_scale", Vector2.ONE, 0.3).set_delay(delay) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(func() -> void: row.offset_transform_scale = Vector2.ONE)


## One results row on a soft strip: the player's colour for a player, faint
## for an AI car.
func _row(racer: Racer, _race: RaceManager, new_trophy := 0) -> Control:
	var strip := PanelContainer.new()
	var tint := UiTheme.player_panel_color(racer.player_slot) if racer.is_human() else Color(1, 1, 1, 0.08)
	var style := UiTheme.panel_style(tint, 18, 0)
	style.content_margin_left = 10
	style.content_margin_right = 16
	style.shadow_size = 4 if racer.is_human() else 0
	style.shadow_offset = Vector2(0, 3)
	strip.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	strip.add_child(row)
	var place := Label.new()
	place.text = str(racer.position)
	place.custom_minimum_size = Vector2(64, 0)
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place.add_theme_font_size_override("font_size", 44)
	if racer.position <= 3:
		place.add_theme_color_override("font_color", UiTheme.MEDALS[racer.position - 1])
	row.add_child(place)
	row.add_child(Icon.make(&"car", 56, racer.color))
	if racer.is_human():
		var tag := Label.new()
		tag.text = "P%d" % (racer.player_slot + 1)
		tag.custom_minimum_size = Vector2(70, 0)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(tag)
	else:
		var robot := Icon.make(&"robot", 46)
		robot.custom_minimum_size = Vector2(70, 46)
		row.add_child(robot)
	var stars := HBoxContainer.new()
	stars.custom_minimum_size = Vector2(110, 0)
	if racer.is_human():
		stars.add_child(Icon.make(&"star", 40, StarPickup.GOLD))
		var count := Label.new()
		count.text = str(racer.car.stars)
		stars.add_child(count)
	row.add_child(stars)
	# The finish bonus (review G5): a chequered flag and the stars it added.
	var bonus := HBoxContainer.new()
	bonus.name = "Bonus"
	bonus.custom_minimum_size = Vector2(100, 0)
	bonus.add_theme_constant_override("separation", 2)
	var extra := StarBank.finish_bonus(racer)
	if extra > 0:
		bonus.add_child(Icon.make(&"flag", 36))
		var plus := Label.new()
		plus.text = "+%d" % extra
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plus.add_theme_color_override("font_color", StarPickup.GOLD)
		bonus.add_child(plus)
		_bonuses[racer.player_slot] = extra
	row.add_child(bonus)
	var time := Label.new()
	time.custom_minimum_size = Vector2(150, 0)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time.text = _clock(racer.finish_time) if racer.finished else ""
	time.modulate = Color(1, 1, 1, 0.85)
	row.add_child(time)
	# A new best trophy for the track: a badge on the row of each player who
	# earned it; an empty slot of the same size keeps the columns lined up.
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(TROPHY_SIZE, TROPHY_SIZE)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if new_trophy > 0 and racer.is_human() and racer.finished and racer.position == new_trophy:
		var badge := TrophyBadge.new()
		badge.name = "NewTrophy"
		badge.place = new_trophy
		badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot.add_child(badge)
		_trophies.append(badge)
	row.add_child(slot)
	return strip


func _button(kind: StringName, color: Color) -> BigButton:
	var button := BigButton.new()
	button.icon_kind = kind
	button.tile_color = color
	button.custom_minimum_size = Vector2(150, 130)
	return button


func _on_play_again() -> void:
	play_again_pressed.emit()
	var tree := get_tree()
	ScreenWipe.change_scene(tree, func() -> void:
		tree.paused = false
		tree.reload_current_scene())


func _on_menu() -> void:
	menu_pressed.emit()
	ScreenWipe.change_scene(get_tree(), Game.go_to_menu)


static func _clock(seconds: float) -> String:
	var minutes := floori(seconds / 60.0)
	return "%d:%04.1f" % [minutes, seconds - minutes * 60.0]
