shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
// The rolling hills on a ring round the track, and the little far-off woods
// on them (phase V3). Faceted, vertex-coloured (sRGB) low-poly ground. At the
// edge of the flat ground plane (UV.x = 0) it shows the same grass as the
// ground shader, so there is no seam, and turns to its own colours by UV.x = 1.

#include "res://game/tracks/materials/noise.gdshaderinc"
#include "res://game/tracks/scenery/cloud_shadow.gdshaderinc"

uniform vec3 green_dark : source_color = vec3(0.35, 0.58, 0.25);
uniform vec3 green_mid : source_color = vec3(0.42, 0.66, 0.29);
uniform vec3 green_light : source_color = vec3(0.55, 0.74, 0.34);
uniform float cloud_strength : hint_range(0.0, 0.5) = 0.16;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float patches = fbm3(p * 0.045);
	float shade = fbm3(p * 0.21 + 31.7);
	vec3 grass = mix(green_dark, green_mid, smoothstep(0.3, 0.6, patches));
	grass = mix(grass, green_light, smoothstep(0.55, 0.8, shade) * 0.6);
	vec3 own = vertex_color_linear(COLOR.rgb);
	vec3 col = mix(grass, own, clamp(UV.x, 0.0, 1.0));
	col *= 1.0 - cloud_strength * cloud_shadow(p, TIME);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
