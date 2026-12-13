class_name RaceHud
extends CanvasLayer
## One player's race HUD, drawn inside that player's part of the screen
## (`region`, in fractions of the window: the whole window solo, the top or
## bottom half in split-screen). No words, only pictures and numbers, each on
## a soft rounded panel with a drop shadow (in the player's colour in
## split-screen):
##   top left      stars collected
##   top centre    race progress: a strip from start to finish flag, one
##                 section per lap, with the player's car and a dot for every
##                 other racer (beside the stars when there is room, else just
##                 under them). It also shows the laps, so there is no lap
##                 counter of its own; the strip hops when a new lap starts.
##   bottom right  race position, big, in a medal colour for 1st to 3rd
##   bottom left   speed dial with the speed in km/h
##   centre        a turn-around arrow when driving the wrong way, a big flag
##                 when the last lap starts, a medal when finished
##   bottom centre the reset button (its icon and key) after a while off the
##                 road or stuck, so a child who wandered off knows the way back
## Values pop when they change (visual polish V5). Pops use the 4.7 offset
## transform, so they never move the layout, and every pop ends at rest.

## Part of the window this HUD covers (anchors, 0..1).
var region := Rect2(0, 0, 1, 1):
	set(value):
		region = value
		if _root:
			_apply_region()
## Smaller everything, for split-screen halves; also tints the panels with
## the player's colour.
var compact := false

var _race: RaceManager
var _racer: Racer
var _root: Control
var _stars_panel: PanelContainer
var _star_icon: Icon
var _stars: Label
var _place_badge: PanelContainer
var _place: Label
var _of: Label
var _speed_panel: PanelContainer
var _progress: RaceProgress
var _speedometer: Speedometer
var _wrong_way: Icon
var _banner: Control
var _banner_icon: Icon
var _banner_label: Label
var _wrong_tween: Tween
var _reset_hint: PanelContainer
var _reset_key: Label
var _reset_tween: Tween
var _stall_time := 0.0
var _banner_tween: Tween
var _shown_place := 0
var _shown_stars := -1
var _slot := -1


func _ready() -> void:
	layer = 2
	_root = Control.new()
	_root.name = "Root"
	_root.theme = UiTheme.get_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_apply_region()
	var k := _k()
	var margin := roundi(18 * k)

	# Stars, top left.
	_stars_panel = _panel("Stars")
	_stars_panel.position = Vector2(margin, margin)
	var stars := HBoxContainer.new()
	stars.add_theme_constant_override("separation", roundi(8 * k))
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars_panel.add_child(stars)
	_star_icon = Icon.make(&"star", 56 * k, StarPickup.GOLD)
	stars.add_child(_star_icon)
	_stars = Label.new()
	_stars.add_theme_font_size_override("font_size", roundi(50 * k))
	_stars.custom_minimum_size = Vector2(44, 0) * k
	_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stars.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stars.text = "0"
	stars.add_child(_stars)

	# Position, bottom right.
	_place_badge = _panel("Place")
	_place_badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_place_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_place_badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_place_badge.offset_right = -margin
	_place_badge.offset_bottom = -margin
	var place_row := HBoxContainer.new()
	place_row.alignment = BoxContainer.ALIGNMENT_END
	place_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_badge.add_child(place_row)
	_place = Label.new()
	_place.add_theme_font_size_override("font_size", roundi(104 * k))
	_place.add_theme_constant_override("outline_size", roundi(18 * k))
	_place.custom_minimum_size = Vector2(84, 0) * k
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place_row.add_child(_place)
	_of = Label.new()
	_of.add_theme_font_size_override("font_size", roundi(40 * k))
	_of.size_flags_vertical = Control.SIZE_SHRINK_END
	_of.modulate = Color(1, 1, 1, 0.85)
	place_row.add_child(_of)
	_place_badge.visible = false

	# Speed dial, bottom left.
	_speed_panel = _panel("Speed")
	_speed_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_speed_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_speed_panel.offset_left = margin
	_speed_panel.offset_bottom = -margin
	_speedometer = Speedometer.new()
	_speedometer.scale_k = k
	_speed_panel.add_child(_speedometer)

	# Race progress, top centre (placed by _place_progress()).
	_progress = RaceProgress.new()
	_progress.k = k
	_root.add_child(_progress)

	# Wrong-way arrow, centre.
	_wrong_way = Icon.make(&"wrong_way", 200 * k, Color("ffb703"))
	_wrong_way.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_wrong_way.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_wrong_way.grow_vertical = Control.GROW_DIRECTION_BOTH
	_wrong_way.visible = false
	_root.add_child(_wrong_way)

	# Reset hint, bottom centre.
	_reset_hint = _panel("ResetHint")
	_reset_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_reset_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_reset_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_reset_hint.offset_bottom = -margin
	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", roundi(10 * k))
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reset_hint.add_child(hint_row)
	hint_row.add_child(Icon.make(&"reset", 60 * k, Color("ffb703")))
	_reset_key = Label.new()
	_reset_key.add_theme_font_size_override("font_size", roundi(44 * k))
	_reset_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_row.add_child(_reset_key)
	_reset_hint.visible = false

	# Banner (final lap flag, finish medal), upper centre.
	_banner = VBoxContainer.new()
	_banner.name = "Banner"
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = roundi(60 * k)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_root.add_child(_banner)
	_banner_icon = Icon.make(&"flag", 140 * k)
	_banner_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_banner.add_child(_banner_icon)
	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", roundi(UiTheme.BIG_FONT_SIZE * k))
	_banner.add_child(_banner_label)
	_apply_tint()


