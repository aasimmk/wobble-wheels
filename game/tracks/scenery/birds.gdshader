shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
// Flocks circling high over the world (ambient life `circle` motion, one
// MultiMesh). Each instance sits at the middle of its circle; the vertex
// shader flies it round. LifeMotion.circle() is the same path on the CPU.
// INSTANCE_CUSTOM: r = circle radius (m), g = speed (radians per second,
// negative flies the other way), b = phase (radians), a = height wobble (m).
// UV.x is -1..1 across the wings, so the tips flap.
// Time is the shared `life_clock` (life plan A6), pinned for stills.
render_mode cull_disabled;

global uniform float life_clock;
uniform vec3 color : source_color = vec3(0.24, 0.23, 0.29);
// Off: the whole flock is `color` (the old flocks). On: the mesh's own sRGB
// vertex colours times the instance colour (gulls, a parrot flock of three
// colours).
uniform bool mesh_colors = false;
// How far the wing tips flap, metres.
uniform float flap = 0.45;

varying vec3 tint;

void vertex() {
	float t = life_clock;
	float radius = INSTANCE_CUSTOM.r;
	float speed = INSTANCE_CUSTOM.g;
	float a = t * speed + INSTANCE_CUSTOM.b;
	vec3 pos = vec3(cos(a) * radius, sin(t * 0.45 + INSTANCE_CUSTOM.b) * INSTANCE_CUSTOM.a, sin(a) * radius);
	vec3 fwd = normalize(vec3(-sin(a), 0.0, cos(a)) * sign(speed));
	vec3 z = -fwd;
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	mat3 turn = mat3(x, vec3(0.0, 1.0, 0.0), z);
	vec3 v = VERTEX;
	v.y += abs(UV.x) * sin(t * 7.0 + INSTANCE_CUSTOM.b * 3.0) * flap;
	VERTEX = turn * v + pos;
	NORMAL = turn * NORMAL;
	tint = mesh_colors ? vertex_color_linear(COLOR.rgb) : color;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.9;
}
