shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
// Hoverers (ambient life `hover` motion: butterflies, bees, dragonflies,
// fireflies, embers, jellyfish), one MultiMesh per patch of ground. Each
// instance sits on its spot; the vertex shader wanders it about and flaps
// the wings. LifeMotion.hover() is the same path on the CPU.
// INSTANCE_CUSTOM: rgb = colour (linear), a = phase 0..1. UV.x is -1 / 1 at
// the left / right wing edges. The colour multiplies the mesh's own sRGB
// vertex colours (white on the butterfly, so it is the wing colour).
// UV.y above 0 glows with a steady light (fireflies, embers): never blinks.
// Time is the shared `life_clock` (life plan A6), pinned for stills.
render_mode cull_disabled;

global uniform float life_clock;
uniform float glow = 2.2;

varying vec3 wing;
varying float lit;

void vertex() {
	wing = INSTANCE_CUSTOM.rgb * vertex_color_linear(COLOR.rgb);
	lit = UV.y;
	float ph = INSTANCE_CUSTOM.a * 6.2831;
	float t = life_clock;
	vec3 v = VERTEX;
	float flap = sin(t * 15.0 + ph * 4.0) * 0.9;
	v.y += abs(v.x) * sin(flap) * 1.4 * abs(UV.x);
	v.x *= mix(1.0, cos(flap) * 0.6 + 0.4, abs(UV.x));
	float yaw = t * 0.8 + ph;
	mat3 turn = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	vec3 wander = vec3(sin(t * 0.7 + ph) * 1.3 + sin(t * 1.9 + ph * 2.0) * 0.35,
		0.7 + 0.35 * sin(t * 1.3 + ph * 3.0),
		cos(t * 0.6 + ph * 1.7) * 1.3);
	VERTEX = turn * v + wander;
	NORMAL = turn * NORMAL;
}

void fragment() {
	ALBEDO = wing;
	EMISSION = wing * lit * glow;
	ROUGHNESS = 0.7;
}
