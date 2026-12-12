class_name SurfaceDef
extends Resource
## One road surface a SurfaceZone lays down (content plan A2): ice, sand, mud,
## cobblestones, jelly. The handling numbers live here so playtests tune them
## without code changes; car.gd reads them through Car.surface_mods.

## Name used in node names and test messages.
@export var id := &"surface"
@export_group("Handling")
## Multiplies the car's grip (sideways slide is cancelled more slowly below 1).
@export var grip := 1.0
## Multiplies the car's top speed while on the surface.
@export var top_speed := 1.0
## Upward kick in m/s when a car drives onto the surface (jelly).
@export var bounce := 0.0
## Mud and sand: rough ground an off-road car (CarStats.rough_ground) shrugs
## part of the slowdown off.
@export var rough := false
## Ice: the tyres squeal and the car counts as drifting in gentler turns.
@export var slippery := false

@export_group("Effects")
## Car fx id sent once when a car drives on (sound, rumble, shake), e.g.
## &"splash" or &"boing". Empty for none.
@export var enter_fx := &""
## Camera and gamepad rumble while driving over it (cobblestones), 0..1.
## Kept small: this repeats.
@export_range(0.0, 0.5) var rumble := 0.0
## The car's verge dust trail runs while on the surface (sand).
@export var dust := false
## A splash of drops in `color` when a car drives on (mud).
@export var splash := false
@export_group("Look")
@export var color := Color("ffffff")
@export_range(0.0, 1.0) var roughness := 0.8
## Optional shader for the patch (e.g. cobblestones). Its UV is (metres right
## of the centre line, metres along the lap); `base_color` is set to `color`.
## Empty: a plain tinted patch.
@export var pattern: Shader
