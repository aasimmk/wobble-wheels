shader_type spatial;
// Countdown lamps in the start gantry (one MultiMesh). Each instance's
// INSTANCE_CUSTOM holds the lamp colour (linear rgb) and how lit it is (a),
// set from StartArea.set_lights(). Lit lamps are bright enough to bloom.

uniform float glow_energy : hint_range(0.0, 20.0) = 2.5;

varying vec4 lamp;

void vertex() {
	lamp = INSTANCE_CUSTOM;
}

void fragment() {
	ALBEDO = lamp.rgb;
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
	EMISSION = lamp.rgb * lamp.a * glow_energy;
}
