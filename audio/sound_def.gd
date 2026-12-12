class_name SoundDef
extends Resource
## One sound in the bank: its variants and how it plays.

@export var id: StringName
## One is picked at random each time, so repeats don't sound mechanical.
@export var streams: Array[AudioStream] = []
@export var volume_db := 0.0
## Random pitch shift, +/- this fraction (0.05 = 5%).
@export_range(0.0, 0.3, 0.01) var pitch_jitter := 0.0
@export var bus: StringName = &"Effects"
## Most copies playing at once; extra requests are dropped.
@export_range(1, 8) var max_voices := 2
## Seconds before this sound may start again (stops drones when rubbing a
## wall or driving through a row of stars).
@export var cooldown := 0.0