## Show `racer`'s standing in `race`.
func watch(race: RaceManager, racer: Racer) -> void:
	_race = race
	_racer = racer
	_speedometer.car = racer.car
	_slot = racer.player_slot
	_apply_tint()
	racer.car.stars_changed.connect(_on_stars)
	_on_stars(racer.car.stars)
	race.lap_started.connect(func(r: Racer, lap: int) -> void:
		if r == _racer and lap > 1:
			HudPop.pop(_progress, 0.12, 0.3))
	race.final_lap.connect(func(r: Racer) -> void:
		if r == _racer:
			_show_banner(&"flag", Color.WHITE, ""))
	race.racer_finished.connect(func(r: Racer) -> void:
		if r == _racer:
			var medal := UiTheme.MEDALS[r.position - 1] if r.position <= 3 else Color.WHITE
			_show_banner(&"trophy" if r.position == 1 else &"medal", medal, str(r.position), 0.0))
	race.wrong_way_changed.connect(func(r: Racer) -> void:
		if r == _racer:
			_set_wrong_way(r.wrong_way))


## Fill the HUD with fixed values, without a race (layout tests and
## screenshots): player `slot`, `laps` laps, `place` of `of`.
func preview(slot: int, laps: int, place: int, of: int, stars: int) -> void:
	_slot = slot
	_apply_tint()
	_set_place(place, of)
	# The player a little behind the middle of the pack, spread over the race.
	var fractions := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in of:
		fractions.append(clampf(float(of - i) / float(of + 1) * 0.9 + 0.05, 0.0, 1.0))
		colors.append(UiTheme.AI_COLORS[i % UiTheme.AI_COLORS.size()])
	var own := clampi(place - 1, 0, of - 1)
	colors[own] = UiTheme.PLAYER_COLORS[slot]
	var humans := PackedInt32Array()
	if of > 1:
		var other := of - 1 if own == 0 else 0
		colors[other] = UiTheme.PLAYER_COLORS[1 - slot]
		humans.append(other)
	_progress.laps = laps
	_progress.set_racers(fractions, colors, own, humans)
	_on_stars(stars)
	_speedometer.preview(0.8, 46)


