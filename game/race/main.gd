extends Node3D
## The race scene. Loads the track named by Game.track_id (default: the first
## in Game.TRACKS) and, depending on Game.mode:
##   FREE_DRIVE  one car, no countdown, no opponents (tests and dev switches);
##   RACE        players and AI cars on the grid, countdown, laps, results.
## Pick another track from the command line: godot --path . -- --track=test_area
## --pause opens the pause menu after a moment (for screenshots).
## F9 switches to the next track in Game.TRACKS (free drive only).

const CAR_SCENE := preload("res://game/cars/car.tscn")
## Grid slots: the first AI cars take the front row, the players start just
## behind them with open road and cars to chase, and the rest fill in behind.
const FRONT_ROW_AI := 2

var track: Node3D
## The race, or null when free driving.
var race: RaceManager
## Every racer in grid order (race mode only).
var racers: Array[Racer] = []
## Player cars by slot: cars[0] is player 1.
var player_cars: Array[Car] = []

## One chase camera per player, in slot order.
var cameras: Array[ChaseCamera] = []
## Esc, P or Start (or an unplugged pad) opens it.
var pause_menu: PauseMenu
## Soft full-window flash (GO), rate-limited by Feel.
var screen_flash: ScreenFlash
## Confetti and fireworks for players who finish (race mode only).
var celebration: FinishCelebration
## True once this race's stars are in the bank: at the finish, or when a
## player leaves early through the pause menu's Restart or Home (review M1).
var stars_banked := false

@onready var car: Car = $Car
@onready var camera: ChaseCamera = $ChaseCamera


func _ready() -> void:
	var track_id := Game.track_id if Game.track_id != "" else Game.TRACKS[0]
	Game.track_id = track_id
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	InputRouter.pad_lost.connect(_on_pad_lost)
	track = load("res://game/tracks/%s.tscn" % track_id).instantiate()
	add_child(track)
	move_child(track, 0)
	if Game.mode == Game.Mode.RACE and track is Track:
		_setup_race()
	else:
		_setup_free_drive()
	_start_ambient()
	_start_weather()
	if DevTools.args.has("pause"):
		get_tree().create_timer(1.5).timeout.connect(pause_menu.open)


func _setup_free_drive() -> void:
	player_cars = [car]
	car.skin = Game.skin_color(0)
	car.outfit = Game.outfit(0)
	car.apply_def(Game.player_car_def(0))
	if Game.car_colors[0].a > 0.0:
		car.paint = Game.car_colors[0]
	var spawn: Transform3D = track.spawn_transform()
	if DevTools.args.has("at") and track is Track:
		spawn = track.transform_at(track.index_at_distance(float(DevTools.args["at"])),
			float(DevTools.args.get("offset", "0")))
	car.set_spawn(spawn)
	car.respawn(spawn)
	if track.has_method("attach_car"):
		track.attach_car(car)
	Sfx.attach_car(car)
	Sfx.listeners = [car] as Array[Node3D]
	Music.play_theme(race_music())
	car.fx.connect(_on_player_fx.bind(0))
	CarEffects.attach(car)
	_add_speed_lines(car, Rect2(0, 0, 1, 1))


