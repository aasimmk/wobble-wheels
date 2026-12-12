// Toy car body, driver and lights in one material. Each triangle carries a
// part id in UV2.x (see ToyCarModel.Part); trim parts take their colour from
// the vertex colour. Opaque throughout, so it casts shadows and gets SSAO.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.902, 0.224, 0.275, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.945, 0.98, 0.933, 1.0);
uniform float stripe_amount : hint_range(0.0, 1.0) = 1.0;
// Fresnel rim on the paint so the car separates from the road.
uniform float rim_strength : hint_range(0.0, 1.0) = 0.28;
uniform vec4 glass_tint : source_color = vec4(0.05, 0.08, 0.13, 1.0);
uniform vec4 glass_sky : source_color = vec4(0.55, 0.72, 0.9, 1.0);
uniform vec4 headlight_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float headlight_energy = 2.2;
uniform vec4 taillight_color : source_color = vec4(1.0, 0.03, 0.02, 1.0);
uniform float brake : hint_range(0.0, 1.0) = 0.0;
// Centre and radius of the driver's helmet in model space (ToyCarModel).
uniform vec3 helmet_center = vec3(0.0, 0.99, 0.14);
uniform vec4 boost_color : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform float boost : hint_range(0.0, 1.0) = 0.0;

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
	bool visor = false;
	if (id == 7) {
		// Helmet: paint with a dark visor band across the front.
		vec3 d = normalize(local_pos - helmet_center);
		float aa = fwidth(d.z) + fwidth(d.y);
		float band = smoothstep(-0.42 + aa, -0.42 - aa, d.z)
				* smoothstep(-0.32 - aa, -0.32 + aa, d.y) * smoothstep(0.42 + aa, 0.42 - aa, d.y);
		visor = band > 0.5;
		id = visor ? 2 : 0;
	}
	if (id == 0) {
		// Paint: glossy base under a clear coat, twin stripes along the top.
		vec3 color = paint_color.rgb;
		float ax = abs(local_pos.x);
		float aa = fwidth(ax) * 1.5;
		float stripe = smoothstep(0.045 - aa, 0.045 + aa, ax) * (1.0 - smoothstep(0.1 - aa, 0.1 + aa, ax));
		stripe *= step(0.6, local_pos.y) * stripe_amount;
		color = mix(color, stripe_color.rgb, stripe);
		ALBEDO = color;
		ROUGHNESS = 0.3;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.06;
		EMISSION = mix(paint_color.rgb, vec3(1.0), 0.45) * fresnel * rim_strength;
	} else if (id == 1) {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.55;
	} else if (id == 2) {
		// Glass: dark tint plus a fake sky reflection, brighter where the
		// reflected ray points up, and a soft diagonal highlight band.
		vec3 r = reflect(-VIEW, NORMAL);
		vec3 rw = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
		float sky = smoothstep(-0.2, 0.7, rw.y);
		float band = local_pos.x * 1.4 + local_pos.y * 2.0;
		float streak = smoothstep(0.08, 0.0, abs(fract(band) - 0.5) - 0.08);
		ALBEDO = glass_tint.rgb;
		ROUGHNESS = 0.08;
		SPECULAR = 0.7;
		EMISSION = glass_sky.rgb * (sky * 0.35 + streak * 0.18) + glass_sky.rgb * fresnel * 0.25;
	} else if (id == 3) {
		ALBEDO = headlight_color.rgb;
		EMISSION = headlight_color.rgb * headlight_energy;
	} else if (id == 4) {
		ALBEDO = taillight_color.rgb * mix(0.45, 1.0, brake);
		ROUGHNESS = 0.2;
		EMISSION = taillight_color.rgb * (0.35 + brake * 1.6);
	} else if (id == 5) {
		ALBEDO = vec3(0.04);
		EMISSION = mix(vec3(0.03), boost_color.rgb * 5.0, boost);
	} else {
		ALBEDO = COLOR.rgb;
		METALLIC = 0.8;
		ROUGHNESS = 0.25;
	}
}
