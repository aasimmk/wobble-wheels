class_name CarScreen
extends MenuScreen
## Car pick (content plan A7): a carousel of the roster in class order. The
## car turns on a stand between two big arrows; beside it, the car's class
## picture and a stat strip of three icons (speed, grip, acceleration) shown
## as filled pips, never numbers. A row of colour swatches sits under it and
## the big Go tile goes on (to player 2's pick, or to the track pick). With
## two players each picks in turn: the badge at the top shows whose pick it
## is in their colour.
##
## Cars still to unlock (a `stars_needed` above the saved StarBank) stay in
## the carousel so children see what they are saving for: the car turns as a
## dark silhouette under a big lock, with a star and the number of stars it
## needs, and a bar showing how far the bank has got. The Go tile shows the
## lock and only gives a little shake and a "no" sound when pressed, and the
## colour swatches are hidden, so nothing can pick a locked car. The bank's
## total sits in the top-right corner.
##
## Racers plan (A5): after Drive or Fly and the kind, the KindScreen opens
## this page with `kind` set, and the carousel then holds only racers of
## that kind. The last player's Go opens the track pick (Menu.open_track_pick:
## the arenas for monster trucks). Every race is one kind:
## player 1 picks it, and with two players player 2's car pick follows
## player 1's with the same kind (no second kind step). For flying kids and jetpack
## heroes a row of skin-tone tiles (a face in each tone) sits under the colour
## swatches; the pick is kept per player in Game.skin_tones and saved as the
## player's "skin_tone" setting.
##
## Racers plan, phase 3: beside the faces, two outfit tiles show a head and
## shoulders in the racer's paint, one in the plain suit and one in the
## alternate suit (white helmet with a stripe, white yoke). The pick turns
## the racer on the stand at once, is kept per player in Game.outfits and is
## saved as the player's "outfit" setting. No reading needed.

const PIPS := 5
## Starter car (Pip) values the pips are measured against.
const STARTER := {"max_speed": 16.0, "grip": 10.0, "acceleration": 14.0}
const STATS: Array[Array] = [[&"rocket", "max_speed"], [&"grip", "grip"], [&"bolt", "acceleration"]]
const LOCKED_GO := Color("6c757d")

## Which player picks on this page.
var slot := 0
## Racer kind on offer (RacerKind); empty shows the whole roster.
var kind: StringName = &""

var _index := 0
var _color_index := 0
var _table: CarTurntable
var _class_icon: Icon
var _pips: Array[Array] = []
var _swatch_row: HBoxContainer
var _swatches: Array[BigButton] = []
var _prev: BigButton
var _next: BigButton
var _go: BigButton
var _lock_overlay: Control
var _need_label: Label
var _need_bar: ProgressBar
var _bank_label: Label
var _refuse_tween: Tween
var _ids: Array[String] = []
var _skin_row: HBoxContainer
var _skins: Array[BigButton] = []
var _character_row: HBoxContainer
var _outfit_row: HBoxContainer
var _outfits: Array[BigButton] = []


