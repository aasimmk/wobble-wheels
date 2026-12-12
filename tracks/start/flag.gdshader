shader_type spatial;
// Flags on poles (one MultiMesh). The cloth runs along +X from the pole and
// ripples with a travelling wave that grows toward the free end.
// INSTANCE_CUSTOM: rgb = colour (linear), a = pattern (0 plain, 1 white
// stripe, 2 chequered).
render_mode cull_disabled;

uniform float flag_length = 1.8;
uniform float wave_speed = 5.5;
uniform float wave_length = 1.5;
uniform float wave_amp = 0.16;

varying vec4 flag;

void vertex() {
	flag = INSTANCE_CUSTOM;
	float k = 6.2831 / wave_length;
	float w = clamp(VERTEX.x / flag_length, 0.0, 1.0);
	float arg = TIME * wave_speed - VERTEX.x * k + float(INSTANCE_ID) * 1.7;
	VERTEX.z += sin(arg) * wave_amp * w;
	VERTEX.y -= w * w * 0.08;
	float slope = -cos(arg) * k * wave_amp * w + sin(arg) * wave_amp / flag_length;
	NORMAL = normalize(vec3(-slope, 0.0, 1.0));
}

void fragment() {
	vec3 c = flag.rgb;
	if (flag.a > 1.5) {
		vec2 cell = floor(UV * vec2(6.0, 4.0));
		c = mod(cell.x + cell.y, 2.0) < 0.5 ? vec3(0.015) : vec3(0.9);
	} else if (flag.a > 0.5) {
		c = mix(c, vec3(0.9), step(abs(UV.y - 0.5), 0.14));
	}
	ALBEDO = c;
	ROUGHNESS = 0.75;
}
