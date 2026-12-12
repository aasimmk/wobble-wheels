shader_type canvas_item;
// Speed lines streaking out at the edges of one player's view (visual polish
// plan V4). Cheap: no texture reads, a handful of maths per pixel, and the
// node is hidden whenever intensity is 0.

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
// Width / height of the player's view, so the rays are evenly spread.
uniform float aspect = 1.7778;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 0.55);
// Number of angular cells round the screen; about half hold a line.
uniform float rays = 110.0;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 centred = UV - 0.5;
	vec2 p = centred * vec2(aspect, 1.0);
	float cell = (atan(p.y, p.x) / TAU + 0.5) * rays;
	float id = floor(cell);
	float h = hash(id);
	float h2 = hash(id + 31.7);
	// Thin line down the middle of each angular cell.
	float across = 1.0 - abs(fract(cell) - 0.5) * 2.0;
	float line = smoothstep(0.6, 1.0, across);
	// A dash running outwards along the ray.
	float r = length(p);
	float phase = fract(r * 1.3 - TIME * (1.4 + h2 * 1.6) + h);
	float dash = smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.12, 0.55, phase));
	// Only near the edges of the view (an ellipse that fits it), never the middle.
	float edge = smoothstep(0.62, 1.15, length(centred * 2.0));
	float present = step(0.45, h);
	COLOR = vec4(line_color.rgb, line_color.a * line * dash * edge * present * intensity);
}
