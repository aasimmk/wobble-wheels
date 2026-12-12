extends Node
## The saved star bank (content plan, Part D "Unlocking"): every star the
## players collect in a race is added here when the race ends, and cars with
## a `stars_needed` threshold on their CarDef open once the bank reaches it.
## Tracks are always open, and AI cars race the whole roster regardless.
##
## Split-screen: both players' stars go into this one shared bank. It is one
## household on one computer, so a car one child unlocks is open for both,
## and two children playing together unlock cars twice as fast.
##
## Saved in its own small file (not settings.cfg), so "Reset controls" can
## never touch it; "Reset everything" on the Grown-ups page calls reset().
## The Grown-ups "Unlock all cars" toggle (Settings "game/unlock_all_cars")
## opens every car without changing the bank. Headless runs (the tests) use
## a separate file so a test race never adds to the real bank.

signal changed(total: int)

const DEFAULT_PATH := "user://stars.cfg"
const HEADLESS_PATH := "user://stars_headless.cfg"
## The developer --stars switch plays on this file, never the real bank.
const DEV_PATH := "user://stars_dev.cfg"
## A hand-edited file can't make the bank larger than this.
const MAX_TOTAL := 99999
const UNLOCK_ALL := &"game/unlock_all_cars"
## Bonus stars for each human who crosses the line (review G5), so a child
## who misses the stars still makes progress, plus PODIUM_BONUS for a top-3
## place. A race left early through the pause menu earns none.
const FINISH_BONUS := 3
const PODIUM_BONUS := 1

## Where save() writes and load_file() reads. Tests point it elsewhere.
var path := DEFAULT_PATH
## Stars in the bank.
var total := 0
## Cars opened by stars banked when a race was left early (pause menu Restart
## or Home), waiting for the next finish screen's new-car card. Kept in
## memory only: after a restart of the game they are simply open.
var unshown: Array[CarDef] = []


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		path = HEADLESS_PATH
	load_file()


## True when `def` can be picked: it has no threshold, the bank has reached
## it, or a grown-up turned on "Unlock all cars".
func is_unlocked(def: CarDef) -> bool:
	if def == null:
		return false
	return def.stars_needed <= 0 or total >= def.stars_needed or bool(Settings.get_value(UNLOCK_ALL))


func is_unlocked_id(id: String) -> bool:
	return is_unlocked(Game.car_def(id))


## Ids in Game.CARS that are open now, in menu order.
func unlocked_ids() -> Array[String]:
	var out: Array[String] = []
	for id in Game.CARS:
		if is_unlocked_id(id):
			out.append(id)
	return out


## Add `count` stars, save, and return the cars this opened, in menu order.
func add(count: int) -> Array[CarDef]:
	var before := unlocked_ids()
	var old := total
	total = clampi(total + maxi(count, 0), 0, MAX_TOTAL)
	var opened: Array[CarDef] = []
	if total == old:
		return opened
	for id in unlocked_ids():
		if not before.has(id):
			opened.append(Game.car_def(id))
	save()
	changed.emit(total)
	return opened


## Add every human player's stars from a race (one shared bank). With
## `finished` (the race ran to its end) each human who crossed the line also
## gets their finish_bonus().
func add_race(order: Array[Racer], finished := false) -> Array[CarDef]:
	var count := 0
	for racer in order:
		if racer.is_human() and racer.car:
			count += racer.car.stars
			if finished:
				count += finish_bonus(racer)
	return add(count)


## Bonus stars `racer` earns for finishing: FINISH_BONUS, plus PODIUM_BONUS
## in the top three. None for an AI car or one that didn't cross the line.
static func finish_bonus(racer: Racer) -> int:
	if not racer.is_human() or not racer.finished:
		return 0
	return FINISH_BONUS + (PODIUM_BONUS if racer.position >= 1 and racer.position <= 3 else 0)


## The cars waiting for a new-car card, in menu order; empties the list.
func take_unshown() -> Array[CarDef]:
	var out := unshown
	unshown = []
	return out


## Empty the bank ("Reset everything").
func reset() -> void:
	total = 0
	unshown = []
	save()
	changed.emit(total)


## Set the bank without saving it (tests and the developer --stars switch,
## which first points `path` at DEV_PATH so a race never touches the real
## bank).
func set_unsaved(value: int) -> void:
	total = clampi(value, 0, MAX_TOTAL)
	changed.emit(total)


func save() -> Error:
	var file := ConfigFile.new()
	file.set_value("bank", "stars", total)
	return file.save(path)


## Read `path`; a missing, broken or nonsense file means an empty bank.
func load_file() -> void:
	total = 0
	var file := ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) == OK:
		var value: Variant = file.get_value("bank", "stars", 0)
		if value is int or value is float:
			total = clampi(int(value), 0, MAX_TOTAL)
	changed.emit(total)
