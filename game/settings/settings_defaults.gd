class_name SettingsDefaults
extends Resource
## Every saved preference's factory value (audio and settings plan, S1), so a
## playtest can change a default in game/settings/defaults.tres without touching
## code. The Settings autoload reads this once at start.

@export_group("Sound")
## 0..1, linear.
@export_range(0.0, 1.0, 0.05) var music_volume := 0.6
@export_range(0.0, 1.0, 0.05) var effects_volume := 0.8
## Silence the game while its window is in the background.
@export var mute_in_background := true

@export_group("Game")
## Allowed lap counts; the Game page shows one choice per entry.
@export var lap_choices: Array[int] = [1, 2, 3, 5]
@export var laps := 3
## 0 slow (snail), 1 normal (car), 2 fast (rocket).
@export_range(0, 2) var opponent_speed := 1
## How fast AI cars may go, per opponent_speed choice, as a multiple of
## their rubber-band limits. Never touches the player's own car.
@export var opponent_speed_scales: Array[float] = [0.85, 1.0, 1.12]
@export_range(0, 5) var ai_count := 4
## 0 slow (snail), 1 normal (car), 2 fast (rocket): how fast every car in the
## race goes, players and computer cars alike. Grown-ups page.
@export_range(0, 2) var race_speed := 1
## Top speed and acceleration of every car, per race_speed choice. Normal is
## the speed the tracks were built and tested at; track_smoke drives every
## jump at Fast too (`-- --race-speed=2`).
@export var race_speed_scales: Array[float] = [0.85, 1.0, 1.2]
## Split-screen halves side by side (true) or top and bottom (false).
@export var split_vertical := false
## Fewer flashes and less shake.
@export var calm_screen := false
## Rain and snow on the worlds that have them (weather and laps plan, A7):
## 0 off (a clear sky everywhere), 1 surprise (each world rolls its weather,
## see weather_chance), 2 always (every race on a world has its weather).
@export_range(0, 2) var weather := 1
## Under Surprise, the chance a world has its rain or snow, rolled once per
## world each time the menu opens, so the tile's sign, the view behind the
## menu and the race all agree.
@export_range(0.0, 1.0, 0.05) var weather_chance := 0.5
## "" until the first-run benchmark (V6) picks one; then low, medium or high.
@export var quality := ""

@export_group("Grown-ups")
## 0 auto (fullscreen in exported builds, windowed in the editor),
## 1 windowed, 2 fullscreen.
@export_range(0, 2) var window_mode := 0
@export var check_updates := true
## Every car open, whatever the star bank holds (the bank is kept).
@export var unlock_all_cars := false
## Split-screen: a player far behind the other gets a small speed lift, and
## the computer cars pace from that player (review G2).
@export var catch_up := true

@export_group("Per player")
## Car accelerates by itself; the player steers and brakes.
@export var easy_drive := false
## 0 low, 1 medium, 2 high: index into game/cars/stats/assist_levels.tres.
@export_range(0, 2) var steering_help := 1
## 0 off, 1 gentle, 2 strong.
@export_range(0, 2) var rumble := 1
## Skin tone of character racers, an index into CharacterModel.SKIN_TONES.
@export_range(0, 4) var skin_tone := 2
## Outfit of character racers, below CharacterModel.OUTFIT_COUNT.
@export_range(0, 1) var outfit := 0
## Motor strength for each rumble choice.
@export var rumble_strengths: Array[float] = [0.0, 0.45, 1.0]

@export_group("Controls")
## Stick deadzone, 0.1..0.4.
@export_range(0.1, 0.4, 0.01) var deadzone := 0.2
