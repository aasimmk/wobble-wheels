extends Node
## Headless checks for the car roster (roadmap step 15, content plan A6, A8
## and A9). Run with:
##   godot --headless --fixed-fps 60 --path . res://tests/roster_smoke.tscn
## Exits 0 on success, 1 on failure.
##
## Every CarDef in Game.CARS loads with a name, an invented maker, stats and
## a model. The model keeps the game/cars/placeholder_model.gd contract (two
## front_wheels, wheel_spinners, nose toward -Z, standing on the ground).
## Stats sit inside the A9 band against the starter car and their sum stays
## near the starter's. No name uses a real car brand. The race spawns the
## chosen car's stats and model.
## Star unlocks (content plan Part D): the "start" cars need no stars, the
## others have rising thresholds starting at 20 and ending by MAX_THRESHOLD;
## the StarBank adds race stars from humans only (both players into one
## bank), opens cars as it passes their thresholds, saves and reloads, and
## "Unlock all cars" opens everything without touching the bank. AI cars
## race any racer of the race's kind, locked or not.
## Racers plan (A1, A3, A4, F1, F7): every kind has a racer; character models
## draw at most CharacterModel.MAX_MESHES mesh instances and MAX_TRIANGLES
## triangles, have no wheels, take a skin tone, and the settings offer one
## skin-tone choice per CharacterModel.SKIN_TONES entry. Every race is one
## kind: for each kind the AI field holds only that kind and shows as many
## of its racers as the AI slots allow. Arena plan: an arena race holds only
## trucks and a circuit race never holds one.
## Racers plan, phase 3: Kite Kid is a flyer on a kite board, smooth and
## forgiving (softer steering, more road-align) and quick to drift (lower
## drift threshold, a drift that keeps more grip), its board level under its
## feet and carving into turns. Every character builds both outfits inside
## the budgets with the same triangle count, and its cheer raises both arms
## and stands it upright. Each kind's victory pose ends at rest within
## VictoryPose.MAX_SECONDS; under Calm screen nothing spins, rolls or
## squashes.

const TIMEOUT_SECONDS := 120.0
const MIN_CHECKS := 12
const STARTER_STATS := "res://game/cars/stats/starter.tres"
const CAR_SCENE := preload("res://game/cars/car.tscn")
## Cars open from the start (content plan Part D, "start").
## The racers of the new kinds (racers plan, Part B) are open from the start
## too, and so are the arena trucks (arena plan, A6).
const START_CARS: Array[String] = ["pip", "kessler_k7", "brenner_r4",
	"boulder", "rumbletum", "gumboot", "tumbledown", "wren", "whirly", "kite_kid", "jet_juno", "zip_zola", "dot_dash"]
const FIRST_THRESHOLD := 20
## Every car opens after a modest amount of play.
const MAX_THRESHOLD := 200
const BANK_TEST_PATH := "user://roster_smoke_stars.cfg"
## A9: allowed range against the starter, as fractions.
const BAND := {
	"max_speed": Vector2(0.90, 1.10),
	"acceleration": Vector2(0.85, 1.15),
	"grip": Vector2(0.85, 1.15),
	"steer_rate_slow": Vector2(0.90, 1.10),
	"steer_rate_fast": Vector2(0.90, 1.10),
}
## How far the sum of a car's percentages may stray from the starter's.
const SUM_SLACK := 15.0
## Real car makers and marques that must never appear in a car's names.
const REAL_BRANDS := [
	"ferrari", "porsche", "lamborghini", "bmw", "mercedes", "benz", "audi", "volkswagen", "vw",
	"toyota", "honda", "nissan", "datsun", "ford", "chevrolet", "chevy", "dodge", "tesla", "bugatti",
	"mclaren", "aston martin", "jaguar", "bentley", "rolls-royce", "rolls royce", "fiat", "renault",
	"peugeot", "citroen", "citroën", "volvo", "mazda", "subaru", "mitsubishi", "hyundai", "kia",
	"jeep", "land rover", "range rover", "lotus", "maserati", "alfa romeo", "pagani", "koenigsegg",
	"lexus", "cadillac", "buick", "opel", "vauxhall", "skoda", "škoda", "suzuki", "rivian", "lucid",
	"polestar", "lancia", "saab", "hummer", "infiniti", "acura", "genesis", "cupra", "dacia",
	"mini cooper", "smart fortwo", "corvette", "mustang", "beetle", "hot wheels", "matchbox",
]