## True when no pop is running and everything sits at its rest transform.
func is_at_rest() -> bool:
	for c: Control in [_stars_panel, _star_icon, _stars, _progress, _place_badge, _place, _banner_icon]:
		if c.offset_transform_scale != Vector2.ONE or c.offset_transform_position != Vector2.ZERO \
				or c.offset_transform_rotation != 0.0:
			return false
	return true


func _process(_delta: float) -> void:
	_place_progress()
	if _racer == null:
		return
	if _racer.position != _shown_place:
		_set_place(_racer.position, _race.racers.size())
	_update_progress()
	_update_reset_hint(_delta)


func _update_progress() -> void:
	var fractions := PackedFloat32Array()
	var colors := PackedColorArray()
	var humans := PackedInt32Array()
	var own := -1
	for i in _race.racers.size():
		var r := _race.racers[i]
		fractions.append(_race.progress(r))
		colors.append(r.color)
		if r == _racer:
			own = i
		elif r.is_human():
			humans.append(i)
	_progress.laps = _race.laps
	_progress.set_racers(fractions, colors, own, humans)


## Top centre, clear of the star panel (and of the same width on the right,
## so it stays centred) when the strip fits there at a useful width, else
## centred just under the stars. The banner goes below it.
func _place_progress() -> void:
	var k := _k()
	var margin := 18.0 * k
	var gap := 14.0 * k
	var width := _root.size.x
	var want := 520.0 * k
	var least := 220.0 * k
	var left := _stars_panel.position.x + _stars_panel.size.x + gap
	var right := width - left
	var row_h := _stars_panel.size.y
	var h := _progress.custom_minimum_size.y
	var centre := width / 2.0
	var half := minf(want / 2.0, minf(centre - left, right - centre))
	var rect: Rect2
	if half * 2.0 >= least:
		rect = Rect2(centre - half, margin + (row_h - h) / 2.0, half * 2.0, h)
	elif right - left >= least:
		var w := minf(want, right - left)
		rect = Rect2((left + right - w) / 2.0, margin + (row_h - h) / 2.0, w, h)
	else:
		var w := minf(want, width - 2.0 * margin)
		rect = Rect2((width - w) / 2.0, margin + row_h + gap, w, h)
	if _progress.position != rect.position or _progress.size != rect.size:
		_progress.position = rect.position
		_progress.size = rect.size
	_banner.offset_top = maxf(60.0 * k, rect.end.y + gap)


func _set_place(place: int, of: int) -> void:
	var better := _shown_place > 0 and place < _shown_place
	var first := _shown_place == 0
	_shown_place = place
	_place_badge.visible = true
	_place.text = str(place)
	_of.text = "/%d" % of
	var color := UiTheme.MEDALS[place - 1] if place <= 3 else Color.WHITE
	_place.add_theme_color_override("font_color", color)
	if first:
		return
	if better:
		# Moving up: a big happy pop and a little wiggle of the whole badge.
		HudPop.pop(_place, 0.45, 0.35)
		HudPop.wiggle(_place_badge, 0.12)
	else:
		HudPop.pop(_place, 0.15, 0.25)


func _on_stars(count: int) -> void:
	if _racer and _racer.finished:
		return  # the lap of honour doesn't add to the count the results show
	_stars.text = str(count)
	if count > _shown_stars and _shown_stars >= 0:
		HudPop.pop(_stars, 0.5, 0.3)
		HudPop.pop(_star_icon, 0.35, 0.35)
		HudPop.wiggle(_star_icon, 0.25)
	_shown_stars = count


## Seconds off the road, or pushing without moving, before the reset button
## shows. The track's own auto-reset still steps in after a few more.
const RESET_HINT_AFTER := 1.5
## Seconds of the wrong-way arrow before the reset button shows too, since
## reset also turns the car to face forward.
const RESET_HINT_WRONG_WAY := 3.0


