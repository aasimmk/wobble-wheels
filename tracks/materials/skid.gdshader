shader_type spatial;
// Skid-mark segments drawn from one MultiMesh. INSTANCE_CUSTOM.r holds the
// time (seconds, the `now` clock) the segment was laid; it fades out over
// `fade_seconds`. The quad's UV.x runs across the tyre track.

render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 mark_color : source_color = vec3(0.12, 0.11, 0.11);
uniform float opacity : hint_range(0.0, 1.0) = 0.55;
uniform float now = 0.0;
uniform float fade_seconds = 20.0;

varying float age;

void vertex() {
	age = now - INSTANCE_CUSTOM.r;
}

void fragment() {
	float life = 1.0 - clamp(age / fade_seconds, 0.0, 1.0);
	// Soft edges across the tyre track.
	float across = 1.0 - smoothstep(0.6, 1.0, abs(UV.x * 2.0 - 1.0));
	ALBEDO = mark_color;
	ALPHA = opacity * life * life * across;
}
