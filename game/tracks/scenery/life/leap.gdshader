shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
// Leapers (ambient life `leap` motion: dolphins, leaping fish, gummy fish),
// one MultiMesh. Each instance waits under the water at its home point,
// then jumps out along its local -Z on an arc and dives back in, nose first.
// Between jumps it is folded away deep under the surface, so it never shows
// or vanishes above the water. LifeMotion.leap() is the same path on the CPU.
// INSTANCE_CUSTOM: r = jump length (m), g = jump height (m), b = phase
// (0..1 of a cycle), a = cycle length (s).
// The mesh's own sRGB vertex colours times the instance colour; UV.x marks
// the tail, which beats; UV.y glows steadily.
// Time is the shared `life_clock` (life plan A6), pinned for stills.
render_mode cull_disabled;

global uniform float life_clock;
// Seconds a jump takes from leaving the water to touching it again.
uniform float leap_time = 1.2;
// Calm screen doubles the wait (life plan A5).
uniform float period_scale = 1.0;
uniform float glow = 2.2;

varying vec3 tint;
varying float lit;

void vertex() {
	tint = vertex_color_linear(COLOR.rgb);
	lit = UV.y;
	float len = INSTANCE_CUSTOM.r;
	float high = INSTANCE_CUSTOM.g;
	float period = INSTANCE_CUSTOM.a * period_scale;
	float c = fract(life_clock / period + INSTANCE_CUSTOM.b) * period;
	// u runs 0..1 over the part of the arc above the water, from -0.25 to
	// 1.25 over the whole dive so it enters and leaves well under the surface.
	float u = c / leap_time - 0.25;
	vec3 v = VERTEX;
	if (u > 1.25) {
		VERTEX = vec3(0.0, -6.0, 0.0);
	} else {
		float y = high * 4.0 * u * (1.0 - u) - 0.3;
		float dy = high * 4.0 * (1.0 - 2.0 * u) / len;
		float pitch = atan(dy);
		v.x += UV.x * sin(life_clock * 14.0 + INSTANCE_CUSTOM.b * 30.0) * 0.12 * length(v.zy);
		mat3 tilt = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(pitch), sin(pitch)), vec3(0.0, -sin(pitch), cos(pitch)));
		VERTEX = tilt * v + vec3(0.0, y, -(u - 0.5) * len);
		NORMAL = tilt * NORMAL;
	}
}

void fragment() {
	ALBEDO = tint;
	EMISSION = tint * lit * glow;
	ROUGHNESS = 0.6;
}
