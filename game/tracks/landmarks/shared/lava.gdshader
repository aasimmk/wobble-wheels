shader_type spatial;
render_mode unshaded;
// Lava for the Volcano world: scenery only, always behind the walls or under
// a stone bridge, never on the road. Slow flowing crust over a glowing core.
// UV.x runs from 0 at the banks to 1 in the middle of the channel. The glow
// drifts slowly and never pulses, so it cannot flash (kids rules).

#include "res://game/tracks/materials/noise.gdshaderinc"

uniform vec3 core : source_color = vec3(1.0, 0.62, 0.12);
uniform vec3 hot : source_color = vec3(0.98, 0.3, 0.06);
uniform vec3 crust : source_color = vec3(0.22, 0.09, 0.07);
uniform float strength : hint_range(0.0, 4.0) = 1.6;
uniform vec2 flow = vec2(0.35, 0.12);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * 0.18;
	float n = value_noise(p + TIME * flow * 0.2) * 0.65 + value_noise(p * 2.7 - TIME * flow * 0.31) * 0.35;
	// Crust plates float on the lava, thicker near the banks.
	float plates = smoothstep(0.52, 0.7, n + (1.0 - UV.x) * 0.25);
	vec3 molten = mix(hot, core, smoothstep(0.25, 0.75, n) * smoothstep(0.0, 0.6, UV.x));
	ALBEDO = mix(molten * strength, crust, plates);
}
