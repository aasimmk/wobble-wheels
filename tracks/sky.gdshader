shader_type sky;
// Stylised sky: a three-stop gradient, soft painted clouds that drift
// slowly, and a sun disc with a warm halo. Cheap enough for split-screen:
// the clouds are two octaves of value noise, evaluated once per sky pixel.
//
// Night and space extras, all off by default so the daytime worlds pay
// nothing (WorldTheme.sky_params turns them on): twinkle-free stars, a
// planet hanging in the sky with a lit side and soft rim, and slow-drifting
// northern-light curtains. Nothing flashes: stars hold still and the
// curtains move over tens of seconds.

uniform vec3 top_color : source_color = vec3(0.24, 0.55, 0.96);
uniform vec3 horizon_color : source_color = vec3(0.78, 0.9, 1.0);
uniform vec3 ground_color : source_color = vec3(0.55, 0.68, 0.5);
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shade : source_color = vec3(0.78, 0.84, 0.95);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.45;
uniform float cloud_speed = 0.004;
uniform vec3 sun_tint : source_color = vec3(1.0, 0.95, 0.82);
uniform float sun_size : hint_range(0.001, 0.1) = 0.025;
uniform float halo_strength : hint_range(0.0, 2.0) = 0.6;

// Stars: share of sky cells holding a star (0 = none) and how bright.
uniform float star_amount : hint_range(0.0, 1.0) = 0.0;
uniform float star_brightness : hint_range(0.0, 4.0) = 1.5;
// A planet: direction it hangs in, angular radius (0 = none), two surface
// colours (sea and land) and its rim glow.
uniform vec3 planet_dir = vec3(0.4, 0.45, -0.8);
uniform float planet_size : hint_range(0.0, 0.5) = 0.0;
uniform vec3 planet_sea : source_color = vec3(0.2, 0.45, 0.85);
uniform vec3 planet_land : source_color = vec3(0.35, 0.7, 0.35);
uniform vec3 planet_rim : source_color = vec3(0.6, 0.8, 1.0);
// Northern lights: strength (0 = none) and the two curtain colours.
uniform float aurora_strength : hint_range(0.0, 2.0) = 0.0;
uniform vec3 aurora_low : source_color = vec3(0.2, 0.95, 0.6);
uniform vec3 aurora_high : source_color = vec3(0.55, 0.35, 0.95);
// Underwater: the rippling sea surface seen from below, bright where the
// light comes through (0 = none). Slow and soft, never flickering.
uniform float water_surface : hint_range(0.0, 1.0) = 0.0;
uniform vec3 surface_light : source_color = vec3(0.75, 0.95, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float clouds(vec2 p) {
	float n = value_noise(p) * 0.65 + value_noise(p * 2.3 + 7.1) * 0.35;
	return smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.22, n);
}

