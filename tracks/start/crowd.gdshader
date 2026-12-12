shader_type spatial;
// Spectators in the grandstand (one MultiMesh, no skeletons). Vertex colour
// marks the part: red = shirt, green = arm, blue = head, black = trousers.
// INSTANCE_CUSTOM: rgb = shirt colour (linear), a = random phase 0..1.

uniform vec4 trouser_color : source_color = vec4(0.27, 0.3, 0.4, 1.0);
uniform vec4 skin_light : source_color = vec4(0.98, 0.84, 0.72, 1.0);
uniform vec4 skin_mid : source_color = vec4(0.84, 0.63, 0.45, 1.0);
uniform vec4 skin_dark : source_color = vec4(0.5, 0.33, 0.22, 1.0);
uniform float wave_speed = 7.0;
uniform float hop_height = 0.14;

varying vec3 part_color;

void vertex() {
	vec4 data = INSTANCE_CUSTOM;
	float phase = data.a * 6.2831;
	if (COLOR.g > 0.5) {
		// Arms swing about the shoulder, from straight up to well out.
		float side = sign(VERTEX.x);
		vec2 pivot = vec2(side * 0.28, 0.94);
		float angle = -side * (0.35 + 0.4 * sin(TIME * wave_speed + phase));
		float c = cos(angle);
		float s = sin(angle);
		vec2 d = VERTEX.xy - pivot;
		VERTEX.xy = pivot + vec2(d.x * c - d.y * s, d.x * s + d.y * c);
		NORMAL.xy = vec2(NORMAL.x * c - NORMAL.y * s, NORMAL.x * s + NORMAL.y * c);
	}
	// Excited little hops, each fan on their own beat.
	float hop = max(sin(TIME * 3.3 + phase * 5.0), 0.0);
	VERTEX.y += hop * hop * hop_height;

	float pick = fract(data.a * 7.0);
	vec3 skin = pick < 0.4 ? skin_light.rgb : (pick < 0.75 ? skin_mid.rgb : skin_dark.rgb);
	float shirt = max(COLOR.r, COLOR.g);
	part_color = trouser_color.rgb;
	part_color = mix(part_color, data.rgb, shirt);
	part_color = mix(part_color, skin, COLOR.b);
}

void fragment() {
	ALBEDO = part_color;
	ROUGHNESS = 0.8;
}
