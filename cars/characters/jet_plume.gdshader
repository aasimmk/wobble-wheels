// Soft jet plume under a jetpack's nozzles (racers plan, A7, F5): an
// additive gradient from a warm core to a clear tip. No flicker or pulse,
// so it never counts as a flash. UV.y runs 0 at the nozzle to 1 at the tip.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength : hint_range(0.0, 1.0) = 0.5;
uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.65, 1.0);
uniform vec4 tip_color : source_color = vec4(1.0, 0.45, 0.15, 1.0);

void fragment() {
	float t = UV.y;
	float fade = (1.0 - t) * (1.0 - t);
	ALBEDO = mix(core_color.rgb, tip_color.rgb, t) * fade * strength * 1.6;
	ALPHA = 1.0;
}