func _ready() -> void:
	add_child(make_back_button())
	for id in Game.CARS:
		if kind == &"" or Game.car_def(id).get_kind() == kind:
			_ids.append(id)
	if _ids.is_empty():
		_ids = Game.CARS.duplicate()
	var picked := Game.car_ids[slot] if Game.car_ids[slot] != "" else Game.car_id
	_index = maxi(_ids.find(picked), 0)
	# A remembered car that is locked again (after "Reset everything") is not
	# offered first; the developer --car switch may still open on one.
	if not StarBank.is_unlocked_id(_ids[_index]) and not DevTools.args.has("car"):
		_index = 0

	var badge := Icon.make(&"person", 96, UiTheme.PLAYER_COLORS[slot])
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	badge.offset_top = 24
	badge.offset_left = -48
	badge.offset_right = 48
	badge.offset_bottom = 120
	badge.visible = Game.player_count > 1
	add_child(badge)
	add_child(_make_bank_badge())

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.offset_top = 110
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	centre.add_child(column)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	column.add_child(row)
	_prev = _arrow(&"arrow_left", -1)
	row.add_child(_prev)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(440, 270)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stage)
	_table = CarTurntable.new()
	_table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_table)
	_lock_overlay = _make_lock_overlay()
	stage.add_child(_lock_overlay)
	_next = _arrow(&"arrow_right", 1)
	row.add_child(_next)

	var stats := VBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 8)
	row.add_child(stats)
	_class_icon = Icon.make(&"car", 92)
	stats.add_child(_class_icon)
	for stat in STATS:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(Icon.make(stat[0], 44))
		var pips: Array[Panel] = []
		for k in PIPS:
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(20, 20)
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(pip)
			pips.append(pip)
		_pips.append(pips)
		stats.add_child(line)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 40)
	column.add_child(bottom)
	_swatch_row = HBoxContainer.new()
	_swatch_row.add_theme_constant_override("separation", 14)
	bottom.add_child(_swatch_row)
	_go = BigButton.new()
	_go.icon_kind = &"arrow_right"
	_go.tile_color = UiTheme.ACCENT
	_go.custom_minimum_size = Vector2(150, 130)
	_go.pressed.connect(_on_go)
	bottom.add_child(_go)
	_character_row = HBoxContainer.new()
	_character_row.name = "CharacterRow"
	_character_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_character_row.add_theme_constant_override("separation", 44)
	column.add_child(_character_row)
	_skin_row = HBoxContainer.new()
	_skin_row.name = "SkinTones"
	_skin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_skin_row.add_theme_constant_override("separation", 14)
	_character_row.add_child(_skin_row)
	_outfit_row = HBoxContainer.new()
	_outfit_row.name = "Outfits"
	_outfit_row.add_theme_constant_override("separation", 14)
	_character_row.add_child(_outfit_row)
	for i in CharacterModel.OUTFIT_COUNT:
		var tile := BigButton.new()
		tile.icon_kind = &"outfit_alt" if i == 1 else &"outfit"
		tile.tile_color = Color(0.11, 0.14, 0.24, 0.85)
		tile.selected = i == Game.outfit(slot)
		tile.custom_minimum_size = Vector2(96, 96)
		tile.pressed.connect(_on_outfit.bind(i))
		_outfit_row.add_child(tile)
		_outfits.append(tile)
	for i in CharacterModel.SKIN_TONES.size():
		var tone := CharacterModel.SKIN_TONES[i]
		var tile := BigButton.new()
		tile.icon_kind = &"person"
		tile.icon_color = tone
		tile.tile_color = Color(0.11, 0.14, 0.24, 0.85)
		tile.selected = i == Game.skin_tones[slot]
		tile.custom_minimum_size = Vector2(96, 96)
		tile.pressed.connect(_on_skin.bind(i))
		_skin_row.add_child(tile)
		_skins.append(tile)
	_table.skin = Game.skin_color(slot)
	_table.outfit = Game.outfit(slot)
	_show_car()


func default_focus() -> Control:
	return _go


func _arrow(kind: StringName, step: int) -> BigButton:
	var button := BigButton.new()
	button.icon_kind = kind
	button.custom_minimum_size = Vector2(110, 110)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_on_step.bind(step))
	return button


func _unhandled_input(event: InputEvent) -> void:
	# Shoulder buttons and Q/E flick through the cars from anywhere.
	if event.is_action_pressed(&"ui_page_up"):
		_on_step(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_page_down"):
		_on_step(1)
		get_viewport().set_input_as_handled()


func current_def() -> CarDef:
	return Game.car_def(_ids[_index])


## Racer ids the carousel holds, in order.
func shown_ids() -> Array[String]:
	return _ids


## True when the skin-tone row is showing (character racers).
func shows_skin_tones() -> bool:
	return _character_row != null and _character_row.visible


## True when the outfit tiles are showing (character racers).
func shows_outfits() -> bool:
	return shows_skin_tones() and _outfit_row.visible


## The outfit tiles, plain first.
func outfit_tiles() -> Array[BigButton]:
	return _outfits


## The racer turning on the stand.
func get_turntable() -> CarTurntable:
	return _table


## True when the car on the stand can't be picked yet.
func is_locked() -> bool:
	return not StarBank.is_unlocked(current_def())


## Show racer `index` of the carousel (shown_ids(); all of Game.CARS when
## no kind is set), for tests and the developer switches.
func show_index(index: int) -> void:
	_index = posmod(index, _ids.size())
	_color_index = 0
	_show_car()


## Top-right corner: a star and the bank's total.
func _make_bank_badge() -> Control:
	var panel := PanelContainer.new()
	panel.name = "Bank"
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0, 0, 0, 0.35), 22, 14))
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -24
	panel.offset_right = -24
	panel.offset_top = 24
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	row.add_child(Icon.make(&"star", 52, StarPickup.GOLD))
	_bank_label = Label.new()
	_bank_label.add_theme_font_size_override("font_size", 44)
	_bank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bank_label.text = str(StarBank.total)
	row.add_child(_bank_label)
	return panel


