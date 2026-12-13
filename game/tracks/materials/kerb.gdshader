shader_type spatial;
// Red-and-white kerb stripes along the inside of tight corners. The mesh UV
// is (0..1 across the kerb, metres along the lap).

uniform vec3 color_a : source_color = vec3(0.75, 0.25, 0.2);
uniform vec3 color_b : source_color = vec3(0.95, 0.94, 0.9);
uniform float stripe_length = 1.5;

void fragment() {
	float s = UV.y / stripe_length;
	float aa = fwidth(s) + 0.001;
	float t = fract(s);
	float stripe = smoothstep(0.5 - aa, 0.5 + aa, t) - smoothstep(1.0 - 2.0 * aa, 1.0, t);
	vec3 col = mix(color_b, color_a, clamp(stripe, 0.0, 1.0));
	// A thin darker lip on the road side.
	col *= 0.85 + 0.15 * smoothstep(0.0, 0.12, UV.x);
	ALBEDO = col;
	ROUGHNESS = 0.55;
}
