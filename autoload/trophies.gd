extends Node
## The trophy case (review G5): the best finish any human player has had on
## each track, kept as a place (1 gold, 2 silver, 3 bronze). A 4th place or
## worse earns nothing, and a worse finish never replaces a better one. The
## menu tiles show it as a small trophy badge in the medal's colour.
##
## Like StarBank it is saved in its own small file next to the bank (not
## settings.cfg); "Reset everything" on the Grown-ups page calls reset().
## Headless runs (the tests) use a separate file so a test race never fills
## the real case.

signal changed

const DEFAULT_PATH := "user://trophies.cfg"
const HEADLESS_PATH := "user://trophies_headless.cfg"
## The developer --trophies switch plays on this file, never the real case.
const DEV_PATH := "user://trophies_dev.cfg"
## Places that earn a trophy: 1 gold, 2 silver, 3 bronze.
const PODIUM := 3

## Where save() writes and load_file() reads. Tests point it elsewhere.
var path := DEFAULT_PATH
## Best place per track id (1 to PODIUM).
var best: Dictionary[String, int] = {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		path = HEADLESS_PATH
	load_file()


## The best place on `track_id` (1 to 3), or 0 for no trophy yet.
func place(track_id: String) -> int:
	return best.get(track_id, 0)


## The best trophy across `track_ids` (a world's tracks), or 0 for none.
func best_of(track_ids: Array[String]) -> int:
	var out := 0
	for id in track_ids:
		var p := place(id)
		if p > 0 and (out == 0 or p < out):
			out = p
	return out


## Save a finish of `finish_place` on `track_id` if it beats the trophy kept
## there. Returns true for a new best (the finish screen celebrates it).
func record(track_id: String, finish_place: int) -> bool:
	if track_id == "" or finish_place < 1 or finish_place > PODIUM:
		return false
	var old := place(track_id)
	if old != 0 and old <= finish_place:
		return false
	best[track_id] = finish_place
	save()
	changed.emit()
	return true


## Record the best finish of the human players in a finished race. Returns
## the new trophy's place, or 0 when it beat nothing.
func record_race(track_id: String, order: Array[Racer]) -> int:
	var top := 0
	for racer in order:
		if racer.is_human() and racer.finished and (top == 0 or racer.position < top):
			top = racer.position
	return top if record(track_id, top) else 0


## Empty the case ("Reset everything").
func reset() -> void:
	best.clear()
	save()
	changed.emit()


func save() -> Error:
	var file := ConfigFile.new()
	for id in best:
		file.set_value("best", id, best[id])
	return file.save(path)


## Read `path`; a missing or broken file, or a nonsense entry, means no trophy.
func load_file() -> void:
	best.clear()
	var file := ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) == OK and file.has_section("best"):
		for id in file.get_section_keys("best"):
			var value: Variant = file.get_value("best", id, 0)
			if (value is int or value is float) and int(value) >= 1 and int(value) <= PODIUM:
				best[id] = int(value)
	changed.emit()