void sky() {
	vec3 dir = EYEDIR;
	float h = dir.y;
	// Gradient: horizon band widens toward the bottom, deep blue overhead.
	vec3 col = mix(horizon_color, top_color, smoothstep(0.0, 0.55, h));
	col = mix(col, ground_color, smoothstep(0.0, -0.12, h));

	if (h > 0.02) {
		// Project onto a flat cloud layer so clouds shrink toward the horizon.
		vec2 uv = dir.xz / (h + 0.12) * 1.6;
		// TIME wraps every hour; this speed divides that cleanly into whole cells.
		uv += vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float c = clouds(uv);
		float lit = clouds(uv + vec2(0.04, 0.04));
		vec3 cloud = mix(cloud_color, cloud_shade, clamp(c - lit + 0.3, 0.0, 1.0));
		col = mix(col, cloud, c * smoothstep(0.02, 0.18, h) * 0.9);
	}

	if (star_amount > 0.0 && h > 0.0) {
		// Stars on a grid of direction cells; one dot per lucky cell.
		vec2 cell_uv = vec2(atan(dir.x, dir.z), asin(clamp(h, -1.0, 1.0))) * 110.0;
		vec2 cell = floor(cell_uv);
		float lucky = step(1.0 - star_amount * 0.12, hash(cell));
		vec2 centre = cell + 0.25 + 0.5 * vec2(hash(cell + 3.1), hash(cell + 7.7));
		float dot_ = 1.0 - smoothstep(0.06, 0.2, length(cell_uv - centre));
		float shine = star_brightness * (0.4 + 0.6 * hash(cell + 11.3));
		col += vec3(dot_ * lucky * shine) * smoothstep(0.0, 0.12, h);
	}

	if (aurora_strength > 0.0 && h > 0.04) {
		// Two wavy curtains: bright at the bottom edge, fading upward.
		vec2 sky_uv = dir.xz / (h + 0.25);
		float t = TIME * 0.02;
		float glow = 0.0;
		float top = 0.0;
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			float wave = sky_uv.x * (1.1 + fk * 0.4) + value_noise(vec2(sky_uv.x * 1.3 + t + fk * 5.0, fk)) * 2.4;
			float band_y = 0.7 + fk * 0.55 + sin(wave) * 0.25;
			float d = sky_uv.y - band_y;
			float curtain = smoothstep(-0.05, 0.0, d) * exp(-max(d, 0.0) * 2.2);
			curtain *= 0.55 + 0.45 * value_noise(vec2(sky_uv.x * 9.0 + t * 3.0, fk * 4.0));
			glow += curtain;
			top += curtain * clamp(d * 1.5, 0.0, 1.0);
		}
		vec3 aurora = mix(aurora_low, aurora_high, clamp(top / max(glow, 0.001), 0.0, 1.0));
		col += aurora * glow * aurora_strength * smoothstep(0.04, 0.2, h);
	}

	if (planet_size > 0.0) {
		vec3 pdir = normalize(planet_dir);
		float d = acos(clamp(dot(dir, pdir), -1.0, 1.0));
		if (d < planet_size * 1.25) {
			// Local disc coordinates, so the land patches stick to the planet.
			vec3 right = normalize(cross(pdir, vec3(0.0, 1.0, 0.0)));
			vec3 up = cross(right, pdir);
			vec2 disc = vec2(dot(dir - pdir, right), dot(dir - pdir, up)) / planet_size;
			float r = length(disc);
			float land = smoothstep(0.48, 0.55, value_noise(disc * 3.0 + 4.0) * 0.7 + value_noise(disc * 7.0) * 0.3);
			vec3 surface = mix(planet_sea, planet_land, land);
			float cloud = smoothstep(0.6, 0.75, value_noise(disc * 5.0 + 9.0));
			surface = mix(surface, vec3(1.0), cloud * 0.7);
			// Lit from the upper left; the night side stays a deep blue.
			float lit = clamp(dot(normalize(vec3(disc, sqrt(max(1.0 - r * r, 0.0)))), normalize(vec3(-0.6, 0.5, 0.6))), 0.0, 1.0);
			surface *= 0.18 + 0.95 * lit;
			float body = 1.0 - smoothstep(0.97, 1.0, r);
			float rim = exp(-abs(r - 1.0) * 14.0) * 0.8;
			col = mix(col, surface, body);
			col += planet_rim * rim;
		}
	}

	if (water_surface > 0.0 && h > 0.05) {
		// Cells of light on the underside of the waves (caustic-like), drifting slowly.
		vec2 uv = dir.xz / (h + 0.05) * 2.4;
		float t = TIME * 0.05;
		float n = value_noise(uv + vec2(t, t * 0.6)) * 0.6 + value_noise(uv * 2.1 - vec2(t * 0.8, t)) * 0.4;
		float ripple = smoothstep(0.45, 0.8, n);
		float overhead = smoothstep(0.05, 0.6, h);
		col = mix(col, surface_light, ripple * overhead * water_surface * 0.6);
		col += surface_light * pow(max(h, 0.0), 6.0) * water_surface * 0.35;
	}

	// Sun disc and a soft halo around it (only the first directional light).
	if (LIGHT0_ENABLED) {
		float d = distance(dir, LIGHT0_DIRECTION);
		float disc = 1.0 - smoothstep(sun_size * 0.8, sun_size, d);
		float halo = exp(-d * 6.0) * halo_strength;
		col += sun_tint * (disc * 4.0 + halo * 0.5);
	}
	COLOR = col;
}