func _setup_race() -> void:
	var t := track as Track
	$StarCounter.queue_free()
	var humans := Game.player_count
	var ai := Game.ai_count
	# Build the grid order: a few AI cars, then the players, then the rest.
	var order: Array[int] = []  # >= 0 player slot, < 0 AI index (-1, -2, ...)
	var front := mini(FRONT_ROW_AI, ai)
	for i in front:
		order.append(-(i + 1))
	for slot in humans:
		order.append(slot)
	for i in range(front, ai):
		order.append(-(i + 1))

	# One racer kind per race; repeats in the AI field each get their own look.
	var field := Game.ai_field(ai)
	var all: Array[Racer] = []
	for grid_slot in order.size():
		var who := order[grid_slot]
		var racer_car: Car
		var color: Color
		if who == 0:
			racer_car = car
			color = UiTheme.PLAYER_COLORS[0]
		elif who > 0:
			racer_car = CAR_SCENE.instantiate()
			racer_car.name = "Car%d" % (who + 1)
			color = UiTheme.PLAYER_COLORS[who]
		else:
			racer_car = CAR_SCENE.instantiate()
			racer_car.name = "AiCar%d" % -who
			color = field[-who - 1].paint
		var def: CarDef = Game.player_car_def(who) if who >= 0 else field[-who - 1].def
		racer_car.paint = color
		if who >= 0 and Game.car_colors[who].a > 0.0:
			racer_car.paint = Game.car_colors[who]
		if who >= 0:
			racer_car.skin = Game.skin_color(who)
			racer_car.outfit = Game.outfit(who)
		else:
			racer_car.skin = field[-who - 1].skin
			racer_car.outfit = field[-who - 1].outfit
		if racer_car != car:
			add_child(racer_car)
		racer_car.apply_def(def)
		if who >= 0:
			racer_car.player_slot = who
			if player_cars.size() <= who:
				player_cars.resize(who + 1)
			player_cars[who] = racer_car
		else:
			var driver := AiDriver.new()
			driver.name = "AiDriver"
			driver.setup(t, 1000 + grid_slot)
			racer_car.add_child(driver)
		var spawn := t.grid_transform(grid_slot)
		racer_car.set_spawn(spawn)
		racer_car.respawn(spawn)
		t.attach_car(racer_car)
		all.append(Racer.new(racer_car, who, color))
	racers = all

	race = RaceManager.new()
	race.name = "RaceManager"
	race.ai_speed = Game.ai_speed
	race.catch_up = Settings.get_value(&"game/catch_up")
	add_child(race)
	race.setup(t, racers, Game.race_laps(t.theme))
	race.racer_finished.connect(_on_racer_finished)
	race.race_finished.connect(_on_race_finished)
	pause_menu.leaving_race.connect(_on_leaving_race)
	t.restore_stars()

	var countdown := CountdownUi.new()
	countdown.name = "Countdown"
	add_child(countdown)
	countdown.watch(race)
	var regions := _build_views()
	pause_menu.regions = regions
	for racer in race.humans():
		var hud := RaceHud.new()
		hud.name = "Hud%d" % (racer.player_slot + 1)
		hud.region = regions[racer.player_slot]
		hud.compact = regions.size() > 1
		add_child(hud)
		hud.watch(race, racer)
		# A floating P1/P2 badge over each player's car (HUD polish V5).
		racer.car.add_child(PlayerMarker.make(racer.car, racer.player_slot))
	if DevTools.args.has("autopilot"):
		for slot in player_cars.size():
			var pilot := AiDriver.new()
			pilot.name = "AiDriver"
			pilot.setup(t, 500 + slot)
			player_cars[slot].add_child(pilot)
	if DevTools.args.has("go"):
		race.start_now()
	for racer in racers:
		Sfx.attach_car(racer.car)
	_setup_effects(regions)
	# Each view hides its own player's near marker and the others' far ones.
	for slot in cameras.size():
		cameras[slot].cull_mask = PlayerMarker.view_mask(slot, cameras[slot].cull_mask)
	Sfx.watch_race(race)
	var gantry := t.get_node_or_null("StartArea") as StartArea
	if gantry:
		race.countdown_tick.connect(gantry.set_lights)
		race.state_changed.connect(func(state: RaceManager.State) -> void:
			if state == RaceManager.State.RACING:
				get_tree().create_timer(2.0).timeout.connect(gantry.set_lights.bind(-1)))
	Music.play_theme(race_music())
	race.state_changed.connect(func(state: RaceManager.State) -> void:
		Music.set_duck(state == RaceManager.State.COUNTDOWN))
	race.final_lap.connect(func(r: Racer) -> void:
		if r.is_human():
			Music.set_final_lap(true))
	var ears: Array[Node3D] = []
	for slot in player_cars.size():
		player_cars[slot].fx.connect(_on_player_fx.bind(slot))
		ears.append(player_cars[slot])
	if ears.is_empty():
		ears.append(camera)
	Sfx.listeners = ears


## Visual polish V4: particles on every car, speed lines in each player's
## view, the GO flash, and confetti, fireworks and the orbit camera at the end.
func _setup_effects(regions: Array[Rect2]) -> void:
	for racer in racers:
		CarEffects.attach(racer.car)
	for slot in player_cars.size():
		_add_speed_lines(player_cars[slot], regions[slot])
	screen_flash = ScreenFlash.new()
	screen_flash.name = "ScreenFlash"
	add_child(screen_flash)
	race.countdown_tick.connect(func(n: int) -> void:
		if n == 0:
			screen_flash.flash(Color("eaffea"), 0.8))
	celebration = FinishCelebration.new()
	celebration.name = "Celebration"
	add_child(celebration)
	race.racer_finished.connect(func(r: Racer) -> void:
		if r.is_human():
			var view: Camera3D = cameras[r.player_slot] if r.player_slot < cameras.size() else null
			celebration.celebrate(r.car, r.position, view))
	race.race_finished.connect(func(_order: Array[Racer]) -> void:
		for view_camera in cameras:
			view_camera.start_orbit())


