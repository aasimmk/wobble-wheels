shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
// Walkers (ambient life `wander` motion: crabs, penguins, camels, pigeons,
// grazing dinosaurs), one MultiMesh. Each instance stands at the middle of a
// short line along its local Z and walks to and fro along it, turning round
// smoothly at each end, with a hop or bob in step. A line of length 0 keeps
// it on the spot, bobbing (a seal at its ice hole, a pelican on the shore).
// LifeMotion.wander() is the same path on the CPU.
// INSTANCE_CUSTOM: r = half the line (m, in the mesh's own units), g = speed
// (radians per second of the to-and-fro), b = phase (radians), a = hop (m).
// UV.x marks the part that moves on its own (a pecking head, a waving arm,
// a wagging tail). The mesh's own sRGB vertex colours times the instance
// colour; UV.y glows steadily.
// Time is the shared `life_clock` (life plan A6), pinned for stills.
render_mode cull_disabled;

global uniform float life_clock;
// Hops (or bobs) per radian of the to-and-fro.
uniform float step_rate = 6.0;
// How far and how fast the UV.x part moves, metres and radians a second.
uniform float wiggle = 0.12;
uniform float wiggle_rate = 4.0;
// Above 0: the mesh rolls along as it goes (a tumbleweed), this radius (m).
uniform float roll_radius = 0.0;
uniform float glow = 2.2;

varying vec3 tint;
varying float lit;

void vertex() {
	tint = vertex_color_linear(COLOR.rgb);
	lit = UV.y;
	float t = life_clock;
	float s = t * INSTANCE_CUSTOM.g + INSTANCE_CUSTOM.b;
	float along = -sin(s) * INSTANCE_CUSTOM.r;
	// Facing -Z while moving that way, turned round while coming back.
	float yaw = 3.14159 * (1.0 - smoothstep(-0.3, 0.3, cos(s)));
	if (INSTANCE_CUSTOM.r <= 0.0) {
		yaw = 0.0;
	}
	float hop = INSTANCE_CUSTOM.a * abs(sin(s * step_rate));
	vec3 v = VERTEX;
	v.y += UV.x * sin(t * wiggle_rate + INSTANCE_CUSTOM.b * 2.0) * wiggle;
	if (roll_radius > 0.0) {
		float r = along / roll_radius;
		vec3 c = v - vec3(0.0, roll_radius, 0.0);
		v = vec3(c.x, c.y * cos(r) - c.z * sin(r), c.y * sin(r) + c.z * cos(r)) + vec3(0.0, roll_radius, 0.0);
	}
	mat3 turn = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	VERTEX = turn * v + vec3(0.0, hop, along);
	NORMAL = turn * NORMAL;
}

void fragment() {
	ALBEDO = tint;
	EMISSION = tint * lit * glow;
	ROUGHNESS = 0.8;
}
