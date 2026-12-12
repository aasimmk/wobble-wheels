class_name Quality
## Graphics quality presets (visual polish plan, phase V6). The saved choice
## is the "game/quality" setting: "high", "medium", "low", or "" until the
## first-launch benchmark (QualityBenchmark) has picked one, which counts as
## High meanwhile.
##
##   High    everything on.
##   Medium  SSAO off, sun shadows to 80 m, half the props and particles,
##           grass tufts off, three quarters of the ambient life, 70% of the
##           rain and snow, and tyre spray at half (with the particles).
##   Low     Compatibility renderer, no SSAO, glow or fog, no sun shadows (the
##           cars keep their contact blob shadow), props and particles at a
##           quarter, grass tufts off, no MSAA, half the ambient life and
##           no jet contrails, 40% of the rain and snow with no ripple
##           rings on wet roads and no tyre spray, and an arena's crowd painted flat on its
##           stands instead of built from figures.
##
## The environment, shadows, particles and anti-aliasing change at once;
## props and tufts on the next track load; the renderer on the next launch,
## through the user://render_override.cfg file that project.godot names as
## application/config/project_settings_override.

const LEVELS: Array[String] = ["low", "medium", "high"]
## Assumed before the benchmark has run.
const DEFAULT_LEVEL := "high"
## Nodes TrackEnvironment builds, re-tuned when the preset changes.
const ENVIRONMENT_GROUP := &"quality_environment"
const SUN_GROUP := &"quality_sun"
const RENDER_OVERRIDE := "user://render_override.cfg"
## project.godot's renderer (get_setting() would return the override's).
const DEFAULT_RENDERER := "forward_plus"

const PRESETS: Dictionary[String, Dictionary] = {
	"high": {
		"ssao": true, "glow": true, "fog": true,
		"sun_shadows": true, "shadow_distance": 120.0,
		"props": 1.0, "effects": 1.0, "tufts": true, "life": 1.0, "contrails": true, "crowd": 1.0,
		"weather": 1.0, "ripples": true, "spray": true,
		"msaa": Viewport.MSAA_2X, "renderer": "forward_plus", "fxaa": true,
	},
	"medium": {
		"ssao": false, "glow": true, "fog": true,
		"sun_shadows": true, "shadow_distance": 80.0,
		"props": 0.5, "effects": 0.5, "tufts": false, "life": 0.75, "contrails": true, "crowd": 0.6,
		"weather": 0.7, "ripples": true, "spray": true,
		"msaa": Viewport.MSAA_2X, "renderer": "forward_plus", "fxaa": true,
	},
	"low": {
		"ssao": false, "glow": false, "fog": false,
		"sun_shadows": false, "shadow_distance": 0.0,
		"props": 0.25, "effects": 0.25, "tufts": false, "life": 0.5, "contrails": false, "crowd": 0.0,
		"weather": 0.4, "ripples": false, "spray": false,
		"msaa": Viewport.MSAA_DISABLED, "renderer": "gl_compatibility",
		"fxaa": false,  # Compatibility has no screen-space AA
	},
}

## Set by tests to try a preset without touching the saved settings.
static var forced_level := ""


## The preset in use: forced_level, else the saved one, else High.
static func level() -> String:
	if forced_level in LEVELS:
		return forced_level
	var saved: String = Settings.get_value(&"game/quality")
	return saved if saved in LEVELS else DEFAULT_LEVEL


static func preset() -> Dictionary:
	return PRESETS[level()]


## Share of each PropSet's density that is placed.
static func prop_scale() -> float:
	return preset()["props"]


## Share of each LifeSpec's count that is built (ambient life plan, A5).
## Life costs little and a world without it looks dead, so Low keeps half.
static func life_scale() -> float:
	return preset()["life"]


## Share of an arena's crowd built as waving figures (arena plan, A3). At 0
## (Low) the stands show a flat painted crowd instead.
static func crowd_scale() -> float:
	return preset()["crowd"]


## Share of a WeatherDef's particle count drawn per view (weather and laps
## plan, A6). Calm screen halves it again (WeatherFx.amount_for()).
static func weather_scale() -> float:
	return preset()["weather"]


## Raindrop ripple rings on a wet road: off on Low, which keeps the wet
## darkening and sheen. Read when a track loads.
static func ripples_enabled() -> bool:
	return preset()["ripples"]


## Whether cars throw up a mist of spray on a wet road (weather plan, A6).
static func spray_enabled() -> bool:
	return preset()["spray"]


## Jet contrails (ambient life plan, A4): off on Low.
static func contrails_enabled() -> bool:
	return preset()["contrails"]


static func tufts_enabled() -> bool:
	return preset()["tufts"]


## Tune a track environment and its sun to the preset. TrackEnvironment calls
## this when it builds them; apply() calls it again on a change.
static func apply_environment(env: Environment, sun: DirectionalLight3D) -> void:
	var p := preset()
	if env:
		env.ssao_enabled = p["ssao"]
		env.glow_enabled = p["glow"]
		env.fog_enabled = p["fog"]
	if sun:
		sun.shadow_enabled = p["sun_shadows"]
		if p["sun_shadows"]:
			sun.directional_shadow_max_distance = p["shadow_distance"]


## Apply the preset to everything running now and to the next launch.
static func apply(tree: SceneTree) -> void:
	if tree == null:
		return
	var p := preset()
	Feel.set_effects_scale(p["effects"], tree)
	for node in tree.get_nodes_in_group(ENVIRONMENT_GROUP):
		apply_environment((node as WorldEnvironment).environment, null)
	for node in tree.get_nodes_in_group(SUN_GROUP):
		apply_environment(null, node as DirectionalLight3D)
	var fxaa := Viewport.SCREEN_SPACE_AA_FXAA if p["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	tree.root.msaa_3d = p["msaa"]
	tree.root.screen_space_aa = fxaa
	# Split-screen views copy the root's anti-aliasing when they are made.
	for viewport in tree.root.find_children("*", "SubViewport", true, false):
		(viewport as SubViewport).msaa_3d = p["msaa"]
		(viewport as SubViewport).screen_space_aa = fxaa


## The renderer the preset wants, and the one running now.
static func wanted_renderer() -> String:
	return preset()["renderer"]


static func running_renderer() -> String:
	return RenderingServer.get_current_rendering_method()


## Write (or remove) the override file so the next launch uses the preset's
## renderer. Returns true if that differs from the one running now.
static func write_renderer_override() -> bool:
	var wanted := wanted_renderer()
	if wanted == DEFAULT_RENDERER:
		if FileAccess.file_exists(RENDER_OVERRIDE):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(RENDER_OVERRIDE))
	else:
		var file := ConfigFile.new()
		file.set_value("rendering", "renderer/rendering_method", wanted)
		file.set_value("rendering", "anti_aliasing/quality/screen_space_aa", 0)
		file.save(RENDER_OVERRIDE)
	return wanted != running_renderer()
