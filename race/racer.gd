class_name Racer
extends RefCounted
## One car in a race and its standing: laps, gates passed, place.
## Owned by RaceManager; the HUD and finish screen read it.

var car: Car
## Player slot (0 or 1) for a human; -1 for an AI car.
var player_slot := -1
var color := Color.WHITE
## Lap in progress: 0 on the grid, 1 after crossing the start line, and
## laps + 1 once finished.
var lap := 0
## The gate this racer must pass next.
var next_gate := 0
## Every gate passed in order since the start, the start line included.
var gates_passed := 0
var finished := false
## Seconds from GO to the finish line.
var finish_time := 0.0
## 1-based position, updated every tick (finish order once finished).
var position := 1
## True while the car has been driving against the racing direction for a
## moment; the HUD shows a turn-around arrow.
var wrong_way := false

## Metres still to drive to the next gate, for ranking between gates.
var to_go := 0.0
var last_pos := Vector3.ZERO
var wrong_time := 0.0


func _init(p_car: Car, p_slot: int, p_color: Color) -> void:
	car = p_car
	player_slot = p_slot
	color = p_color


func is_human() -> bool:
	return player_slot >= 0


## Lap to show on the HUD: 1..laps.
func shown_lap(laps: int) -> int:
	return clampi(lap, 1, laps)
