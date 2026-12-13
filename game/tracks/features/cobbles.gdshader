shader_type spatial;
// Cobblestones for a SurfaceZone patch: rounded grey stones in rows with dark
// joints, each stone a slightly different shade. The patch UV is (metres
// right of the centre line, metres along the lap), so rows run across the road.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.6, 0.57, 0.53);
uniform vec3 joint_color : source_color = vec3(0.32, 0.3, 0.28);
uniform float stone = 0.55;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = vec2(UV.x / (stone * 1.3), UV.y / stone);
	g.x += step(1.0, mod(floor(g.y), 2.0)) * 0.5;
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5;
	float r = length(f * vec2(1.0, 1.15));
	float shade = 0.8 + hash12(cell) * 0.35;
	float joint = smoothstep(0.38, 0.5, r);
	float fade = detail_fade(world_pos.xz, 1.0 / stone);
	vec3 col = base_color * shade;
	// A soft highlight on the crown of each stone.
	col *= 1.0 + (0.4 - r) * 0.25 * fade;
	col = mix(col, joint_color, joint * fade);
	ALBEDO = col;
	ROUGHNESS = 0.75;
	SPECULAR = 0.35;
}
