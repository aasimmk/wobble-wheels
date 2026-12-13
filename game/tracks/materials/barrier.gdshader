shader_type spatial;
// Rounded plastic barrier blocks swept along the wall line, alternating two
// colours, with a dark joint between blocks and a little scuffing low down.
// The mesh UV is (0..1 around the profile, metres along the wall).

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 color_a : source_color = vec3(0.95, 0.94, 0.9);
uniform vec3 color_b : source_color = vec3(0.91, 0.53, 0.29);
uniform vec3 joint_color : source_color = vec3(0.25, 0.24, 0.24);
uniform float block_length = 2.0;
uniform float joint_width = 0.06;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = UV.y / block_length;
	float block = floor(s);
	float t = fract(s) * block_length;
	float aa = fwidth(UV.y) + 0.001;
	vec3 col = mod(block, 2.0) < 1.0 ? color_a : color_b;
	// Moulded ribs: a slightly darker band low on each face.
	col *= 0.93 + 0.07 * smoothstep(0.2, 0.35, abs(UV.x - 0.5));
	// Joint between blocks.
	float joint = 1.0 - smoothstep(joint_width - aa, joint_width + aa, min(t, block_length - t));
	col = mix(col, joint_color, joint * 0.85);
	// Tyre scuffs low on the road side.
	float scuff = value_noise(vec2(UV.y * 1.3, UV.x * 6.0)) * (1.0 - smoothstep(0.05, 0.25, UV.x));
	col *= 1.0 - 0.18 * smoothstep(0.45, 0.8, scuff);
	ALBEDO = col;
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
}
