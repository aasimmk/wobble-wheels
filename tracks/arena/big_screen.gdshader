shader_type spatial;
// The arena's big screen (arena plan, A3): a looping picture of a monster
// truck jumping over a dirt hump, in soft flat colours. No text and no
// flashing: the truck glides along a smooth arc, lands with a gentle squash
// and drives off, and the loop restarts with the truck off screen.
// UV: (0 left .. 1 right, 0 top .. 1 bottom) as seen from the floor.
render_mode unshaded;

uniform vec3 sky : source_color = vec3(0.56, 0.79, 0.9);
uniform vec3 ground : source_color = vec3(0.71, 0.4, 0.23);
uniform vec3 truck : source_color = vec3(0.96, 0.64, 0.38);
uniform vec3 wheel : source_color = vec3(0.17, 0.18, 0.23);
uniform float loop_seconds = 6.0;
uniform float brightness = 0.85;

float sd_box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 uv = vec2(UV.x * 16.0 / 9.0, 1.0 - UV.y);
	float t = fract(TIME / loop_seconds);
	// Ground with a hump in the middle.
	float hump = 0.16 * exp(-pow((uv.x - 0.89) / 0.22, 2.0));
	float ground_y = 0.22 + hump;
	vec3 col = mix(sky, sky * 1.15, uv.y);
	// Soft stands along the horizon.
	col = mix(col, sky * 0.72, step(uv.y, 0.4 + 0.02 * sin(uv.x * 40.0)) * step(0.3, uv.y));
	col = mix(col, ground, step(uv.y, ground_y));
	// The truck: x runs across the screen; y follows the hump, then a smooth arc.
	float x = mix(-0.4, 2.2, t);
	float base = 0.22 + 0.16 * exp(-pow((x - 0.89) / 0.22, 2.0));
	float launch = 0.89;
	float land = 1.5;
	float air = clamp((x - launch) / (land - launch), 0.0, 1.0);
	float y = x > launch && x < land ? mix(0.38, 0.22, air) + 0.3 * sin(air * 3.14159) : base;
	float squash = 1.0 - 0.12 * exp(-pow((x - land) / 0.05, 2.0));
	vec2 p = uv - vec2(x, y);
	float tilt = x > launch && x < land ? (0.5 - air) * 0.5 : 0.0;
	p = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * p;
	p.y /= squash;
	float body = sd_box(p - vec2(0.0, 0.17), vec2(0.15, 0.05)) - 0.02;
	float cab = sd_box(p - vec2(-0.02, 0.25), vec2(0.07, 0.04)) - 0.015;
	float wheels = min(length(p - vec2(-0.1, 0.07)), length(p - vec2(0.1, 0.07))) - 0.07;
	col = mix(col, truck, step(min(body, cab), 0.0));
	col = mix(col, sky * 1.2, step(sd_box(p - vec2(0.0, 0.26), vec2(0.04, 0.025)), 0.0));
	col = mix(col, wheel, step(wheels, 0.0));
	// A dark frame line round the picture.
	float edge = min(min(UV.x, 1.0 - UV.x) * 16.0, min(UV.y, 1.0 - UV.y) * 9.0);
	col *= smoothstep(0.0, 0.15, edge);
	ALBEDO = col * brightness;
}
