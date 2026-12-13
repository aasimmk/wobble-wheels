shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
// Grass tufts and flowers on the verges, drawn from MultiMeshes.
// Vertex colour is the plant's own colour (sRGB); where UV.x is 1 (flower
// heads) INSTANCE_CUSTOM.rgb replaces it. For tufts INSTANCE_CUSTOM.r is a
// brightness tint. The tips sway a little in the wind.

render_mode cull_disabled;

varying vec3 tint;

void vertex() {
	vec3 own = vertex_color_linear(COLOR.rgb);
	vec3 head = pow(INSTANCE_CUSTOM.rgb, vec3(2.2));
	tint = mix(own * INSTANCE_CUSTOM.r, head, UV.x);
	// Sway: tips move, roots stay put; phase from the instance position.
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = origin.x * 0.35 + origin.z * 0.27;
	float sway = sin(TIME * 1.6 + phase) * 0.06 + sin(TIME * 2.7 + phase * 1.7) * 0.025;
	VERTEX.x += sway * VERTEX.y;
	VERTEX.z += sway * 0.6 * VERTEX.y;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
