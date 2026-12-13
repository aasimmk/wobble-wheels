shader_type spatial;
// Padded stadium wall blocks for monster truck arenas (arena plan, A3,
// BarrierStyle.STADIUM): long blocks in the show's main colour with a band
// of its second colour along the middle and no writing of any kind, a dark
// joint between blocks and tyre scuffs low down. The mesh UV is (0..1 around
// the profile, metres along the wall), as for barrier.gdshader.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 color_a : source_color = vec3(0.85, 0.2, 0.2);
uniform vec3 color_b : source_color = vec3(0.98, 0.9, 0.7);
uniform vec3 joint_color : source_color = vec3(0.18, 0.17, 0.18);
uniform float block_length = 4.0;
uniform float joint_width = 0.05;

void fragment() {
	float s = UV.y / block_length;
	float t = fract(s) * block_length;
	float aa = fwidth(UV.y) + 0.001;
	vec3 col = color_a;
	// The band: across both faces, in the middle of their height.
	float face = UV.x < 0.5 ? UV.x : 1.0 - UV.x;
	float band = smoothstep(0.17, 0.19, face) * (1.0 - smoothstep(0.3, 0.32, face));
	col = mix(col, color_b, band);
	// Padding: a soft dark crease near each block end.
	col *= 0.9 + 0.1 * smoothstep(0.0, 0.35, min(t, block_length - t));
	float joint = 1.0 - smoothstep(joint_width - aa, joint_width + aa, min(t, block_length - t));
	col = mix(col, joint_color, joint * 0.85);
	float scuff = value_noise(vec2(UV.y * 1.1, UV.x * 5.0)) * (1.0 - smoothstep(0.03, 0.2, UV.x));
	col *= 1.0 - 0.22 * smoothstep(0.4, 0.8, scuff);
	ALBEDO = col;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}
