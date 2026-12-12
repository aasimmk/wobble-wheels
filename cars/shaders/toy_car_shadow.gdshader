// Soft contact shadow under a car: a dark rounded-rectangle blob that fades
// out at the edges, so the car never looks like it floats.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform float strength : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec2 p = abs((UV - 0.5) * 2.0);
	float d = pow(pow(p.x, 3.0) + pow(p.y, 3.0), 1.0 / 3.0);
	ALBEDO = vec3(0.0);
	ALPHA = strength * (1.0 - smoothstep(0.3, 1.0, d));
}
