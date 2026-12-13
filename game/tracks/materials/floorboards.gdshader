shader_type spatial;
// Wooden floorboards for the Toy Room (content plan Part B): the car is a
// toy, so the boards are giant, about 3.6 m wide and 30 m long, laid
// staggered in world space everywhere (verges included) with a soft grain
// and a little colour per board. Same uniforms as grass.gdshader, so a theme
// can swap it in as its ground shader.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 board_light : source_color = vec3(0.82, 0.62, 0.4);
uniform vec3 board_dark : source_color = vec3(0.66, 0.46, 0.28);
uniform vec3 gap_color : source_color = vec3(0.36, 0.24, 0.15);
uniform bool road_space = false;
uniform float road_half_width = 6.0;
uniform float board_width = 3.6;
uniform float board_length = 30.0;
uniform float cloud_strength : hint_range(0.0, 0.5) = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 g = vec2(p.x / board_length, p.y / board_width);
	// Each row of boards is offset by a different amount.
	g.x += hash12(vec2(floor(g.y), 3.0));
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float shade = hash12(cell);
	vec3 col = mix(board_dark, board_light, 0.3 + shade * 0.7);
	// Long grain lines running along each board.
	float grain = value_noise(vec2(p.x * 0.08, p.y * 3.0 + shade * 40.0));
	col *= 0.9 + grain * 0.18;
	float gap = 1.0 - min(smoothstep(0.0, 0.004, f.x) * smoothstep(1.0, 0.996, f.x),
		smoothstep(0.0, 0.03, f.y) * smoothstep(1.0, 0.97, f.y));
	col = mix(col, gap_color, gap * 0.85 * detail_fade(p, 1.0 / board_width));
	ALBEDO = col;
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
}
