shader_type spatial;
// Packed dirt for the shortcut: warm brown with two darker wheel ruts, small
// pebbles and dusty patches. The mesh UV is (metres right of the path's
// centre, metres along the path).

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 dirt_color : source_color = vec3(0.62, 0.46, 0.32);
uniform vec3 dust_color : source_color = vec3(0.74, 0.6, 0.44);
uniform vec3 rut_color : source_color = vec3(0.45, 0.32, 0.22);
uniform vec3 pebble_color : source_color = vec3(0.7, 0.66, 0.6);
uniform float half_width = 3.5;
uniform float rut_offset = 1.3;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float lateral = UV.x;
	float along = UV.y;
	vec3 col = mix(dirt_color, dust_color, smoothstep(0.45, 0.75, fbm3(p * 0.25)) * 0.8);
	// Two ruts that wander a little.
	float wander = (value_noise(vec2(along * 0.12, 2.0)) - 0.5) * 0.5;
	float rut = 0.0;
	for (int k = 0; k < 2; k++) {
		float centre = (k == 0 ? -rut_offset : rut_offset) + wander;
		rut = max(rut, 1.0 - smoothstep(0.15, 0.45, abs(lateral - centre)));
	}
	col = mix(col, rut_color, rut * (0.5 + 0.25 * value_noise(p * 1.7)));
	// Grass creeping in at the edges.
	float edge = smoothstep(half_width - 0.9, half_width, abs(lateral) + (value_noise(p * 0.8) - 0.5) * 0.7);
	col = mix(col, vec3(0.42, 0.6, 0.29), edge * 0.7);
	// Pebbles, faded out with distance.
	float id;
	float d = cell_distance(p * 3.0, id);
	float pebble = (1.0 - smoothstep(0.12, 0.2, d)) * step(0.55, id) * (1.0 - rut * 0.7);
	pebble *= detail_fade(p, 3.0);
	col = mix(col, pebble_color * (0.8 + 0.3 * id), pebble);
	float grain = hash12(floor(p * 12.0));
	col *= 1.0 + (grain - 0.5) * 0.14 * detail_fade(p, 12.0);
	ALBEDO = col;
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}
