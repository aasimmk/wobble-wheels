shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
// Scenery props drawn from PropScatter MultiMeshes (trees, bushes, flowers).
// Vertex colour is the prop's own colour (sRGB). Where UV.x is 1 (foliage)
// INSTANCE_CUSTOM.rgb (linear) multiplies it, so each tree gets its own
// shade; INSTANCE_CUSTOM.a is a 0..1 phase for the sway. UV.y above 0 marks
// self-lit parts (neon signs, lit windows at night), which glow with their
// own colour times `glow`; it never changes over time, so it cannot flash.

uniform float sway = 0.0;
uniform float glow = 2.2;

varying vec3 tint;
varying float lit;

void vertex() {
	vec3 own = vertex_color_linear(COLOR.rgb);
	tint = mix(own, own * INSTANCE_CUSTOM.rgb, UV.x);
	lit = UV.y;
	if (sway > 0.0) {
		// Foliage leans with the wind; trunks and roots stay put.
		vec3 origin = MODEL_MATRIX[3].xyz;
		float phase = INSTANCE_CUSTOM.a * 6.2831 + origin.x * 0.05 + origin.z * 0.04;
		float s = sin(TIME * 0.9 + phase) * 0.7 + sin(TIME * 2.1 + phase * 1.3) * 0.3;
		float lift = max(VERTEX.y - 1.0, 0.0) * UV.x;
		VERTEX.x += s * sway * lift;
		VERTEX.z += s * sway * 0.5 * lift;
	}
}

void fragment() {
	ALBEDO = tint;
	EMISSION = tint * lit * glow;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
