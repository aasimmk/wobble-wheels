class_name SurfacePatch
extends Node3D
## The node a SurfaceZone builds: the tinted patch on the road, plus the
## one-off effects when a car drives on (the track calls car_entered). Mud
## throws up a splash of brown drops on any track (Jungle's mud and the
## arenas' mud pits). Visual only.

## Splash drops are clear at x metres from the camera and solid from y on.
const NEAR_FADE := Vector2(2.5, 4.5)

var surface: SurfaceDef

var _splash: CPUParticles3D


func _ready() -> void:
	if surface and surface.splash and Feel.particle_count(60) > 0:
		_splash = make_splash(surface.color.lightened(0.15))
		_splash.amount = Feel.particle_count(60)
		add_child(_splash)


func car_entered(car: Car) -> void:
	if _splash and absf(car.forward_speed) > 2.0:
		_splash.global_position = car.ball.global_position
		_splash.restart()


## The splash of drops thrown up by a car (not yet in the tree, not
## emitting; call restart() at the car).
##
## The drops stay in the world while the car drives on, so the chase camera
## (about 5.5 m behind) passes through them. They fade out between
## NEAR_FADE.y and NEAR_FADE.x metres from the camera and fly no higher than
## about 1.3 m, so none come at the lens; drops at the car stay solid.
static func make_splash(color := Color("caf0f8")) -> CPUParticles3D:
	var splash := CPUParticles3D.new()
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 90
	splash.lifetime = 1.2
	splash.explosiveness = 0.9
	splash.direction = Vector3.UP
	splash.spread = 55.0
	splash.initial_velocity_min = 3.0
	splash.initial_velocity_max = 6.0
	splash.gravity = Vector3(0, -14, 0)
	splash.scale_amount_min = 0.6
	splash.scale_amount_max = 1.1
	var drop := SphereMesh.new()
	drop.radius = 0.11
	drop.height = 0.22
	drop.radial_segments = 6
	drop.rings = 3
	var drop_material := StandardMaterial3D.new()
	drop_material.albedo_color = color
	drop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	drop_material.distance_fade_min_distance = NEAR_FADE.x
	drop_material.distance_fade_max_distance = NEAR_FADE.y
	drop.material = drop_material
	splash.mesh = drop
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash.local_coords = false
	return splash