func _add_speed_lines(for_car: Car, region: Rect2) -> void:
	var lines := SpeedLines.new()
	lines.name = "SpeedLines%d" % (for_car.player_slot + 1)
	lines.car = for_car
	lines.region = region
	add_child(lines)


## Solo: the root viewport's chase camera fills the window. Two players: one
## SubViewport per player in one shared world, top and bottom (or side by
## side), each with its own chase camera. Returns each player's screen region
## (anchors, 0..1) for the HUDs.
func _build_views() -> Array[Rect2]:
	cameras = [camera]
	if player_cars.size() < 2:
		return [Rect2(0, 0, 1, 1)]
	var regions: Array[Rect2] = []
	if Game.split_vertical:
		regions = [Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 1)]
	else:
		regions = [Rect2(0, 0, 1, 0.5), Rect2(0, 0.5, 1, 0.5)]
	var layer := CanvasLayer.new()
	layer.name = "Views"
	layer.layer = 0
	add_child(layer)
	cameras.clear()
	for slot in player_cars.size():
		var container := SubViewportContainer.new()
		container.name = "View%d" % (slot + 1)
		container.stretch = true
		container.anchor_left = regions[slot].position.x
		container.anchor_top = regions[slot].position.y
		container.anchor_right = regions[slot].end.x
		container.anchor_bottom = regions[slot].end.y
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(container)
		var viewport := SubViewport.new()
		viewport.audio_listener_enable_3d = false
		viewport.msaa_3d = get_viewport().msaa_3d
		viewport.screen_space_aa = get_viewport().screen_space_aa
		container.add_child(viewport)
		var view_camera: ChaseCamera
		if slot == 0:
			view_camera = camera
			camera.reparent(viewport, false)
		else:
			view_camera = ChaseCamera.new()
			view_camera.name = "ChaseCamera%d" % (slot + 1)
			view_camera.car = player_cars[slot]
			viewport.add_child(view_camera)
		view_camera.keep_width = not Game.split_vertical
		if view_camera.is_node_ready() and view_camera.keep_width:
			view_camera.keep_aspect = Camera3D.KEEP_WIDTH
		view_camera.make_current()
		cameras.append(view_camera)
	# A thin line between the halves.
	var divider := ColorRect.new()
	divider.color = UiTheme.INK
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Game.split_vertical:
		divider.anchor_left = 0.5
		divider.anchor_right = 0.5
		divider.anchor_bottom = 1.0
		divider.offset_left = -3
		divider.offset_right = 3
	else:
		divider.anchor_top = 0.5
		divider.anchor_bottom = 0.5
		divider.anchor_right = 1.0
		divider.offset_top = -3
		divider.offset_bottom = 3
	layer.add_child(divider)
	return regions


## A player who crosses the line hands the wheel to the AI for a lap of honour.
func _on_racer_finished(racer: Racer) -> void:
	if racer.is_human():
		# The lap of honour drives through the other cars, so it can't bump a
		# child still racing (review M2).
		racer.car.ghost = true
		var driver := AiDriver.new()
		driver.name = "AiDriver"
		driver.setup(track as Track, 77 + racer.player_slot)
		racer.car.add_child(driver)


func _on_race_finished(order: Array[Racer]) -> void:
	# Already left through the pause menu: the stars are banked and the wipe
	# is on its way, so no results (and no counting them twice).
	if stars_banked:
		return
	Music.play_theme(&"results")
	# Every player's stars go into the one shared bank; cars it opens get a
	# celebration on the finish screen.
	# Cars opened by a race left early get their card now, first.
	var opened := StarBank.take_unshown()
	opened.append_array(_bank_stars(order, true))
	# The humans' best finish on this track, kept as a trophy (review G5).
	var new_trophy := Trophies.record_race(Game.track_id, order)
	var screen := FinishScreen.new()
	screen.name = "FinishScreen"
	add_child(screen)
	screen.show_results(order, race, opened, new_trophy)


## Restart or Home from the pause menu mid-race: bank what the players
## collected so far, with no finish screen. A car this opens is open in the
## menu at once and gets its new-car card on the next finish screen.
func _on_leaving_race() -> void:
	if race != null:
		StarBank.unshown.append_array(_bank_stars(race.racers))


## Add the humans' stars to the shared bank once per race; a race run to its
## end (`finished`) adds each finisher's bonus too, one left early doesn't.
func _bank_stars(order: Array[Racer], finished := false) -> Array[CarDef]:
	if stars_banked:
		return []
	stars_banked = true
	return StarBank.add_race(order, finished)


