// Shared procedural noise for the track materials. No textures, so nothing tiles.

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Smooth value noise in 0..1.
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Three octaves, rotated between octaves so no grid shows.
float fbm3(vec2 p) {
	const mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float total = 0.5 * value_noise(p);
	p = rot * p * 2.03;
	total += 0.25 * value_noise(p);
	p = rot * p * 2.01;
	total += 0.125 * value_noise(p);
	return total / 0.875;
}

// Distance to the nearest random point in a unit cell grid (Worley), 0..~1.
float cell_distance(vec2 p, out float id) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float best = 8.0;
	id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = hash22(i + g);
			float d = length(g + o - f);
			if (d < best) {
				best = d;
				id = hash12(i + g + 17.0);
			}
		}
	}
	return best;
}

// Fades fine detail to 0 once it is smaller than a pixel, so it never shimmers.
float detail_fade(vec2 p, float scale) {
	vec2 w = fwidth(p) * scale;
	return clamp(1.5 - max(w.x, w.y) * 2.0, 0.0, 1.0);
}
