shader_type spatial;
render_mode unshaded;
// Glowing chevrons that scroll forward (mesh-local -Z) on a boost pad.

uniform vec3 color_a : source_color = vec3(0.0, 0.75, 1.0);
uniform vec3 color_b : source_color = vec3(0.85, 1.0, 1.0);
uniform float stripes_per_metre = 0.7;
uniform float speed = 2.5;
// Candy Land: coloured sprinkles scattered over the chevrons (0 = none).
uniform float sprinkles : hint_range(0.0, 1.0) = 0.0;
// Underwater: pale bubble rings riding along with the chevrons (0 = none).
uniform float bubbles : hint_range(0.0, 1.0) = 0.0;

#include "res://game/tracks/materials/noise.gdshaderinc"

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float band = step(0.55, fract((-local_pos.z + abs(local_pos.x)) * stripes_per_metre - TIME * speed));
	vec3 col = mix(color_a, color_b, band);
	if (sprinkles > 0.0) {
		// Little rods in a jittered grid that ride along with the chevrons.
		vec2 p = vec2(local_pos.x, -local_pos.z - TIME * speed / stripes_per_metre) * 2.2;
		vec2 cell = floor(p);
		vec2 f = fract(p) - 0.5;
		float h = hash12(cell);
		float a = h * 6.2831;
		vec2 d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
		float rod = step(abs(d.x), 0.22) * step(abs(d.y), 0.07) * step(0.35, h);
		vec3 tint = 0.5 + 0.5 * cos(6.2831 * (hash12(cell + 7.0) + vec3(0.0, 0.33, 0.67)));
		col = mix(col, tint, rod * sprinkles);
	}
	if (bubbles > 0.0) {
		vec2 p = vec2(local_pos.x, -local_pos.z - TIME * speed / stripes_per_metre) * 1.6;
		vec2 cell = floor(p);
		vec2 f = fract(p) - 0.5;
		float h = hash12(cell + 3.0);
		vec2 c = (vec2(hash12(cell + 5.0), hash12(cell + 9.0)) - 0.5) * 0.4;
		float r = 0.12 + 0.16 * h;
		float d = length(f - c);
		float ring = (smoothstep(r - 0.06, r - 0.02, d) - smoothstep(r, r + 0.03, d)) * step(0.3, h);
		col = mix(col, vec3(0.92, 1.0, 1.0), ring * bubbles);
	}
	ALBEDO = col;
}
