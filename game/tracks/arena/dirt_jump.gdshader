shader_type spatial;
// Heaped dirt for the arena jumps and the crush-car bed (arena plan, A4):
// the floor's dirt tones, darker and packed on the top where the wheels run,
// with a pale lip line at the take-off so a child sees the jump coming.
// Vertex colour red is the height share (0 at the foot, 1 at the top).
//
// With `painted` on (the jumps, not the crush-car bed), the take-off face
// carries chevrons in the show's two barrier colours pointing up the slope
// and the sides are boarded panels in the same colours, so the jump stands
// out from the dirt floor it is made of. Mesh-local frame: +X along the
// racing direction, +Y up, Z across.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 dirt_light : source_color = vec3(0.74, 0.42, 0.27);
uniform vec3 dirt_dark : source_color = vec3(0.6, 0.32, 0.2);
uniform vec3 rut_color : source_color = vec3(0.45, 0.24, 0.15);
uniform vec3 lip_color : source_color = vec3(0.98, 0.9, 0.7);
uniform float jump_height = 1.3;
uniform float painted = 0.0;
uniform vec3 stripe_a : source_color = vec3(0.75, 0.22, 0.17);
uniform vec3 stripe_b : source_color = vec3(0.98, 0.95, 0.85);

varying vec3 world_pos;
varying float rise;
varying vec3 local_normal;
varying vec2 surf;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rise = COLOR.r;
	local_normal = NORMAL;
	surf = UV;
}

void fragment() {
	vec2 p = world_pos.xz;
	// Heaped dirt is fresher and paler than the packed floor, so a jump
	// stands out against it from far away.
	vec3 col = mix(dirt_dark, dirt_light, smoothstep(0.3, 0.75, fbm3(p * 0.4 + 1.7))) * 1.1;
	col *= 1.0 + (value_noise(p * 9.0) - 0.5) * 0.2 * detail_fade(p, 9.0);
	// Packed top: darker the higher it is.
	col = mix(col, rut_color, smoothstep(0.6, 1.0, rise) * 0.45);
	// Clumps on the slopes.
	float id;
	float d = cell_distance(p * 2.5, id);
	col = mix(col, dirt_dark * 0.8, (1.0 - smoothstep(0.1, 0.2, d)) * step(0.55, id) * 0.6);
	// A narrow pale line just below the crest of each face: enough to see the
	// jump coming, never a bright slab (the arena's own lip colour).
	float lip = smoothstep(0.9, 0.93, rise) * (1.0 - smoothstep(0.975, 0.995, rise));
	col = mix(col, lip_color, lip * 0.65);
	if (painted > 0.5) {
		// Grit through the paint, so it reads as painted dirt, not plastic.
		float grit = 0.88 + value_noise(p * 6.0) * 0.12;
		// Take-off face (normal leaning back towards the oncoming car):
		// 1 m chevrons pointing up the slope, fading in off the floor.
		float face = step(0.05, -local_normal.x) * smoothstep(0.04, 0.2, rise);
		float chevron = step(0.5, fract((surf.x + abs(surf.y) * 0.6) * 0.5));
		col = mix(col, mix(stripe_a, stripe_b, chevron) * grit, face * 0.92);
		// Sides: upright boards, alternating colours every metre.
		float side = step(0.5, abs(local_normal.z));
		float board = step(0.5, fract(surf.x * 0.5));
		col = mix(col, mix(stripe_a, stripe_b, board) * grit * 0.9, side);
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
