class_name WorldTheme
extends Resource
## How one world or city looks, sounds and drives (content plan A1). A Track
## points at one with `theme`; game/tracks/themes/greybox.tres reproduces the
## grey-box look and is used when a track has none.
##
## A track can still override a few look fields with its own exports
## (barrier style and colours, scenery); everything else comes from here.

enum TimeOfDay { DAY, SUNSET, NIGHT }
## NATURE and CITY are circuits; ARENA is a monster truck stadium (arena
## plan, A1), raced by trucks only.
enum Group { NATURE, CITY, ARENA }

@export_group("Sky and light")
## Sky shader for the background. Its colour uniforms below are set on it
## when it has them (top_color, horizon_color, ground_color, sun_tint).
@export var sky_shader: Shader = preload("res://game/tracks/sky.gdshader")
## Extra sky shader uniforms by name (stars, a planet, northern lights), set
## when the sky shader declares them.
@export var sky_params: Dictionary[StringName, Variant] = {}
@export var sky_top_color := Color(0.24, 0.55, 0.96)
@export var sky_horizon_color := Color(0.78, 0.9, 1.0)
@export var sky_ground_color := Color(0.55, 0.68, 0.5)
@export_range(0.0, 1.0) var cloud_cover := 0.45
@export var time_of_day := TimeOfDay.DAY
## Sun tilt below the horizon line (negative points down) and compass turn, degrees.
@export var sun_angle := Vector2(-40.0, 35.0)
@export var sun_color := Color("fff1dc")
@export var sun_energy := 1.4
@export var ambient_color := Color("fff3e3")
@export var ambient_energy := 0.55
## Share of ambient light that comes from the sky instead of ambient_color.
@export_range(0.0, 1.0) var ambient_sky_contribution := 0.3
@export var exposure := 1.25
@export var saturation := 1.15
@export var contrast := 1.05
## Horizon colour, so fogged distance blends into the sky.
@export var fog_color := Color("cfe6fb")
@export var fog_density := 0.6
@export var fog_begin := 60.0
@export var fog_end := 420.0
@export var fog_curve := 1.6

@export_group("Surfaces")
@export var road_color := Color("77736e")
## Shader for the road strip (UV: metres right of the centre line, metres
## along the lap). Empty: game/tracks/materials/asphalt.gdshader with road_color
## and line_color. Arenas use packed dirt (arena plan, A3).
@export var road_shader: Shader
## Uniforms for road_shader, set as given (road_half_width is set for you).
@export var road_params: Dictionary[StringName, Variant] = {}
@export var line_color := Color("f1faee")
## Kerbs on tight corners alternate between these two.
@export var kerb_colors := PackedColorArray([Color(0.75, 0.25, 0.2), Color(0.95, 0.94, 0.9)])
## Shader for the verges and the ground plane (both world-space, so they meet
## without a seam). It needs the uniforms of game/tracks/materials/grass.gdshader
## that Track sets: road_space and road_half_width.
@export var ground_shader: Shader = preload("res://game/tracks/materials/grass.gdshader")
## Extra ground shader uniforms by name (its colours, say, so one shader
## serves jungle floor and meadow, or snow and moon dust), set on the ground
## plane and the verges when the shader declares them.
@export var ground_params: Dictionary[StringName, Variant] = {}
@export var barrier_style := Track.BarrierStyle.STRIPED_BLOCKS
## Blocks alternate between the two; tyre stacks use the second for painted stacks.
@export var barrier_colors := PackedColorArray([Color("f2efe6"), Color("e9874a")])
## Grass tufts and flowers on the verges. Off for city pavements.
@export var verge_plants := true
## Boost pad chevron colours (dark, light). Empty: the usual cyan.
@export var boost_colors := PackedColorArray()
## Coloured sprinkles over the boost pads (Candy Land).
@export var boost_sprinkles := false
## Bubble rings over the boost pads and a few bubbles rising from them (Underwater).
@export var boost_bubbles := false

@export_group("Scenery")
## Props, horizon, landmarks and wildlife beyond the walls.
@export var scenery: Scenery

## The stadium bowl round an arena (arena plan, A3): walls, stands, crowd,
## floodlights, roof and big screen. Empty on circuits.
@export var arena_kit: ArenaKit

@export_group("Handling")
## Multiplies every car's own gravity_scale. Below 1 makes jumps floatier.
@export var gravity_scale := 1.0
## Multiplies every car's top speed and acceleration here, on top of the race
## speed setting, capped at the setting's Fast pace (Car.pace()). The arenas
## raise it: the trucks are tuned a little slower than the starter car.
@export var speed_scale := 1.0
## Top speed on the verge as a fraction of max_speed. Negative: each car's own.
@export var verge_speed := -1.0
## Deceleration down to the verge top speed. Negative: each car's own.
@export var verge_drag := -1.0

@export_group("Audio")
## Theme id for the Music autoload while racing here.
@export var music := &"race"
## Optional looping background sound (waves, birds, traffic). Empty: none.
@export_file("*.wav", "*.ogg") var ambient_loop := ""
## Level of the ambient loop on the Sfx bus, in dB.
@export var ambient_volume_db := -14.0

@export_group("Weather")
## Rain or snow falling here (weather and laps plan). Empty: a clear sky.
## Look and sound only; see WeatherDef.active() for when it shows.
@export var weather: WeatherDef
## True when this theme's own sky and ambience already carry its weather
## (London's grey sky and rainy street), or it has no sky to change (Frost
## Dome, indoors): the weather then adds only the falling rain or snow and
## the wet road, not its sky changes or its loop.
@export var weather_in_theme := false
## True when only the ambience already carries the weather (Arctic's wind):
## the sky still changes, but the weather's loop stays off.
@export var weather_loop_in_theme := false

@export_group("Race")
## Laps added to the player's lap setting here. Every theme leaves it at 0, so
## every race runs the setting (weather and laps plan, Part B); the arenas
## used 1 until Dec 11, 2026.
@export_range(0, 3) var extra_laps := 0

@export_group("Menu")
@export var display_name := "Grey Box"
@export var world_color := Color("8ecae6")
@export var group := Group.NATURE
## Icon kind (see Icon.KINDS) for the menu tile.
@export var tile_icon := &"flag"
## Optional picture for the menu tile; the icon is used when empty.
@export var tile_picture: Texture2D
## An arena's second poster colour (arena plan, A2): the band across its tile.
@export var poster_color := Color(0, 0, 0, 0)
## Where the city's pin sits on the City Tour map, 0..1 across and down a
## flat world map (ignored for nature worlds).
@export var map_position := Vector2(0.5, 0.5)


const DEFAULT_PATH := "res://game/tracks/themes/greybox.tres"


## The default theme, used by tracks that have none.
static func default_theme() -> WorldTheme:
	return load(DEFAULT_PATH) as WorldTheme
