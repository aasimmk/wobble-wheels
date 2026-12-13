// Toy car wheel: chunky tyre with tread blocks, a five-spoke hub and a cap in
// the paint colour. `blur` smears tread and spokes into rings at speed.
// Part ids come from UV2.x (see ToyCarModel.WheelPart).
shader_type spatial;
render_mode cull_back;

uniform vec4 paint_color : source_color = vec4(0.902, 0.224, 0.275, 1.0);
uniform vec4 tyre_color : source_color = vec4(0.1, 0.1, 0.11, 1.0);
uniform vec4 hub_color : source_color = vec4(0.93, 0.94, 0.92, 1.0);
uniform float blur : hint_range(0.0, 1.0) = 0.0;

varying flat float part;
varying vec3 local_pos;

void vertex() {
	part = UV2.x;
	local_pos = VERTEX;
}

void fragment() {
	int id = int(part + 0.5);
	float angle = atan(local_pos.z, local_pos.y);
	float r = length(local_pos.yz);
	if (id == 0) {
		// Tread blocks on the rolling face, sidewall plain.
		float wave = sin(angle * 16.0);
		float aa = fwidth(wave);
		float blocks = smoothstep(-aa, aa, wave);
		float tread = smoothstep(0.3, 0.315, r);
		float shade = mix(1.0, mix(0.55, 1.0, blocks), tread * (1.0 - blur));
		shade = mix(shade, 0.8, tread * blur);
		ALBEDO = tyre_color.rgb * shade;
		ROUGHNESS = 0.85;
	} else if (id == 1) {
		float spoke_wave = cos(angle * 5.0);
		float aa = fwidth(spoke_wave) * 1.5;
		float spokes = smoothstep(0.45 - aa, 0.45 + aa, spoke_wave);
		float window = smoothstep(0.08, 0.09, r) * (1.0 - smoothstep(0.165, 0.175, r));
		float sharp = mix(1.0, spokes, window);
		float rings = 0.04 * sin(r * 140.0);
		float blurred = mix(1.0, 0.5 + rings, window);
		float v = mix(sharp, blurred, blur);
		ALBEDO = mix(vec3(0.08), hub_color.rgb, v);
		ROUGHNESS = 0.35;
		METALLIC = 0.15;
	} else {
		ALBEDO = paint_color.rgb;
		ROUGHNESS = 0.3;
		CLEARCOAT = 1.0;
	}
}
