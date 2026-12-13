shader_type spatial;
// Warm beach sand for the Beach world's ground and verges: two tones blended
// by world-space noise, wind ripples, a speckle of shell grit and drifting
// cloud shadows. On the verges (road_space on, UV = metres right of the
// centre line, metres along the lap) the sand by the road edge is packed
// darker where wheels run onto it. Same uniforms as grass.gdshader, so a
// WorldTheme can swap one for the other.

#include "res://game/tracks/materials/noise.gdshaderinc"
#include "res://game/tracks/scenery/cloud_shadow.gdshaderinc"

uniform vec3 sand_light : source_color = vec3(0.96, 0.87, 0.66);
uniform vec3 sand_dark : source_color = vec3(0.87, 0.75, 0.53);
uniform vec3 packed_color : source_color = vec3(0.78, 0.66, 0.47);
uniform bool road_space = false;
uniform float road_half_width = 6.0;
uniform float worn_width = 1.4;
uniform float cloud_strength : hint_range(0.0, 0.5) = 0.12;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float patches = fbm3(p * 0.035);
	vec3 col = mix(sand_dark, sand_light, smoothstep(0.3, 0.7, patches));
	// Wind ripples: thin wavy bands, softened with distance.
	float wave = sin(p.x * 1.7 + p.y * 0.6 + fbm3(p * 0.15) * 6.0);
	col *= 1.0 + wave * 0.035 * detail_fade(p, 1.7);
	float grit = value_noise(p * 9.0);
	col *= 1.0 + (grit - 0.5) * 0.12 * detail_fade(p, 9.0);
	if (road_space) {
		float from_edge = abs(UV.x) - road_half_width;
		float worn = 1.0 - smoothstep(0.0, worn_width + value_noise(vec2(UV.y * 0.2, 1.0)), from_edge);
		col = mix(col, packed_color, clamp(worn * 0.6, 0.0, 0.6));
	} else {
		col *= 1.0 - cloud_strength * cloud_shadow(p, TIME);
	}
	ALBEDO = col;
	ROUGHNESS = 0.97;
	SPECULAR = 0.25;
}
