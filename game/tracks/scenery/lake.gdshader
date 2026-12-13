shader_type spatial;
// A small countryside lake: calm, bright water with drifting ripples and a
// pale edge. UV.x runs from 0 at the shore to 1 in the middle. Opaque, so it
// sorts and takes shadows like the ground.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.47, 0.80, 0.80);
uniform vec3 deep : source_color = vec3(0.18, 0.60, 0.66);
uniform vec3 edge : source_color = vec3(0.88, 0.95, 0.92);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ripples(vec2 p) {
	return value_noise(p * 0.55 + TIME * vec2(0.22, 0.13)) + value_noise(p * 1.3 - TIME * vec2(0.17, 0.29)) * 0.5;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 col = mix(shallow, deep, smoothstep(0.05, 0.85, UV.x));
	col = mix(edge, col, smoothstep(0.0, 0.1, UV.x + (value_noise(p * 0.8 + TIME * 0.1) - 0.5) * 0.05));
	// Tilt the normal with the ripple slope, so the sky glints off it.
	float e = 0.15;
	float h = ripples(p);
	vec2 slope = vec2(ripples(p + vec2(e, 0.0)) - h, ripples(p + vec2(0.0, e)) - h) / e;
	vec3 n_world = normalize(vec3(-slope.x * 0.08, 1.0, -slope.y * 0.08));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
