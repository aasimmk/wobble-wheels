shader_type spatial;
// Procedural asphalt for the road strip: warm mid-grey with fine grain, darker
// patches, sealed repair lines and the painted lines (solid edges, dashed
// centre). The mesh UV is (metres right of the centre line, metres along the
// lap), so the paint follows the road and nothing tiles.
//
// In rain (weather and laps plan, A4) `wetness` darkens it and adds sheen,
// and small rings spread where drops land. The rings fade with distance so
// they never shimmer, and ripple_strength 0 (the Low preset) leaves them out.
// Under a bridge deck (vertex colour green, Track.under_deck()) no rain
// falls: no ripples there, and the road is only half as wet.

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.47, 0.455, 0.44);
uniform vec3 patch_color : source_color = vec3(0.36, 0.35, 0.345);
uniform vec3 seal_color : source_color = vec3(0.24, 0.235, 0.235);
uniform vec3 paint_color : source_color = vec3(0.95, 0.96, 0.92);
uniform float road_half_width = 6.0;
// Inner and outer distance of the edge lines from the road edge, metres.
uniform vec2 edge_line = vec2(0.3, 0.7);
uniform float centre_line_width = 0.25;
// Dash plus gap, metres; set so a whole number fits the lap.
uniform float dash_period = 6.0;
uniform float dash_fill : hint_range(0.1, 0.9) = 0.5;
// 0 dry, 1 soaked (WeatherFx.wet_road()).
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float ripple_strength : hint_range(0.0, 1.0) = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float band(float x, float a, float b, float aa) {
	return smoothstep(a - aa, a + aa, x) * (1.0 - smoothstep(b - aa, b + aa, x));
}

void fragment() {
	vec2 p = world_pos.xz;
	float lateral = UV.x;
	float along = UV.y;
	vec2 aa2 = fwidth(UV);
	float aa = max(aa2.x, aa2.y) * 0.75 + 0.002;

	// Darker patches of newer asphalt.
	float patches = fbm3(p * 0.06 + 7.3);
	vec3 col = mix(base_color, patch_color, smoothstep(0.58, 0.72, patches) * 0.7);
	// Slightly lighter, polished racing line in the middle.
	col *= 1.0 + 0.04 * (1.0 - smoothstep(0.0, road_half_width * 0.7, abs(lateral)));
	// Fine grain: two scales of speckle, faded with distance.
	float g1 = value_noise(p * 22.0);
	float g2 = value_noise(p * 3.1);
	float g3 = value_noise(p * 7.0 + 11.0);
	col *= 1.0 + ((g1 - 0.5) * 0.14 * detail_fade(p, 22.0) + (g3 - 0.5) * 0.08 * detail_fade(p, 7.0) + (g2 - 0.5) * 0.07);

	// Repair lines: now and then a short sealed crack across part of the road...
	float cell = floor(along / 17.0);
	float r = hash12(vec2(cell, 4.1));
	float crack_at = (cell + 0.2 + 0.6 * r) * 17.0
		+ (value_noise(vec2(lateral * 2.3, cell)) - 0.5) * 0.35;
	float crack_side = hash12(vec2(cell, 9.7)) > 0.5 ? 1.0 : -1.0;
	float crack_end = road_half_width * (hash12(vec2(cell, 2.3)) * 1.2 - 0.6);
	float crack = band(along - crack_at, -0.025, 0.025, aa);
	crack *= step(0.6, r) * step(crack_side * lateral, crack_end);
	// ...and a long sealed seam a little off the centre in places.
	float seam_x = 1.6 + (value_noise(vec2(along * 0.05, 1.0)) - 0.5) * 0.6;
	float seam = band(lateral - seam_x, -0.03, 0.03, aa) * step(0.72, value_noise(vec2(along * 0.03, 8.0)));
	col = mix(col, seal_color, clamp(crack + seam, 0.0, 1.0) * 0.3);

	// Paint: solid edge lines and a dashed centre line, slightly worn.
	float from_edge = road_half_width - abs(lateral);
	float paint = band(from_edge, edge_line.x, edge_line.y, aa);
	float dash = band(fract(along / dash_period), 0.0, dash_fill, aa / dash_period);
	paint += band(lateral, -centre_line_width * 0.5, centre_line_width * 0.5, aa) * dash;
	float wear = 0.85 + 0.15 * value_noise(p * 2.3);
	col = mix(col, paint_color, clamp(paint, 0.0, 1.0) * wear);

	// Wet: darker, with a sheen that shows the sky, and drop ripples.
	float covered = clamp(COLOR.g, 0.0, 1.0);
	float wet = wetness * (1.0 - 0.5 * covered);
	col *= 1.0 - 0.38 * wet;
	float ripple = 0.0;
	if (wet > 0.0 && ripple_strength > 0.0 && covered < 1.0) {
		vec2 q = p * 2.6;
		vec2 c = floor(q);
		float h = hash12(c);
		vec2 centre = c + 0.25 + 0.5 * vec2(h, hash12(c + 3.7));
		// Each cell's ring grows and fades on its own clock; half the cells
		// rest, so the rings don't march in step. About 12 cm across at most.
		float phase = fract(TIME * 1.1 + h * 7.0);
		float ring = 1.0 - smoothstep(0.02, 0.07, abs(length(q - centre) - phase * 0.32));
		ripple = ring * (1.0 - phase) * (1.0 - phase) * step(0.5, hash12(c + 1.3)) * detail_fade(p, 2.6) * ripple_strength * (1.0 - covered);
	}
	col += vec3(0.07 * wet * ripple);

	ALBEDO = col;
	ROUGHNESS = mix(mix(0.82, 0.6, clamp(paint, 0.0, 1.0)), 0.2, wet * 0.85);
	SPECULAR = mix(0.35, 0.6, wet);
}
