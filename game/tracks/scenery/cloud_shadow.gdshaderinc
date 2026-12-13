// Soft cloud shadows drifting across the countryside (phase V3). Include
// after res://game/tracks/materials/noise.gdshaderinc.

// 0 in sunshine, 1 under the middle of a cloud's shadow, at world (x, z) `p`.
float cloud_shadow(vec2 p, float time) {
	// Clouds about 60-90 m across, drifting at about 3 m/s.
	vec2 q = (p + vec2(2.6, 1.5) * time) * 0.0105;
	float n = fbm3(q + vec2(13.1, 7.7));
	return smoothstep(0.56, 0.74, n);
}
