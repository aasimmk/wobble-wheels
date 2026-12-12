// Character racers (racers plan, A4): suit, skin, trim, visor, metal, glow
// and accents in one material. Each triangle carries a part id in UV2.x (see
// CharacterModel.Part); trim, metal and accents take the vertex colour.
// Opaque throughout, so it casts shadows; runs on Compatibility too.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.12, 0.71, 0.66, 1.0);
uniform vec4 skin_color : source_color = vec4(0.78, 0.55, 0.37, 1.0);
// Fresnel rim on the suit so a racer separates from the road.
uniform float rim_strength : hint_range(0.0, 1.0) = 0.28;
uniform vec4 glass_tint : source_color = vec4(0.05, 0.08, 0.13, 1.0);
uniform vec4 glass_sky : source_color = vec4(0.55, 0.72, 0.9, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float boost : hint_range(0.0, 1.0) = 0.0;
// Height of the helmet's zigzag stripe in head space (part 7), and its colour.
uniform float pattern_y = 0.3;
uniform vec4 pattern_color : source_color = vec4(0.97, 0.97, 0.95, 1.0);

varying flat float part;
varying vec3 local_pos;

void vertex() {
	part = UV2.x;
	local_pos = VERTEX;
}

void fragment() {
	int id = int(part + 0.5);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 3.0);
	ROUGHNESS = 0.6;
	SPECULAR = 0.5;
	if (id == 7) {
		// Paint with a white zigzag running round the helmet.
		float a = atan(local_pos.x, local_pos.z) / 6.2831853;
		float zig = abs(fract(a * 9.0) * 2.0 - 1.0) - 0.5;
		float d = abs(local_pos.y - pattern_y - zig * 0.07);
		float aa = fwidth(d) * 1.5;
		float stripe = 1.0 - smoothstep(0.028 - aa, 0.028 + aa, d);
		ALBEDO = mix(paint_color.rgb, pattern_color.rgb, stripe);
		ROUGHNESS = 0.3;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.08;
		EMISSION = mix(paint_color.rgb, vec3(1.0), 0.45) * fresnel * rim_strength;
	} else if (id == 0) {
		ALBEDO = paint_color.rgb;
		ROUGHNESS = 0.42;
		EMISSION = mix(paint_color.rgb, vec3(1.0), 0.45) * fresnel * rim_strength;
	} else if (id == 1) {
		ALBEDO = skin_color.rgb;
		ROUGHNESS = 0.7;
		SPECULAR = 0.35;
	} else if (id == 2) {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.6;
	} else if (id == 3) {
		vec3 r = reflect(-VIEW, NORMAL);
		vec3 rw = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
		float sky = smoothstep(-0.2, 0.7, rw.y);
		ALBEDO = glass_tint.rgb;
		ROUGHNESS = 0.08;
		SPECULAR = 0.7;
		EMISSION = glass_sky.rgb * (sky * 0.4) + glass_sky.rgb * fresnel * 0.3;
	} else if (id == 4) {
		ALBEDO = COLOR.rgb;
		METALLIC = 0.8;
		ROUGHNESS = 0.25;
	} else if (id == 5) {
		// Nozzle mouths: a warm glow, brighter under boost. No pulsing.
		ALBEDO = vec3(0.05);
		EMISSION = glow_color.rgb * mix(0.6, 3.5, boost);
	} else {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.35;
		EMISSION = COLOR.rgb * fresnel * rim_strength * 0.5;
	}
}
