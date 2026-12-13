shader_type spatial;
// Chevron stripes pointing up the ramp (mesh-local +X), so a jump reads as a jump.

uniform vec3 color_a : source_color = vec3(1.0, 0.56, 0.08);
uniform vec3 color_b : source_color = vec3(1.0, 0.93, 0.62);
uniform float stripes_per_metre = 0.4;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float band = step(0.5, fract((local_pos.x + abs(local_pos.z)) * stripes_per_metre));
	ALBEDO = mix(color_a, color_b, band);
	ROUGHNESS = 0.8;
}