## Rumble a player's pad for bumps, landings and boosts, scaled by how hard.
## Rumble strengths per event: [weak motor, strong motor, seconds].
const RUMBLE := {
	&"land": [0.6, 1.0, 0.2], &"wall_bump": [0.5, 0.8, 0.15], &"car_bump": [0.6, 0.6, 0.15],
	&"boing": [0.4, 0.7, 0.2], &"boost": [0.8, 0.2, 0.3], &"bonus_star": [0.5, 0.3, 0.25],
	&"cobbles": [0.6, 0.2, 0.12], &"crush": [0.5, 0.6, 0.15],
}


func _on_player_fx(id: StringName, strength: float, slot: int) -> void:
	if RUMBLE.has(id) and player_cars[slot].player_slot >= 0:
		var r: Array = RUMBLE[id]
		InputRouter.rumble(slot, r[0] * strength, r[1] * strength, r[2])


func _on_pad_lost(slot: int, _device: String) -> void:
	if _can_pause():
		pause_menu.show_lost_pad(slot)


func _can_pause() -> bool:
	return race == null or race.state != RaceManager.State.FINISHED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not pause_menu.is_open() and _can_pause():
		pause_menu.open(InputRouter.device_for_event(event))
		get_viewport().set_input_as_handled()
		return
	if race == null and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
		Game.track_id = next_track_id()
		get_tree().reload_current_scene()


## The music theme for racing here: the track's WorldTheme picks it.
func race_music() -> StringName:
	if track is Track and (track as Track).theme:
		return (track as Track).theme.music
	return &"race"


## The world's ambience bed (waves, a city street), if its theme has one.
## It sits on the Effects bus under the engines and pauses with the game.
func _start_ambient() -> void:
	if not (track is Track and (track as Track).theme):
		return
	var theme := (track as Track).theme
	# The weather's own loop (rain, a soft snow hush) plays on top of the
	# world's ambience, unless the world already carries it (London's rainy
	# street, Arctic's wind) or is indoors (Frost Dome).
	var weather := WeatherDef.active(theme)
	if weather and weather.plays_loop(theme):
		var loop := AudioStreamPlayer.new()
		loop.name = "WeatherLoop"
		loop.bus = &"Effects"
		loop.stream = load(weather.loop)
		loop.volume_db = weather.loop_volume_db
		add_child(loop)
		loop.play()
	if theme.ambient_loop == "":
		return
	var player := AudioStreamPlayer.new()
	player.name = "Ambient"
	player.bus = &"Effects"
	player.stream = load(theme.ambient_loop)
	player.volume_db = theme.ambient_volume_db
	add_child(player)
	player.play()
	if theme.arena_kit:
		_watch_arena_crowd(player, theme.ambient_volume_db)


## Weather and laps plan, A2: rain or snow for each player's view, on that
## player's own render layer, so a split-screen half never draws the other's.
func _start_weather() -> void:
	if not (track is Track):
		return
	var weather := WeatherDef.active((track as Track).theme)
	if weather == null:
		return
	var views: Array[ChaseCamera] = []
	views.assign(cameras)
	if views.is_empty():
		views.append(camera)
	for slot in views.size():
		add_child(WeatherFx.make(weather, views[slot], slot))
		views[slot].cull_mask = WeatherFx.view_mask(slot, views[slot].cull_mask)
	WeatherFx.shelter(track as Track)
	WeatherFx.sprays = weather.road_wetness > 0.0 and (track as Track).theme.road_shader == null


## Arena plan, A8: the crowd swells for a moment on a big landing or a
## crush, an air horn sounds at GO and the crowd cheers when a player
## finishes. No announcer voice.
func _watch_arena_crowd(crowd: AudioStreamPlayer, level_db: float) -> void:
	var t := track as Track
	var swell := func() -> void:
		var tween := crowd.create_tween()
		tween.tween_property(crowd, "volume_db", level_db + 6.0, 0.15)
		tween.tween_property(crowd, "volume_db", level_db, 1.4)
	t.big_landing.connect(func(_car: Car, _air: float) -> void: swell.call())
	t.crushed.connect(func(_car: Car) -> void: swell.call())
	if race:
		race.countdown_tick.connect(func(n: int) -> void:
			if n == 0:
				Sfx.play(&"air_horn"))
		race.racer_finished.connect(func(r: Racer) -> void:
			if r.is_human():
				Sfx.play(&"cheer")
				swell.call())


## The track after the current one in Game.TRACKS, wrapping round.
func next_track_id() -> String:
	var current := Game.TRACKS.find(Game.track_id)
	return Game.TRACKS[(current + 1) % Game.TRACKS.size()]
