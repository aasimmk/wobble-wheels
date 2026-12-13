shader_type spatial;
render_mode cull_disabled;
// A falling curtain of water for set pieces: pale streaks pouring down over
// a deeper body colour, with white foam where it lands. UV.x runs across the
// curtain, UV.y from 0 at the lip to 1 at the bottom. Opaque and unlit-ish
// (a little emission) so it reads in the shade under a rock overhang.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 body : source_color = vec3(0.36, 0.72, 0.82);
uniform vec3 streak : source_color = vec3(0.86, 0.96, 0.98);
uniform vec3 foam : source_color = vec3(0.97, 0.99, 1.0);
// Metres of curtain per UV unit across and down, so streaks keep their size.
uniform vec2 size = vec2(16.0, 9.0);
uniform float speed = 1.6;

void fragment() {
	vec2 m = UV * size;
	// Columns of streaks, each sliding down at its own pace.
	float column = value_noise(vec2(m.x * 1.4, 0.0));
	float flow = value_noise(vec2(m.x * 2.2, m.y * 0.35 - TIME * speed * (0.8 + column * 0.6)));
	float lines = smoothstep(0.55, 0.8, flow);
	vec3 col = mix(body, streak, lines * 0.75);
	// Lip highlight and bottom foam.
	col = mix(col, streak, 1.0 - smoothstep(0.0, 0.06, UV.y));
	float churn = value_noise(vec2(m.x * 1.7, TIME * 1.2)) * 0.15;
	col = mix(col, foam, smoothstep(0.78 - churn, 0.98, UV.y));
	ALBEDO = col;
	EMISSION = col * 0.18;
	ROUGHNESS = 0.2;
	SPECULAR = 0.5;
}
