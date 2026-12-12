shader_type spatial;
// Falling snowflakes (weather and laps plan, A3): soft round dots that face
// the camera and sway gently from side to side as they fall. The sway is a
// sine on each flake's age with its own phase (no turbulence noise), so it
// costs almost nothing and draws the same on the Compatibility renderer.
//
// The particles use ParticleProcessMaterial: INSTANCE_CUSTOM.x is the flake's
// random start angle, used here only as its sway phase, and INSTANCE_CUSTOM.y
// its age as a share of its life. Flakes fade in and out over life_fade of
// their life and fade out near the camera, so none pops or hits the lens.
//
// A flake can have a soft rim of another colour (WeatherDef.rim_color): a
// blue-grey rim keeps it visible over a white floor (Frost Dome). The
// default white rim leaves it plain.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 0.85);
// The flake's rim; the middle is `color`.
uniform vec3 rim_color : source_color = vec3(1.0);
uniform sampler2D dot_texture : filter_linear, hint_default_white;
// Side-to-side wobble, metres.
uniform float sway = 0.5;
// A flake's life, seconds (to turn its age share back into seconds).
uniform float life = 2.4;
// Share of the life over which a flake fades in, and again out.
uniform float life_fade : hint_range(0.0, 0.5) = 0.2;
// Nothing draws nearer than x metres; full strength from y metres.
uniform vec2 near_fade = vec2(2.0, 3.5);

varying float strength;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float age = INSTANCE_CUSTOM.y * life;
	vec3 wobble = vec3(sin(age * 1.6 + phase), 0.0, cos(age * 1.1 + phase * 1.7)) * sway;
	float scale = length(MODEL_MATRIX[0].xyz);
	// Billboard: the camera's own axes at the flake's (swayed) position.
	mat4 world = mat4(INV_VIEW_MATRIX[0] * scale, INV_VIEW_MATRIX[1] * scale,
			INV_VIEW_MATRIX[2] * scale, vec4(MODEL_MATRIX[3].xyz + wobble, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * world;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float share = INSTANCE_CUSTOM.y;
	strength = smoothstep(0.0, life_fade, share) * (1.0 - smoothstep(1.0 - life_fade, 1.0, share));
}

void fragment() {
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = mix(color.rgb, rim_color, smoothstep(0.25, 0.7, r));
	ALPHA = color.a * texture(dot_texture, UV).a * near * strength;
}
