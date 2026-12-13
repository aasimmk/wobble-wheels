// Vertex colours in this project are sRGB. Forward+ hands them to the
// shader as stored, so they need converting to linear. The Compatibility
// renderer (Low preset) has already converted them, and converting again
// crushes the dark colours to black (Tokyo's night walls), so it is skipped
// there.
vec3 vertex_color_linear(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return pow(c, vec3(2.2));
#endif
}