func _update_reset_hint(delta: float) -> void:
	var car := _racer.car
	var stalled := car.throttle > 0.3 and absf(car.forward_speed) < 1.0 and not car.frozen
	_stall_time = _stall_time + delta if stalled else 0.0
	var wrong_way_long := _racer.wrong_way \
			and _racer.wrong_time > RaceManager.WRONG_WAY_SECONDS + RESET_HINT_WRONG_WAY
	var want := not _racer.finished and not car.frozen \
			and (car.off_track_time > RESET_HINT_AFTER or _stall_time > RESET_HINT_AFTER
				or wrong_way_long)
	_show_reset_hint(want)


## Show or hide the reset button (layout tests call this directly).
func _show_reset_hint(want: bool) -> void:
	if want == _reset_hint.visible:
		return
	if _reset_tween:
		_reset_tween.kill()
	_reset_hint.visible = want
	if want:
		_reset_key.text = InputRouter.action_label(_slot, "reset")
		_reset_key.visible = _reset_key.text != ""
		HudPop.pop(_reset_hint, 0.25, 0.3)
		# A slow pulse (under one per second), not a flash.
		_reset_hint.modulate.a = 1.0
		_reset_tween = create_tween().set_loops()
		_reset_tween.tween_property(_reset_hint, "modulate:a", 0.55, 0.7)
		_reset_tween.tween_property(_reset_hint, "modulate:a", 1.0, 0.7)


func _set_wrong_way(on: bool) -> void:
	if _wrong_tween:
		_wrong_tween.kill()
	_wrong_way.visible = on
	if on:
		# A slow pulse (under one per second), not a flash.
		_wrong_way.modulate.a = 1.0
		_wrong_tween = create_tween().set_loops()
		_wrong_tween.tween_property(_wrong_way, "modulate:a", 0.45, 0.6)
		_wrong_tween.tween_property(_wrong_way, "modulate:a", 1.0, 0.6)


func _show_banner(kind: StringName, color: Color, text: String, hide_after := 2.0) -> void:
	if _banner_tween:
		_banner_tween.kill()
	_banner_icon.kind = kind
	_banner_icon.color = color
	_banner_label.text = text
	_banner_label.visible = text != ""
	_banner.visible = true
	_banner.modulate.a = 1.0
	HudPop.pop(_banner_icon, 0.4, 0.4)
	if hide_after > 0.0:
		_banner_tween = create_tween()
		_banner_tween.tween_interval(hide_after)
		_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.4)
		_banner_tween.tween_callback(func() -> void: _banner.visible = false)


func _panel(node_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	return panel


## Panel colours: the player's own in split-screen, plain ink solo.
func _apply_tint() -> void:
	if _stars_panel == null:
		return
	var k := _k()
	var tint := UiTheme.player_panel_color(_slot) if compact else UiTheme.PANEL
	for panel: PanelContainer in [_stars_panel, _reset_hint]:
		var style := UiTheme.panel_style(tint, roundi(22 * k), roundi(12 * k))
		style.content_margin_left = roundi(16 * k)
		style.content_margin_right = roundi(18 * k)
		panel.add_theme_stylebox_override("panel", style)
	var dial := UiTheme.panel_style(tint, roundi(28 * k), roundi(8 * k))
	_speed_panel.add_theme_stylebox_override("panel", dial)
	var badge := UiTheme.panel_style(tint, roundi(28 * k), roundi(10 * k))
	badge.content_margin_left = roundi(18 * k)
	badge.content_margin_right = roundi(20 * k)
	_place_badge.add_theme_stylebox_override("panel", badge)
	_progress.tint = tint


func _k() -> float:
	return 0.72 if compact else 1.0


func _apply_region() -> void:
	_root.anchor_left = region.position.x
	_root.anchor_top = region.position.y
	_root.anchor_right = region.end.x
	_root.anchor_bottom = region.end.y
	_root.offset_left = 0
	_root.offset_top = 0
	_root.offset_right = 0
	_root.offset_bottom = 0
