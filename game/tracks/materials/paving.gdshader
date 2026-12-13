shader_type spatial;
// City paving for street circuits (content plan A5). On the open ground: big
// pale stone slabs in a grid with a little colour per slab. On the verges
// (road_space on, UV = metres right of the centre line, metres along the
// lap) it becomes a pavement: a granite kerb at the road edge, then slabs
// laid along the street. Same uniforms as grass.gdshader.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 slab_light : source_color = vec3(0.86, 0.83, 0.77);
uniform vec3 slab_dark : source_color = vec3(0.74, 0.71, 0.66);
uniform vec3 joint_color : source_color = vec3(0.58, 0.56, 0.53);
uniform vec3 kerb_color : source_color = vec3(0.66, 0.66, 0.68);
uniform bool road_space = false;
uniform float road_half_width = 6.0;
uniform float slab_size = 1.6;
uniform float kerb_width = 0.45;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	// Slab grid: along the street on the pavement, world-aligned elsewhere.
	vec2 g = road_space ? vec2(abs(UV.x) - road_half_width, UV.y) : p;
	g /= slab_size;
	// Staggered rows.
	g.x += step(1.0, mod(floor(g.y), 2.0)) * 0.5;
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float shade = hash12(cell);
	vec3 col = mix(slab_dark, slab_light, 0.35 + shade * 0.65);
	col *= 1.0 + (fbm3(p * 0.06) - 0.5) * 0.18;
	float joint = 1.0 - min(smoothstep(0.0, 0.04, f.x) * smoothstep(1.0, 0.96, f.x),
		smoothstep(0.0, 0.04, f.y) * smoothstep(1.0, 0.96, f.y));
	col = mix(col, joint_color, joint * 0.8 * detail_fade(p, 1.0 / slab_size));
	if (road_space) {
		float from_edge = abs(UV.x) - road_half_width;
		float kerb = 1.0 - step(kerb_width, from_edge);
		col = mix(col, kerb_color * (0.92 + 0.08 * value_noise(vec2(UV.y * 2.0, 0.0))), kerb);
	}
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.3;
}
