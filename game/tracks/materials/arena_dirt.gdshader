shader_type spatial;
// Packed arena floor for monster truck arenas (arena plan, A3): the road,
// the verges and the ground round them all share it, so the course reads as
// one dirt floor rather than a tarmac road. Two tones blended by world-space
// noise, clods and grit, tyre ruts that wander along the lap, and a slightly
// darker groove where the racing line runs, which shows young drivers where
// to go. The same shader covers packed snow (Frost Dome) with other colours.
//
// On the road (is_road) the mesh UV is (metres right of the centre line,
// metres along the lap) and vertex colour red holds the racing line's offset,
// 0..1 across the road. On the verges (road_space) only the UV is used.
// Elsewhere it works in world space. Same ground uniforms as grass.gdshader
// (road_space, road_half_width), so a WorldTheme can use it as its ground.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 dirt_light : source_color = vec3(0.74, 0.42, 0.27);
uniform vec3 dirt_dark : source_color = vec3(0.6, 0.32, 0.2);
uniform vec3 rut_color : source_color = vec3(0.45, 0.24, 0.15);
uniform vec3 clod_color : source_color = vec3(0.52, 0.29, 0.18);
// Wet floors (the mud arena) shine a little; 0 dry, 1 soaked.
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform bool road_space = false;
uniform bool is_road = false;
uniform float road_half_width = 8.0;
// How dark the racing-line groove is, 0 for none.
uniform float groove_strength : hint_range(0.0, 0.4) = 0.16;
uniform float groove_width = 2.6;

varying vec3 world_pos;
varying float line_offset;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	line_offset = (COLOR.r * 2.0 - 1.0) * road_half_width;
}

void fragment() {
	vec2 p = world_pos.xz;
	float patches = fbm3(p * 0.045 + 3.1);
	vec3 col = mix(dirt_dark, dirt_light, smoothstep(0.32, 0.72, patches));
	float grain = value_noise(p * 11.0);
	col *= 1.0 + (grain - 0.5) * 0.16 * detail_fade(p, 11.0);
	col *= 1.0 + (value_noise(p * 2.7) - 0.5) * 0.08;
	// Clods: small dark lumps, faded with distance.
	float id;
	float d = cell_distance(p * 1.6, id);
	float clod = (1.0 - smoothstep(0.1, 0.22, d)) * step(0.62, id) * detail_fade(p, 1.6);
	col = mix(col, clod_color, clod * 0.7);
	float rut = 0.0;
	if (is_road || road_space) {
		float lateral = UV.x;
		float along = UV.y;
		// Tyre ruts: five lanes of pairs that wander along the lap.
		for (int k = 0; k < 5; k++) {
			float lane = (float(k) - 2.0) * road_half_width * 0.38;
			float wander = (value_noise(vec2(along * 0.07, float(k) * 3.7)) - 0.5) * 2.2;
			for (int w = 0; w < 2; w++) {
				float centre = lane + wander + (w == 0 ? -0.9 : 0.9);
				rut = max(rut, (1.0 - smoothstep(0.12, 0.34, abs(lateral - centre)))
					* smoothstep(0.35, 0.6, value_noise(vec2(along * 0.11, float(k) * 1.3 + float(w)))));
			}
		}
		if (road_space) {
			// The verges see fewer wheels: ruts fade away from the road.
			rut *= 1.0 - smoothstep(0.0, 2.5, abs(lateral) - road_half_width);
		}
		col = mix(col, rut_color, rut * 0.55);
		if (is_road) {
			float groove = 1.0 - smoothstep(groove_width * 0.35, groove_width, abs(lateral - line_offset));
			col *= 1.0 - groove * groove_strength;
		}
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.45, wetness * (0.6 + 0.4 * rut));
	SPECULAR = mix(0.15, 0.45, wetness);
}
