class_name RacerKind
extends RefCounted
## The four kinds of racer a child can pick (racers plan, A1): cars, monster
## trucks, flying kids and jetpack heroes. All share one simulation, the
## collision sphere and the AI; a kind only picks visual and sound defaults.
## A CarDef can override any of them in its .tres.

const CAR := &"car"
const TRUCK := &"truck"
const FLYER := &"flyer"
const JETPACK := &"jetpack"
## Every kind, in menu order.
const ALL: Array[StringName] = [CAR, TRUCK, FLYER, JETPACK]
## The two categories of the first racer page (racers plan, A5): racers that
## drive on wheels, and racers that fly.
const DRIVE := &"drive"
const FLY := &"fly"
const MODES: Array[StringName] = [DRIVE, FLY]

## Highest camera lift any racer may ask for (A6): the chase camera then sits
## at 3.3 m, over a metre under the lowest landmark theme_smoke allows.
const MAX_CAMERA_LIFT := 1.0
## Highest a hovering model may float (F1): walls are 1.2 m, posts 1.0 m.
const MAX_HOVER_HEIGHT := 0.5

## Gravity band (A2, F3), as a fraction of the starter car's gravity_scale.
const MIN_GRAVITY := {CAR: 1.0, TRUCK: 1.0, FLYER: 0.85, JETPACK: 0.85}
const MAX_GRAVITY := {CAR: 1.0, TRUCK: 1.1, FLYER: 1.0, JETPACK: 1.0}
## The racer's gravity times the world's never goes below this.
const MIN_EFFECTIVE_GRAVITY := 0.5

## Per-kind defaults: hover height and idle bob (m, visual only), camera lift
## and extra chase distance (m), engine sound, trail effect, skid marks.
const DEFAULTS := {
	CAR: {hover_height = 0.0, hover_bob = 0.0, camera_lift = 0.0, camera_distance = 0.0,
		engine_sound = &"engine", trail_effect = &"exhaust_flame", leaves_skid_marks = true},
	TRUCK: {hover_height = 0.0, hover_bob = 0.0, camera_lift = 0.4, camera_distance = 0.6,
		engine_sound = &"big_engine", trail_effect = &"dust", leaves_skid_marks = true},
	FLYER: {hover_height = 0.5, hover_bob = 0.08, camera_lift = 0.6, camera_distance = 0.0,
		engine_sound = &"wind", trail_effect = &"sparkle_streak", leaves_skid_marks = false},
	JETPACK: {hover_height = 0.5, hover_bob = 0.05, camera_lift = 0.6, camera_distance = 0.0,
		engine_sound = &"jet", trail_effect = &"jet_plume", leaves_skid_marks = false},
}


static func is_kind(kind: StringName) -> bool:
	return DEFAULTS.has(kind)


## The default `field` of `kind` (car defaults for an unknown kind).
static func default_of(kind: StringName, field: String) -> Variant:
	var row: Dictionary = DEFAULTS.get(kind, DEFAULTS[CAR])
	return row[field]


## True for kinds whose model floats above the road (flyers, jetpacks).
static func hovers(kind: StringName) -> bool:
	return float(default_of(kind, "hover_height")) > 0.0


## True for kinds whose model has wheels the car steers and spins.
static func has_wheels(kind: StringName) -> bool:
	return kind == CAR or kind == TRUCK


## The kinds under `mode`, in menu order: cars and trucks drive, flying kids
## and jetpack heroes fly.
static func kinds_of(mode: StringName) -> Array[StringName]:
	if mode == FLY:
		return [FLYER, JETPACK]
	return [CAR, TRUCK]


## The category `kind` belongs to (DRIVE for an unknown kind).
static func mode_of(kind: StringName) -> StringName:
	return FLY if kind == FLYER or kind == JETPACK else DRIVE
