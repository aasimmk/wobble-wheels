class_name CarStats
extends Resource
## Every handling number for one car. Tune these after playtests instead of
## editing car.gd. Speeds are in metres per second (1 m/s = 3.6 km/h).

@export_group("Speed")
## Top speed with the accelerator fully pressed.
@export var max_speed := 16.0
## How quickly the car reaches top speed.
@export var acceleration := 14.0
## Deceleration while braking and still rolling forward.
@export var brake_deceleration := 28.0
## Top speed in reverse.
@export var reverse_max_speed := 6.0
## Seconds the car waits at a standstill, brake held, before reversing.
@export var reverse_delay := 0.4
## Slow-down when no pedal is pressed.
@export var coast_deceleration := 4.0

@export_group("Steering")
## Turn rate (degrees per second) when nearly stopped.
@export var steer_rate_slow := 150.0
## Turn rate at top speed. Lower than slow so fast cars are harder to spin.
@export var steer_rate_fast := 75.0
## How quickly the wheels follow the stick or keys. Lower is smoother.
@export var steer_response := 6.0
## Below this speed steering fades out, so a parked car cannot spin on the spot.
@export var full_steer_speed := 3.0

@export_group("Grip")
## How fast sideways sliding is cancelled. Higher is grippier.
@export var grip := 10.0
## Grip while drifting (fast and steering hard).
@export var drift_grip := 3.5
## Fraction of top speed above which a hard turn starts a drift.
@export var drift_threshold := 0.8

@export_group("Assists")
## How strongly the car turns toward the road direction when the player is
## not steering (radians per second). Needs a track to supply the direction.
@export var road_align := 0.6
## Gravity multiplier. Above 1 makes jumps land sooner.
@export var gravity_scale := 2.0

@export_group("Track")
## Top speed on grass or sand, as a fraction of max_speed.
@export var off_track_speed := 0.55
## Share of a rough surface's slowdown (mud, sand: SurfaceDef.rough) the car
## ignores, 0..1. An off-road car at 0.5 loses half as much speed and grip.
@export_range(0.0, 1.0) var rough_ground := 0.0
## Deceleration down to the off-track top speed, and coasting multiplier.
@export var off_track_drag := 12.0
## How fast the nose turns to run along a wall it hits (radians per second).
@export var wall_deflect := 5.0
## Fraction of speed lost per second while scraping along a wall.
@export var wall_drag := 0.35

@export_group("Body")
## Body roll in turns, in degrees at top speed.
@export var body_roll := 6.0
## Body pitch under acceleration and braking, in degrees.
@export var body_pitch := 3.0
