shader_type spatial;
// The arena crowd painted flat on a band along each tier (arena plan, A3):
// the Low quality stand-in for the waving figures, one draw call for the
// whole bowl. Each seat is a rounded body and a round head in a shirt colour
// picked per seat; the gaps are cut out. Nothing moves, so nothing flickers.
// UV: (metres along the tier, 0 at the band's top .. 1 at its bottom).

uniform float seat_spacing = 0.8;
uniform float empty_share : hint_range(0.0, 0.6) = 0.12;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float cell = floor(UV.x / seat_spacing);
	vec2 local = vec2(fract(UV.x / seat_spacing) - 0.5, UV.y);
	float h = hash(vec2(cell, COLOR.r * 17.0));
	float shift = (hash(vec2(cell, 4.0)) - 0.5) * 0.12;
	// Head: a circle near the top; body: a rounded block below it.
	float head = length(vec2(local.x + shift, (local.y - 0.25) * 1.6)) - 0.2;
	vec2 b = abs(vec2(local.x + shift, local.y - 0.68)) - vec2(0.24, 0.3);
	float body = length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 0.06;
	float person = min(head, body);
	if (person > 0.0 || h < empty_share) {
		discard;
	}
	float pick = hash(vec2(cell, 9.0 + COLOR.r * 5.0));
	vec3 shirt = 0.5 + 0.45 * cos(6.2831 * (pick + vec3(0.0, 0.33, 0.67)));
	float tone = hash(vec2(cell, 2.0));
	vec3 skin = tone < 0.4 ? vec3(0.98, 0.84, 0.72) : (tone < 0.75 ? vec3(0.84, 0.63, 0.45) : vec3(0.5, 0.33, 0.22));
	ALBEDO = head < body ? skin : shirt;
	ROUGHNESS = 0.85;
}
