class_name AssistSet
extends Resource
## One level of steering help (audio and settings plan, C1). A player's car
## uses these values in place of the matching CarStats ones. Medium matches
## the starter car's own stats, so the default feel is the one the gate
## playtest signed off on.

## How strongly the nose turns toward the road when not steering (rad/s).
@export var road_align := 0.6
## How fast the nose turns to run along a wall it hits (rad/s).
@export var wall_deflect := 5.0
## Multiplier on the steering rates. Below 1 makes small hands' jerky
## stick or key presses turn the car less sharply.
@export var steer_rate_scale := 1.0
