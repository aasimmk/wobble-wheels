class_name WeatherDef
extends Resource
## Rain or snow falling in a world (weather and laps plan, A1). A WorldTheme
## points at one with `weather`; empty means a clear sky. Weather is scenery:
## nothing here touches grip, speed or the AI.
##
## Which weather a race shows: active() below. The Race page's Weather
## setting picks Off, Surprise or Always (Mode). Under Surprise each world
## rolls whether it has its weather, once per world until the menu next
## opens (reroll()), so a tile's sign, the view behind the menu and the race
## all show the same. --weather=clear|rain|snow forces one for stills and
## tests.

enum Kind { RAIN, SNOW }
## The game/weather setting.
enum Mode { OFF, SURPRISE, ALWAYS }

const RAIN_PATH := "res://game/tracks/weather/rain.tres"
const SNOW_PATH := "res://game/tracks/weather/snow.tres"
## Fog never begins nearer than this, so the next corner, ramp and star stay
## in view (plan, Part C).
const MIN_FOG_BEGIN := 40.0

## Surprise rolls, by world: true where the world has its weather this time.
static var _rolls: Dictionary[String, bool] = {}

@export var kind := Kind.RAIN

@export_group("Falling")
## Particles per player view at the High preset.
@export var amount := 2400
## Metres a second straight down, before wind.
@export var fall_speed := 14.0
## World-space drift, metres a second, so the slant stays the same whichever
## way the car faces.
@export var wind := Vector3(1.5, 0.0, 0.5)
## Side-to-side wobble of each flake, metres (snow).
@export var sway := 0.0
## Width and length of a streak, or a flake's diameter in both, metres.
@export var size := Vector2(0.045, 0.8)
@export var color := Color(0.86, 0.9, 0.97, 0.6)
## A snowflake's soft rim. White (the default) leaves the flake plain; a
## blue-grey rim keeps white flakes visible over a white floor (Frost Dome).
@export var rim_color := Color(1, 1, 1)
## Seconds a particle lives. 0: just long enough to fall through the whole
## box (rain). Slow snow lives shorter and fades in and out, so the box keeps
## refilling round a moving car instead of leaving its flakes behind.
@export var life := 0.0

@export_group("Ground")
## 0..1: darkens the road and adds sheen and ripple rings.
@export_range(0.0, 1.0) var road_wetness := 0.7
## 0..1: snow dusting on the verges (where the ground is not snow already).
@export_range(0.0, 1.0) var verge_snow := 0.0

@export_group("Sky")
## Added to the theme's cloud cover, capped at 1.
@export_range(0.0, 1.0) var cloud_add := 0.3
## Multiplies the sun's energy.
@export_range(0.0, 1.0) var sun_scale := 0.6
## Multiplies the theme's fog begin distance (never below MIN_FOG_BEGIN).
@export_range(0.1, 1.0) var fog_begin_scale := 0.8
## 0..1: moves the theme's fog colour toward white (snow).
@export_range(0.0, 1.0) var fog_whiten := 0.0

@export_group("Sound")
## Looping sound played on top of the world's own ambience. Empty: none.
@export_file("*.wav", "*.ogg") var loop := ""
@export var loop_volume_db := -16.0


## The weather a race on a track with `theme` shows: the --weather dev flag
## if given, else the theme's own weather while the Grown-ups setting is on.
static func active(theme: WorldTheme) -> WeatherDef:
	var forced: String = DevTools.args.get("weather", "")
	match forced:
		"clear":
			return null
		"rain":
			return load(RAIN_PATH) as WeatherDef
		"snow":
			return load(SNOW_PATH) as WeatherDef if ResourceLoader.exists(SNOW_PATH) else null
	return for_theme(theme)


## The weather `theme`'s world has now under the setting, ignoring the
## --weather flag: none when Off, its own weather when Always, and under
## Surprise its own weather if this world's roll came up.
static func for_theme(theme: WorldTheme) -> WeatherDef:
	if theme == null or theme.weather == null:
		return null
	match mode():
		Mode.OFF:
			return null
		Mode.ALWAYS:
			return theme.weather
	return theme.weather if rolled(theme) else null


## The game/weather setting as a Mode.
static func mode() -> Mode:
	return clampi(int(Settings.get_value(&"game/weather")), Mode.OFF, Mode.ALWAYS) as Mode


## Whether `theme`'s world has its weather under Surprise, rolled the first
## time it is asked for and kept until reroll(). Screenshot runs always come
## up with weather, so stills match run to run (plan, F7).
static func rolled(theme: WorldTheme) -> bool:
	var key := theme.resource_path if theme.resource_path != "" else theme.display_name
	if not _rolls.has(key):
		var chance: float = Settings.DEFAULTS.weather_chance
		_rolls[key] = DevTools.args.has("screenshot") or randf() < chance
	return _rolls[key]


## Forget every Surprise roll. The menu calls it when it opens, so each trip
## back to the menu brings new weather; restarting a race keeps the old one.
static func reroll() -> void:
	_rolls.clear()


## The fog begin distance under this weather for a theme whose own is
## `theme_begin`: brought in by fog_begin_scale, but never nearer than
## MIN_FOG_BEGIN (or the theme's own, if that is nearer still).
func fog_begin(theme_begin: float) -> float:
	return maxf(theme_begin * fog_begin_scale, minf(theme_begin, MIN_FOG_BEGIN))


## Whether the sky changes apply: off for a theme whose own look already
## carries its weather (London's grey sky) or that has no sky to change (an
## indoor arena).
static func changes_sky(theme: WorldTheme) -> bool:
	return theme == null or not theme.weather_in_theme


## Whether the weather's own loop plays: off where the sky stays as it is,
## and where the world's ambience already sounds like it (Arctic's wind).
func plays_loop(theme: WorldTheme) -> bool:
	return loop != "" and changes_sky(theme) and not (theme != null and theme.weather_loop_in_theme)
