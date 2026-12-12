shader_type spatial;
// The inside of an arena dome (arena plan, A3): pale panels between darker
// ribs that meet at the top, and a soft glow toward the crown where the
// skylights are. Drawn from inside, so front faces are culled, and unshaded,
// since the sun would only light its outside.
render_mode cull_front, unshaded;

uniform vec3 panel_color : source_color = vec3(0.87, 0.91, 0.94);
uniform vec3 rib_color : source_color = vec3(0.56, 0.64, 0.72);
uniform float ribs = 24.0;
uniform float rings = 6.0;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float angle = atan(local_pos.z, local_pos.x) / 6.2831 + 0.5;
	float height = clamp(local_pos.y, 0.0, 1.0);
	float a = fract(angle * ribs);
	float r = fract(height * rings);
	float rib = 1.0 - smoothstep(0.03, 0.07, min(a, 1.0 - a)) * smoothstep(0.03, 0.07, min(r, 1.0 - r));
	vec3 col = mix(panel_color, rib_color, rib * (1.0 - smoothstep(0.85, 0.95, height)));
	col *= 0.7 + 0.3 * height;
	col = mix(col, vec3(1.0), smoothstep(0.75, 1.0, height) * 0.35);
	ALBEDO = col;
}
