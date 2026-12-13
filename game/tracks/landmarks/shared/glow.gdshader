shader_type spatial;
#include "res://game/tracks/materials/vertex_color.gdshaderinc"
render_mode unshaded;
// Self-lit vertex colours for signs, billboards, lit windows and glowing
// ice: the mesh's sRGB vertex colour times `strength`. Above 1 it feeds the
// glow pass. Nothing animates, so it never flashes.

uniform float strength : hint_range(0.0, 4.0) = 1.3;

void fragment() {
	// Vertex colours are stored as sRGB; the shader works in linear.
	ALBEDO = vertex_color_linear(COLOR.rgb) * strength;
}