## Along the bottom of a locked car's stand, clear of the silhouette: a big
## lock, then a star, the stars needed and a bar filled as far as the bank
## has got.
func _make_lock_overlay() -> Control:
	var overlay := HBoxContainer.new()
	overlay.name = "Lock"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	overlay.grow_vertical = Control.GROW_DIRECTION_BEGIN
	overlay.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_theme_constant_override("separation", 10)
	var lock := Icon.make(&"lock", 96, StarPickup.GOLD)
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	overlay.add_child(lock)
	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0, 0, 0, 0.55), 22, 10))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(pill)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	pill.add_child(column)
	var need := HBoxContainer.new()
	need.alignment = BoxContainer.ALIGNMENT_CENTER
	need.add_theme_constant_override("separation", 8)
	column.add_child(need)
	need.add_child(Icon.make(&"star", 48, StarPickup.GOLD))
	_need_label = Label.new()
	_need_label.add_theme_font_size_override("font_size", 44)
	_need_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	need.add_child(_need_label)
	_need_bar = ProgressBar.new()
	_need_bar.show_percentage = false
	_need_bar.custom_minimum_size = Vector2(150, 14)
	_need_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(UiTheme.PAPER, 0.3)
	back.set_corner_radius_all(7)
	var fill := StyleBoxFlat.new()
	fill.bg_color = StarPickup.GOLD
	fill.set_corner_radius_all(7)
	_need_bar.add_theme_stylebox_override("background", back)
	_need_bar.add_theme_stylebox_override("fill", fill)
	column.add_child(_need_bar)
	return overlay


func _on_step(step: int) -> void:
	Sfx.play_ui(&"ui_move")
	_index = posmod(_index + step, _ids.size())
	_color_index = 0
	_show_car()


func _show_car() -> void:
	var def := current_def()
	var locked := not StarBank.is_unlocked(def)
	_table.locked = locked
	_table.def = def
	_lock_overlay.visible = locked
	_need_label.text = str(def.stars_needed)
	_need_bar.max_value = maxf(float(def.stars_needed), 1.0)
	_need_bar.value = minf(float(StarBank.total), _need_bar.max_value)
	_bank_label.text = str(StarBank.total)
	_go.icon_kind = &"lock" if locked else &"arrow_right"
	_go.tile_color = LOCKED_GO if locked else UiTheme.ACCENT
	_class_icon.kind = def.tile_icon
	_class_icon.color = CarTurntable.SILHOUETTE if locked else _paint(def)
	for i in STATS.size():
		var key: String = STATS[i][1]
		var ratio: float = float(def.stats.get(key)) / float(STARTER[key]) if def.stats else 1.0
		var filled := clampi(roundi(3.0 + (ratio - 1.0) * 20.0), 1, PIPS)
		for k in PIPS:
			var box := StyleBoxFlat.new()
			box.bg_color = UiTheme.ACCENT if k < filled else Color(UiTheme.PAPER, 0.35)
			box.set_corner_radius_all(10)
			box.border_color = UiTheme.INK
			box.set_border_width_all(3)
			_pips[i][k].add_theme_stylebox_override("panel", box)
	_build_swatches(def)
	_table.paint = _paint(def)
	_tint_outfits(_paint(def))
	var character := not RacerKind.has_wheels(def.get_kind())
	if _character_row.visible != character:
		var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		_character_row.visible = character
		if focused != null and (_skins.has(focused) or _outfits.has(focused)) and not character:
			_go.grab_focus.call_deferred()


