shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
render_mode unshaded;
// Neon signs and tubes for night cities (Tokyo): the sRGB vertex colour,
// bright enough to feed the glow pass. A slow sweep of brightness across the
// sign (one cycle every `period` seconds, never below 75%) keeps it alive
// without flashing: well under three changes a second (kids rules).

uniform float strength : hint_range(0.0, 4.0) = 2.0;
uniform float period : hint_range(2.0, 20.0) = 6.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float sweep = 0.875 + 0.125 * sin(TAU * (TIME / period) + world_pos.x * 0.05 + world_pos.z * 0.05);
	ALBEDO = vertex_color_linear(COLOR.rgb) * strength * sweep;
}
