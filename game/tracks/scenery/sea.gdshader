shader_type spatial;
// The open sea round a beach world: turquoise shallows by the shore turning
// deep blue further out, with slow swells, glints and drifting foam streaks.
// UV.x runs from 0 at the ground's edge to 1 at the far rim (see
// Countryside._build_sea). Opaque, so it costs no more than the ground.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.36, 0.84, 0.82);
uniform vec3 mid_water : source_color = vec3(0.12, 0.62, 0.74);
uniform vec3 deep : source_color = vec3(0.08, 0.38, 0.62);
uniform vec3 foam : source_color = vec3(0.95, 0.98, 0.97);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float swell(vec2 p) {
	return value_noise(p * 0.09 + TIME * vec2(0.05, 0.03)) + value_noise(p * 0.31 - TIME * vec2(0.07, 0.11)) * 0.45;
}

void fragment() {
	vec2 p = world_pos.xz;
	float far = UV.x;
	vec3 col = mix(shallow, mid_water, smoothstep(0.0, 0.22, far));
	col = mix(col, deep, smoothstep(0.2, 0.7, far));
	// Foam: soft streaks near the shore that drift in and fade.
	float streak = value_noise(vec2(p.x * 0.05 + p.y * 0.02, TIME * 0.15) + p * 0.04);
	float near_shore = 1.0 - smoothstep(0.0, 0.12, far);
	col = mix(col, foam, smoothstep(0.62, 0.8, streak) * near_shore * 0.55);
	float e = 0.6;
	float h = swell(p);
	vec2 slope = vec2(swell(p + vec2(e, 0.0)) - h, swell(p + vec2(0.0, e)) - h) / e;
	vec3 n_world = normalize(vec3(-slope.x * 0.5, 1.0, -slope.y * 0.5));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = 0.12;
	SPECULAR = 0.55;
}
