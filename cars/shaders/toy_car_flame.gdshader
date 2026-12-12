// Boost flame behind the exhausts. Additive and unshaded so it glows; the
// mesh is stretched and flickered here in the vertex stage, so the node's
// transform never changes. UV.y runs 0 at the pipe to 1 at the tip.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float boost : hint_range(0.0, 1.0) = 0.0;
uniform vec4 core_color : source_color = vec4(1.0, 0.9, 0.55, 1.0);
uniform vec4 tip_color : source_color = vec4(1.0, 0.35, 0.08, 1.0);
const float PIPE_Z = 1.18;

void vertex() {
	float flicker = 0.85 + 0.15 * sin(TIME * 41.0 + VERTEX.x * 9.0) + 0.08 * sin(TIME * 67.0);
	VERTEX.z = PIPE_Z + (VERTEX.z - PIPE_Z) * boost * flicker;
	VERTEX.xy = mix(vec2(VERTEX.x, 0.24), VERTEX.xy, boost);
}

void fragment() {
	float t = UV.y;
	vec3 color = mix(core_color.rgb, tip_color.rgb, t);
	ALBEDO = color * 3.0 * (1.0 - t * 0.7) * boost;
	ALPHA = 1.0;
}
