shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Underwater light shafts: tall slanted quads, bright at the top and fading
// to nothing at the seabed and at both edges. UV.x runs across a shaft,
// UV.y from the top (0) to the bottom (1). A slow drift in strength, far
// below three changes a second, so nothing flickers.

uniform vec3 ray_color : source_color = vec3(0.7, 0.95, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.22;

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float down = smoothstep(1.0, 0.25, UV.y) * smoothstep(0.0, 0.15, UV.y);
	float drift = 0.75 + 0.25 * sin(TIME * 0.35 + COLOR.r * 6.2831);
	ALBEDO = ray_color * across * across * down * strength * drift;
}
