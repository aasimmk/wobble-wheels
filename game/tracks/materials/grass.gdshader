shader_type spatial;
// Mown grass for the ground and the verges: three greens blended by world-space
// noise, with faint mowing stripes as a speed cue.
//
// On the verges (road_space on) the mesh UV is (metres right of the centre
// line, metres along the lap), so the stripes run parallel to the road and a
// worn, dusty band sits right at the road edge. On the open ground the stripes
// follow world X.

#include "res://game/tracks/materials/noise.gdshaderinc"
#include "res://game/tracks/scenery/cloud_shadow.gdshaderinc"

uniform vec3 green_dark : source_color = vec3(0.35, 0.58, 0.25);
uniform vec3 green_mid : source_color = vec3(0.42, 0.66, 0.29);
uniform vec3 green_light : source_color = vec3(0.55, 0.74, 0.34);
uniform vec3 worn_color : source_color = vec3(0.56, 0.55, 0.36);
uniform bool road_space = false;
uniform float road_half_width = 6.0;
uniform float stripe_width = 3.5;
uniform float stripe_strength : hint_range(0.0, 0.3) = 0.07;
uniform float worn_width = 1.1;
// How much drifting cloud shadows darken the open ground (not the verges).
uniform float cloud_strength : hint_range(0.0, 0.5) = 0.16;
// Snow lying on the grass, 0..1 (weather and laps plan, A4): white patches
// by noise, thinner in the worn band by the road edge. Set by the weather.
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;
uniform vec3 snow_color : source_color = vec3(0.93, 0.95, 0.98);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	// Big soft patches of the three greens.
	float patches = fbm3(p * 0.045);
	float tint = fbm3(p * 0.21 + 31.7);
	vec3 col = mix(green_dark, green_mid, smoothstep(0.3, 0.6, patches));
	col = mix(col, green_light, smoothstep(0.55, 0.8, tint) * 0.6);

	// Mowing stripes, softened so they read as a sheen, not paint.
	float across = road_space ? abs(UV.x) : p.x;
	float stripe = smoothstep(0.35, 0.65, abs(fract(across / (2.0 * stripe_width)) * 2.0 - 1.0));
	col *= 1.0 + (stripe - 0.5) * 2.0 * stripe_strength;

	// Fine blade speckle, faded with distance so it never shimmers.
	float fine = value_noise(p * 11.0);
	col *= 1.0 + (fine - 0.5) * 0.14 * detail_fade(p, 11.0);

	if (road_space) {
		// Worn, dusty band where wheels cut onto the grass.
		float from_edge = abs(UV.x) - road_half_width;
		float wobble = value_noise(vec2(UV.y * 0.18, 3.0)) * 0.8;
		float worn = 1.0 - smoothstep(0.0, worn_width + wobble, from_edge);
		worn *= 0.35 + 0.4 * value_noise(p * 0.9);
		col = mix(col, worn_color, clamp(worn, 0.0, 0.75));
	}

	if (snow_cover > 0.0) {
		float drift = fbm3(p * 0.12 + 7.3) * 0.7 + value_noise(p * 1.3) * 0.3;
		float snow = smoothstep(1.0 - snow_cover - 0.12, 1.0 - snow_cover + 0.12, drift);
		if (road_space) {
			// Tyres keep the edge by the road thinner.
			float edge = abs(UV.x) - road_half_width;
			snow *= mix(0.35, 1.0, smoothstep(0.0, worn_width * 1.5, edge));
		}
		col = mix(col, snow_color, snow);
	}

	if (!road_space) {
		col *= 1.0 - cloud_strength * cloud_shadow(p, TIME);
	}

	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