## Racers plan F1: a hovering model's lowest point, floated, at most this high.
const MAX_HOVER_LOWEST := 0.9
const THEMES_DIR := "res://game/tracks/themes/"

var _failures := 0
var _checks := 0
var _world_gravity := -1.0
var _done := false


func _ready() -> void:
	get_tree().create_timer(TIMEOUT_SECONDS).timeout.connect(_on_timeout)
	await get_tree().process_frame
	_expect(not Game.CARS.is_empty(), "Game.CARS lists %d car(s)" % Game.CARS.size())
	var unique := {}
	for id in Game.CARS:
		unique[id] = true
	_expect(unique.size() == Game.CARS.size(), "car ids are unique")
	var default_def := Game.car_def()
	_expect(default_def != null and default_def.id == Game.CARS[0], "the default car is the first in Game.CARS")
	var starter := load(STARTER_STATS) as CarStats
	for id in Game.CARS:
		await _check_car(id, starter)
	_check_kinds_listed()
	await _check_test_kinds(starter)
	await _check_kite_kid(starter)
	await _check_victory_poses()
	await _check_spawn()
	_check_rough_ground(starter)
	_check_thresholds()
	_check_bank()
	_expect(_checks >= MIN_CHECKS + Game.CARS.size() * 6, "reached the end after %d checks" % _checks)
	_done = true
	print("roster_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures else 0)


func _on_timeout() -> void:
	if not _done:
		print("FAIL roster_smoke did not finish within %.0f s" % TIMEOUT_SECONDS)
		get_tree().quit(1)


func _check_car(id: String, starter: CarStats) -> void:
	print("  [%s]" % id)
	var def := Game.car_def(id)
	_expect(def != null, "%s: game/cars/roster/%s.tres loads as a CarDef" % [id, id])
	if def == null:
		return
	_expect(def.id == id and def.display_name != "" and def.maker != "" and def.car_class != "",
		"%s: id matches, has a name, maker and class (%s by %s)" % [id, def.display_name, def.maker])
	_expect(def.stats != null and (def.model_scene != null or def.model_script != null), "%s: has stats and a model" % id)
	_expect(Icon.KINDS.has(def.tile_icon), "%s: menu tile icon '%s' exists" % [id, def.tile_icon])

	var brand := _real_brand([def.id, def.display_name, def.maker, def.car_class])
	_expect(brand == "", "%s: no real brand name%s" % [id, "" if brand == "" else " (found '%s')" % brand])

	if def.stats:
		var sum := 0.0
		var out: Array[String] = []
		for key: String in BAND:
			var ratio: float = float(def.stats.get(key)) / float(starter.get(key))
			sum += ratio * 100.0
			var band: Vector2 = BAND[key]
			if ratio < band.x - 0.0001 or ratio > band.y + 0.0001:
				out.append("%s %.0f%%" % [key, ratio * 100.0])
		_expect(out.is_empty(), "%s: stats inside the A9 band%s" % [id, "" if out.is_empty() else ": " + ", ".join(out)])
		var starter_sum := 100.0 * BAND.size()
		_expect(absf(sum - starter_sum) <= SUM_SLACK, "%s: percentages sum to %.0f (starter %.0f)" % [id, sum, starter_sum])
		_check_kind(def, starter)

	await _check_model(def)


## The placeholder_model.gd contract, checked on a fresh model in the tree.
func _check_model(def: CarDef) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var model := def.make_model()
	_expect(model != null, "%s: the model builds" % def.id)
	if model == null:
		holder.queue_free()
		return
	holder.add_child(model)
	await get_tree().process_frame
	var has_arrays := "front_wheels" in model and "wheel_spinners" in model
	_expect(has_arrays, "%s: model exposes front_wheels and wheel_spinners" % def.id)
	var wheeled := RacerKind.has_wheels(def.get_kind())
	if has_arrays and not wheeled:
		# Racers plan A3, F1: a hovering model may leave both arrays empty, but
		# floated at its hover height it must still reach down past 0.9 m, so it
		# visibly touches the 1.2 m walls and 1.0 m posts it bounces off.
		var lowest_point := _lowest_point(model)
		_expect(lowest_point + def.get_hover_height() <= MAX_HOVER_LOWEST,
			"%s: hovering, its lowest point sits %.2f m up (at most %.1f)" % [def.id, lowest_point + def.get_hover_height(), MAX_HOVER_LOWEST])
		_expect(lowest_point >= -0.01, "%s: the model stands on or above its origin (%.2f m)" % [def.id, lowest_point])
		_expect("effect_anchor" in model, "%s: a hovering model names its effect_anchor" % def.id)
	if model is CharacterModel:
		var character := model as CharacterModel
		_expect(character.front_wheels.is_empty() and character.wheel_spinners.is_empty(), "%s: a character has no wheels" % def.id)
		_expect(character.get_mesh_count() <= CharacterModel.MAX_MESHES
				and model.find_children("*", "MeshInstance3D", true, false).size() <= CharacterModel.MAX_MESHES,
			"%s: %d mesh instances (at most %d)" % [def.id, character.get_mesh_count(), CharacterModel.MAX_MESHES])
		_expect(character.get_triangle_count() <= CharacterModel.MAX_TRIANGLES,
			"%s: %d triangles (at most %d)" % [def.id, character.get_triangle_count(), CharacterModel.MAX_TRIANGLES])
		_expect(model.has_method("set_skin") and model.has_method("drive") and model.has_method("set_boosting"),
			"%s: takes a skin tone and the drive/boost calls" % def.id)
		await _check_outfits(def, character)
	if has_arrays and wheeled:
		var front: Array = model.get("front_wheels")
		var spinners: Array = model.get("wheel_spinners")
		_expect(front.size() == 2 and spinners.size() >= 4, "%s: 2 steering wheels, %d spinning" % [def.id, spinners.size()])
		var front_z := 0.0
		for wheel: Node3D in front:
			front_z += wheel.global_position.z / front.size()
		var all_z := 0.0
		var lowest := INF
		for spinner: Node3D in spinners:
			all_z += spinner.global_position.z / spinners.size()
			lowest = minf(lowest, spinner.global_position.y)
		_expect(front_z < all_z - 0.2, "%s: nose faces -Z (front wheels at z %.2f, wheel centre %.2f)" % [def.id, front_z, all_z])
		_expect(lowest > 0.1 and lowest < 0.8, "%s: wheels stand on the ground at the origin (axle %.2f m up)" % [def.id, lowest])
	_expect(model.has_method("set_paint"), "%s: model can be painted" % def.id)
	holder.queue_free()
	await get_tree().process_frame


## Racers plan A1, A2, F3: the kind is known, its look stays within the caps,
## and its gravity sits in the kind's band against the starter, never below
## MIN_EFFECTIVE_GRAVITY on the floatiest world.
func _check_kind(def: CarDef, starter: CarStats) -> void:
	var kind := def.get_kind()
	_expect(RacerKind.is_kind(StringName(def.kind)), "%s: kind '%s' is a racer kind" % [def.id, def.kind])
	_expect(def.get_hover_height() <= RacerKind.MAX_HOVER_HEIGHT and def.get_camera_lift() <= RacerKind.MAX_CAMERA_LIFT,
		"%s: hovers %.2f m, camera lift %.2f m, within the caps" % [def.id, def.get_hover_height(), def.get_camera_lift()])
	_expect((def.get_hover_height() > 0.0) == RacerKind.hovers(kind), "%s: hovers only if its kind does" % def.id)
	var gravity := def.stats.gravity_scale / starter.gravity_scale
	var lo: float = RacerKind.MIN_GRAVITY[kind]
	var hi: float = RacerKind.MAX_GRAVITY[kind]
	_expect(gravity >= lo - 0.0001 and gravity <= hi + 0.0001,
		"%s: gravity %.0f%% of the starter's (%s band %.0f..%.0f%%)" % [def.id, gravity * 100.0, kind, lo * 100.0, hi * 100.0])
	var effective := def.stats.gravity_scale * _lowest_world_gravity()
	_expect(effective >= RacerKind.MIN_EFFECTIVE_GRAVITY - 0.0001,
		"%s: gravity on the floatiest world is %.2f (at least %.1f)" % [def.id, effective, RacerKind.MIN_EFFECTIVE_GRAVITY])


## Every kind is listed once per racer; a kind with none waits for its phase.
func _check_kinds_listed() -> void:
	print("  [kinds]")
	var counts := {}
	for id in Game.CARS:
		var kind := Game.car_def(id).get_kind()
		counts[kind] = int(counts.get(kind, 0)) + 1
	_expect(int(counts.get(RacerKind.CAR, 0)) > 0, "the roster has %d car(s)" % int(counts.get(RacerKind.CAR, 0)))
	for kind in RacerKind.ALL:
		var row: Dictionary = RacerKind.DEFAULTS[kind]
		_expect(float(row["hover_height"]) <= RacerKind.MAX_HOVER_HEIGHT and float(row["camera_lift"]) <= RacerKind.MAX_CAMERA_LIFT,
			"%s defaults stay within the hover and camera caps" % kind)
		_expect(int(counts.get(kind, 0)) > 0, "the roster has %d %s racer(s)" % [int(counts.get(kind, 0)), kind])
	_expect(Settings.SKIN_TONE_COUNT == CharacterModel.SKIN_TONES.size(),
		"settings offer %d skin tones, the characters %d" % [Settings.SKIN_TONE_COUNT, CharacterModel.SKIN_TONES.size()])
	# One kind per race: the AI field is the race's kind only, and a kind
	# with fewer racers than AI slots repeats them without two racers on the
	# grid looking the same.
	var kind_before := Game.race_kind
	var track_before := Game.track_id
	var arena := ""
	for id in Game.TRACKS:
		if Game.is_arena(id):
			arena = id
			break
	for kind in RacerKind.ALL:
		Game.race_kind = kind
		# Trucks race only in arenas (arena plan): their race is on one.
		Game.track_id = arena if kind == RacerKind.TRUCK else Game.TRACKS[0]
		var field := Game.ai_field(Game.MAX_AI)
		var same_kind := field.all(func(look: Dictionary) -> bool: return (look.def as CarDef).get_kind() == kind)
		_expect(field.size() == Game.MAX_AI and same_kind, "%s race: all %d AI racers are %s racers" % [kind, field.size(), kind])
		var racers := {}
		for look in field:
			racers[(look.def as CarDef).id] = true
		_expect(racers.size() == mini(Game.MAX_AI, Game.racers_of(kind).size()),
			"%s race: the AI field shows %d different %s racers" % [kind, racers.size(), kind])
	# Arena plan (A9): an arena race is all trucks whatever kind was picked
	# before, players included; a circuit race never holds a truck.
	_expect(arena != "", "there is an arena in Game.TRACKS")
	for kind in RacerKind.ALL:
		Game.race_kind = kind
		Game.track_id = arena
		var in_arena := Game.ai_field(Game.MAX_AI).all(func(look: Dictionary) -> bool: return (look.def as CarDef).get_kind() == RacerKind.TRUCK)
		_expect(in_arena and Game.player_car_def(0).get_kind() == RacerKind.TRUCK and Game.field_kind() == RacerKind.TRUCK,
			"arena race after a %s pick: players and AI are all trucks" % kind)
		Game.track_id = Game.TRACKS[0]
		var on_circuit := Game.ai_field(Game.MAX_AI).all(func(look: Dictionary) -> bool: return (look.def as CarDef).get_kind() != RacerKind.TRUCK)
		_expect(on_circuit and Game.player_car_def(0).get_kind() != RacerKind.TRUCK,
			"circuit race after a %s pick: no truck on the grid" % kind)
	Game.race_kind = kind_before
	Game.track_id = track_before


## Test-only racers of the new kinds (no menu racer exists before phase 1),
## at the edges of their gravity bands, run through the same checks.
func _check_test_kinds(starter: CarStats) -> void:
	print("  [test kinds]")
	for row: Array in [["test_flyer", "flyer", 0.85], ["test_jetpack", "jetpack", 0.85], ["test_truck", "truck", 1.1]]:
		var def := CarDef.new()
		def.id = row[0]
		def.kind = row[1]
		def.stats = starter.duplicate() as CarStats
		def.stats.gravity_scale = starter.gravity_scale * float(row[2])
		def.model_script = load("res://game/cars/placeholder_model.gd")
		_check_kind(def, starter)
		await _check_model(def)


## Phase 3: outfit 1 rebuilds inside the budgets with the same triangles
## (colour only), still stands above its origin, and outfit 0 comes back.
## The cheer stands the body upright with both arms up in a V.
func _check_outfits(def: CarDef, character: CharacterModel) -> void:
	var triangles := character.get_triangle_count()
	character.set_outfit(1)
	await get_tree().process_frame
	var meshes := character.find_children("*", "MeshInstance3D", true, false).size()
	_expect(character.outfit == 1 and character.get_triangle_count() == triangles and meshes <= CharacterModel.MAX_MESHES,
		"%s: the alternate outfit builds with %d triangles, %d mesh instances" % [def.id, character.get_triangle_count(), meshes])
	var lowest := _lowest_point(character)
	_expect(lowest >= -0.01 and lowest + def.get_hover_height() <= MAX_HOVER_LOWEST,
		"%s: in the alternate outfit it still floats %.2f m up" % [def.id, lowest + def.get_hover_height()])
	character.set_cheer(1.0)
	var pose := character.find_child("Pose", true, false) as Node3D
	var arm_l := character.find_child("ArmL", true, false) as Node3D
	var arm_r := character.find_child("ArmR", true, false) as Node3D
	var upright := pose != null and rad_to_deg(absf(pose.rotation.x)) <= CharacterModel.CHEER_LEAN + 0.1
	var arms_up := arm_l != null and arm_r != null and rad_to_deg(arm_r.rotation.z) > 120.0 and rad_to_deg(arm_l.rotation.z) < -120.0
	_expect(upright and arms_up, "%s: the cheer stands it upright with both arms up in a V" % def.id)
	character.set_cheer(0.0)
	character.set_outfit(0)
	await get_tree().process_frame
	_expect(character.outfit == 0 and character.get_triangle_count() == triangles, "%s: back in its own outfit" % def.id)


## Kite Kid (racers plan, Part B): a flyer, smooth and forgiving, drifts
## easily; the kite stays level under the feet and carves into turns.
func _check_kite_kid(starter: CarStats) -> void:
	print("  [kite kid]")
	var def := Game.car_def("kite_kid")
	_expect(def != null and def.get_kind() == RacerKind.FLYER and Game.CARS.has("kite_kid"), "Kite Kid is a flyer on the menus")
	if def == null:
		return
	var st := def.stats
	_expect(st.drift_threshold < starter.drift_threshold and st.drift_grip > starter.drift_grip,
		"Kite Kid drifts sooner (%.2f of top speed, starter %.2f) and holds the slide (grip %.1f, starter %.1f)" % [
			st.drift_threshold, starter.drift_threshold, st.drift_grip, starter.drift_grip])
	_expect(st.steer_response < starter.steer_response and st.road_align > starter.road_align,
		"Kite Kid steers smoothly (response %.1f, starter %.1f) and lines up with the road (%.1f, starter %.1f)" % [
			st.steer_response, starter.steer_response, st.road_align, starter.road_align])
	var holder := Node3D.new()
	add_child(holder)
	var model := def.make_model() as KiteKidModel
	holder.add_child(model)
	await get_tree().process_frame
	var pose := model.find_child("Pose", true, false) as Node3D
	var rig := model.find_child("RigPivot", true, false) as Node3D
	_expect(rig != null and is_equal_approx(rig.rotation.x, -pose.rotation.x), "the kite stays level under the feet")
	for i in 60:
		model.drive(1.0 / 60.0, 0.8, 1.0, 1.0, true)
	var carve := rad_to_deg(absf(rig.rotation.z))
	_expect(carve > 5.0 and carve <= KiteKidModel.CARVE + 0.01, "the kite carves %.0f° into a full turn (at most %.0f°)" % [carve, KiteKidModel.CARVE])
	holder.queue_free()
	await get_tree().process_frame


## Each kind's victory pose on a stand, at full motion and under Calm
## screen: it ends at rest inside VictoryPose.MAX_SECONDS, characters keep
## their arms up, and the calm version never spins, rolls or squashes.
func _check_victory_poses() -> void:
	print("  [victory poses]")
	for kind in RacerKind.ALL:
		var def: CarDef = null
		for id in Game.CARS:
			if Game.car_def(id).get_kind() == kind:
				def = Game.car_def(id)
				break
		for calm: bool in [false, true]:
			var table := CarTurntable.new()
			table.custom_minimum_size = Vector2(180, 116)
			table.def = def
			add_child(table)
			await get_tree().process_frame
			var stage := table.get_stage()
			var rest := stage.position
			table.celebrate(calm)
			var turned := 0.0
			var rise := 0.0
			var squash := 1.0
			var frames := 0
			while table.is_posing() and frames < 300:
				await get_tree().process_frame
				frames += 1
				turned = maxf(turned, maxf(absf(stage.rotation.x), maxf(absf(stage.rotation.y), absf(stage.rotation.z))))
				rise = maxf(rise, stage.position.y - rest.y)
				squash = minf(squash, stage.scale.y)
			var seconds := frames / 60.0
			var label := "%s (%s) %s" % [kind, def.id, "calm" if calm else "full"]
			_expect(seconds > 0.3 and seconds <= VictoryPose.MAX_SECONDS + 0.1,
				"%s: the victory pose lasts %.1f s (at most %.1f)" % [label, seconds, VictoryPose.MAX_SECONDS])
			_expect(stage.position.is_equal_approx(rest) and stage.rotation.is_zero_approx() and stage.scale.is_equal_approx(Vector3.ONE),
				"%s: it ends exactly at rest" % label)
			if calm:
				_expect(turned < 0.001 and squash > 0.999 and rise <= VictoryPose.CALM_RISE + 0.001,
					"%s: no spin, roll or squash; it rises %.2f m" % [label, rise])
			else:
				var moved := squash < 0.9 if kind == RacerKind.TRUCK else turned > 3.0
				_expect(moved and rise > 0.2, "%s: it %s and rises %.2f m" % [label, "bounces and squashes" if kind == RacerKind.TRUCK else "turns a full circle", rise])
			var model := table.get_model()
			if model is CharacterModel:
				_expect(is_equal_approx((model as CharacterModel).get_cheer(), 1.0), "%s: arms stay up after the pose" % label)
			table.queue_free()
			await get_tree().process_frame


## Lowest gravity_scale among the worlds of Game.TRACKS' themes.
func _lowest_world_gravity() -> float:
	if _world_gravity < 0.0:
		_world_gravity = 1.0
		for path in DirAccess.get_files_at(THEMES_DIR):
			if path.ends_with(".tres"):
				var theme := load(THEMES_DIR + path) as WorldTheme
				if theme:
					_world_gravity = minf(_world_gravity, theme.gravity_scale)
	return _world_gravity


## Height of the lowest vertex of any mesh under `root`, in root's space.
func _lowest_point(root: Node3D) -> float:
	var lowest := INF
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree() or mesh.name == &"ContactShadow":
			continue
		var box := root.global_transform.affine_inverse() * mesh.global_transform * mesh.mesh.get_aabb()
		lowest = minf(lowest, box.position.y)
	return lowest if lowest != INF else 0.0


## The race scene spawns the chosen car's stats and model, and painting by
## racer colour still wins over the car's default colour.
func _check_spawn() -> void:
	print("  [spawn]")
	var def := Game.car_def()
	Game.track_id = Game.TRACKS[0]
	Game.mode = Game.Mode.FREE_DRIVE
	var main: Node = load(Game.RACE_SCENE).instantiate()
	add_child(main)
	await get_tree().process_frame
	var car: Car = main.car
	_expect(car.stats == def.stats, "free drive: the car drives on the CarDef's stats")
	_expect(def.is_model(car.model), "free drive: the car shows the CarDef's model")
	var model_before := car.model
	car.apply_def(def)
	_expect(car.model == model_before, "applying the same CarDef again keeps the model")
	main.queue_free()
	await get_tree().process_frame
	Game.track_id = ""


## Start cars need nothing; star cars have thresholds that start at 20,
## rise along the carousel order and stay modest.
func _check_thresholds() -> void:
	print("  [thresholds]")
	var last := 0
	var star_cars := 0
	for id in Game.CARS:
		var need := Game.car_def(id).stars_needed
		if START_CARS.has(id):
			_expect(need == 0, "%s is open from the start" % id)
			continue
		star_cars += 1
		_expect(need > last, "%s needs %d stars, more than the car before (%d)" % [id, need, last])
		if star_cars == 1:
			_expect(need == FIRST_THRESHOLD, "the first star car (%s) needs %d stars" % [id, FIRST_THRESHOLD])
		last = need
	_expect(star_cars > 0 and last <= MAX_THRESHOLD, "every car opens by %d stars (last at %d)" % [MAX_THRESHOLD, last])


## The bank: race stars from humans only, unlocking in order, save and
## reload, unlock-all, reset. Uses its own file and puts the bank back.
func _check_bank() -> void:
	print("  [star bank]")
	var real_path := StarBank.path
	var unlock_all_before: bool = Settings.get_value(StarBank.UNLOCK_ALL)
	Settings.set_value(StarBank.UNLOCK_ALL, false)
	StarBank.path = BANK_TEST_PATH
	StarBank.reset()
	var open := StarBank.unlocked_ids()
	_expect(open == START_CARS, "an empty bank opens only the start cars (%s)" % [open])
	var first := ""
	for id in Game.CARS:
		if not START_CARS.has(id):
			first = id
			break
	_expect(StarBank.add(FIRST_THRESHOLD - 1).is_empty(), "%d stars open nothing" % (FIRST_THRESHOLD - 1))
	var opened := StarBank.add(1)
	_expect(opened.size() == 1 and opened[0].id == first, "the %dth star opens %s" % [FIRST_THRESHOLD, first])
	_expect(StarBank.is_unlocked_id(first), "%s can now be picked" % first)

	# A race: P1 and P2 both pay into the one bank; the AI car's stars don't.
	var cars: Array[Car] = []
	var order: Array[Racer] = []
	for i in 3:
		var car: Car = CAR_SCENE.instantiate()
		cars.append(car)
		car.stars = [15, 12, 50][i]
		order.append(Racer.new(car, i if i < 2 else -1, Color.WHITE))
	var before := StarBank.total
	StarBank.add_race(order)
	_expect(StarBank.total == before + 27, "a race adds both players' stars and no AI stars (%d -> %d)" % [before, StarBank.total])
	for car in cars:
		car.free()
	var total := StarBank.total
	StarBank.total = 0
	StarBank.load_file()
	_expect(StarBank.total == total, "the bank reloads from its file (%d)" % StarBank.total)

	Settings.set_value(StarBank.UNLOCK_ALL, true)
	_expect(StarBank.unlocked_ids() == Game.CARS, "Unlock all cars opens every car")
	_expect(StarBank.total == total, "Unlock all cars leaves the bank alone")
	Settings.set_value(StarBank.UNLOCK_ALL, false)
	var last_star_car := ""
	for id in Game.CARS:
		if not START_CARS.has(id):
			last_star_car = id
	_expect(not StarBank.is_unlocked_id(last_star_car), "turning it off locks cars the bank hasn't reached again")
	StarBank.add(MAX_THRESHOLD)
	_expect(StarBank.unlocked_ids() == Game.CARS, "%d stars or more open every car" % MAX_THRESHOLD)

	StarBank.reset()
	StarBank.load_file()
	_expect(StarBank.total == 0 and StarBank.unlocked_ids() == START_CARS, "reset empties the saved bank and locks the star cars")
	var kind_before := Game.race_kind
	Game.race_kind = RacerKind.CAR
	var car_ids := Game.racers_of(RacerKind.CAR)
	var ai_ids := {}
	for i in car_ids.size():
		ai_ids[Game.ai_car_def(i).id] = true
	_expect(ai_ids.size() == car_ids.size(), "AI cars still race every car in a car race, locked cars included")
	Game.race_kind = kind_before

	DirAccess.remove_absolute(ProjectSettings.globalize_path(BANK_TEST_PATH))
	StarBank.path = real_path
	StarBank.load_file()
	Settings.set_value(StarBank.UNLOCK_ALL, unlock_all_before)


## The first real brand found in any of `names` (whole words), or "".
## Mudlark (content plan Part D) loses half the mud and sand slowdown; every
## other car feels it in full, and no car shrugs off ice or other surfaces.
func _check_rough_ground(starter: CarStats) -> void:
	var mudlark := (load("res://game/cars/roster/mudlark.tres") as CarDef).stats
	for id: String in ["mud", "sand"]:
		var surface := load("res://game/tracks/features/surfaces/%s.tres" % id) as SurfaceDef
		var loss := 1.0 - surface.top_speed
		var felt := 1.0 - Car.felt_factor(surface.top_speed, surface, mudlark)
		_expect(surface.rough and absf(felt - loss * 0.5) < 0.001,
			"Mudlark on %s: loses %.0f%% of top speed instead of %.0f%%" % [id, felt * 100.0, loss * 100.0])
		_expect(is_equal_approx(Car.felt_factor(surface.top_speed, surface, starter), surface.top_speed),
			"the starter car feels all of the %s slowdown" % id)
	var ice := load("res://game/tracks/features/surfaces/ice.tres") as SurfaceDef
	_expect(not ice.rough and is_equal_approx(Car.felt_factor(ice.grip, ice, mudlark), ice.grip),
		"Mudlark gets no help on ice")


func _real_brand(names: Array) -> String:
	for raw in names:
		var text := " %s " % String(raw).to_lower()
		for brand: String in REAL_BRANDS:
			var re := RegEx.create_from_string("(^|[^a-z])%s([^a-z]|$)" % brand)
			if re.search(text) != null:
				return brand
	return ""


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1
