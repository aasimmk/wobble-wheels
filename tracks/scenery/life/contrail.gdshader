shader_type spatial;
// A jet's contrail (ambient life plan, A4): a long flat ribbon behind the
// tail, white near the jet and fading to nothing at its far end (UV.x 0 to
// 1). Unshaded and steady: its look never changes over time.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength = 0.55;

void fragment() {
	float fade = 1.0 - UV.x;
	ALBEDO = vec3(1.0);
	ALPHA = strength * fade * fade * smoothstep(0.0, 0.03, UV.x) * (1.0 - abs(UV.y * 2.0 - 1.0));
}
