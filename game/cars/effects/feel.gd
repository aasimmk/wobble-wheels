class_name Feel
extends RefCounted
## Shared game-feel knobs (visual polish plan, phase V4). Static, so every
## effect reads the same values without an autoload:
##   effects_scale  0..1 quality knob for particle counts and screen effects.
##                  0 turns them off. The quality presets (step 14) set it
##                  with set_effects_scale().
##   calm           the Calm screen setting: shake amplitude and flash
##                  strength are halved, and so is the number of flashes.
##   flashes        every full-screen flash asks request_flash() first, so no
##                  more than MAX_FLASHES_PER_SECOND ever show in any second
##                  (WCAG 2.3.1; the project rule is three per second).

const MAX_FLASHES_PER_SECOND := 3
## With Calm screen on: half of three, rounded down.
const CALM_FLASHES_PER_SECOND := 1
const FLASH_WINDOW_MSEC := 1000
## Group of nodes that re-read effects_scale when it changes.
const GROUP := &"feel_effects"

## 0..1: particle counts and screen effects scale with it.
static var effects_scale := 1.0
## Start times (msec) of the flashes shown in the last FLASH_WINDOW_MSEC.
static var _flash_times: Array[int] = []


## Set the quality knob and tell every effect in the tree to apply it.
static func set_effects_scale(value: float, tree: SceneTree = null) -> void:
	effects_scale = clampf(value, 0.0, 1.0)
	if tree:
		tree.call_group(GROUP, &"apply_effects_scale")


## True when the Calm screen setting is on.
static func is_calm() -> bool:
	return bool(Settings.get_value(&"game/calm_screen"))


## Multiplier for shake amplitude and flash strength: 0.5 when calm.
static func calm_factor() -> float:
	return 0.5 if is_calm() else 1.0


## Ask to show a full-screen flash of `strength` (0..1). Returns the strength
## to show it at (halved when calm), or 0 when it would break the flash rate
## limit, in which case the caller must not flash. `now_msec` is for tests.
static func request_flash(strength: float, now_msec: int = -1) -> float:
	var now := Time.get_ticks_msec() if now_msec < 0 else now_msec
	while not _flash_times.is_empty() and now - _flash_times[0] >= FLASH_WINDOW_MSEC:
		_flash_times.pop_front()
	var limit := CALM_FLASHES_PER_SECOND if is_calm() else MAX_FLASHES_PER_SECOND
	if _flash_times.size() >= limit or strength <= 0.0:
		return 0.0
	_flash_times.append(now)
	return clampf(strength, 0.0, 1.0) * calm_factor()


## Forget past flashes (tests).
static func reset_flashes() -> void:
	_flash_times.clear()


## `base` particles scaled by effects_scale; 0 means the emitter is off.
static func particle_count(base: int) -> int:
	if effects_scale <= 0.0:
		return 0
	return maxi(1, roundi(base * effects_scale))