## Outfit tiles show the suit in the paint on the stand.
func _tint_outfits(color: Color) -> void:
	for tile in _outfits:
		tile.icon_color = color


func _options(def: CarDef) -> PackedColorArray:
	var options := PackedColorArray([UiTheme.PLAYER_COLORS[slot]])
	for c in def.color_options:
		if not c.is_equal_approx(options[0]):
			options.append(c)
	return options


func _paint(def: CarDef) -> Color:
	var options := _options(def)
	return options[clampi(_color_index, 0, options.size() - 1)]


func _build_swatches(def: CarDef) -> void:
	var focused := _swatches.find(get_viewport().gui_get_focus_owner()) if is_inside_tree() else -1
	for s in _swatches:
		s.queue_free()
	_swatches.clear()
	var options := _options(def) if StarBank.is_unlocked(def) else PackedColorArray()
	for i in options.size():
		var swatch := BigButton.new()
		swatch.icon_kind = &""
		swatch.tile_color = options[i]
		swatch.selected = i == _color_index
		swatch.custom_minimum_size = Vector2(100, 100)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.pressed.connect(_on_color.bind(i))
		_swatch_row.add_child(swatch)
		_swatches.append(swatch)
	if focused >= 0:
		if _swatches.is_empty():
			_go.grab_focus.call_deferred()  # a locked car has no swatches
		else:
			_swatches[mini(focused, _swatches.size() - 1)].grab_focus.call_deferred()


func _on_color(i: int) -> void:
	Sfx.play_ui(&"ui_select")
	_color_index = i
	for k in _swatches.size():
		_swatches[k].selected = k == i
	var def := current_def()
	_table.paint = _paint(def)
	_class_icon.color = _paint(def)
	_tint_outfits(_paint(def))


func _on_skin(i: int) -> void:
	Sfx.play_ui(&"ui_select")
	Game.skin_tones[slot] = i
	for k in _skins.size():
		_skins[k].selected = k == i
	_table.skin = Game.skin_color(slot)


func _on_outfit(i: int) -> void:
	Sfx.play_ui(&"ui_select")
	Game.outfits[slot] = i
	for k in _outfits.size():
		_outfits[k].selected = k == i
	_table.outfit = i


func _on_go() -> void:
	if is_locked():
		_refuse()
		return
	Sfx.play_ui(&"ui_select")
	var def := current_def()
	Game.car_ids[slot] = def.id
	Game.car_colors[slot] = _paint(def) if _color_index > 0 else Color(0, 0, 0, 0)
	var key := Settings.player_key(slot, &"skin_tone")
	var outfit_key := Settings.player_key(slot, &"outfit")
	var dirty := false
	if Settings.get_value(key) != Game.skin_tones[slot]:
		Settings.set_value(key, Game.skin_tones[slot])
		dirty = true
	if Settings.get_value(outfit_key) != Game.outfit(slot):
		Settings.set_value(outfit_key, Game.outfit(slot))
		dirty = true
	if dirty:
		Settings.save()
	if slot + 1 < Game.player_count:
		# The kind is picked once for the race: the next player goes
		# straight to the car pick of that kind.
		var next := CarScreen.new()
		next.slot = slot + 1
		next.kind = kind
		menu.push(next)
	elif menu:
		menu.open_track_pick()
	else:
		ScreenWipe.change_scene(get_tree(), Game.start_race)


## A locked Go tile shakes its head: a short side-to-side wobble that ends
## exactly at rest (offset transform only, so the layout never moves).
func _refuse() -> void:
	Sfx.play_ui(&"ui_back")
	if _refuse_tween:
		_refuse_tween.kill()
	_refuse_tween = _go.create_tween()
	for angle: float in [0.12, -0.10, 0.06, 0.0]:
		_refuse_tween.tween_property(_go, "offset_transform_rotation", angle, 0.06)
	_refuse_tween.tween_callback(func() -> void: _go.offset_transform_rotation = 0.0)
