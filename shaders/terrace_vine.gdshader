shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "seen.gdshaderinc"

uniform float breeze = 0.0;

void vertex() {
	// A breath passes along each branch before the finer tips turn.
	float top = smoothstep(3.63, 5.7, VERTEX.y);
	float drop = smoothstep(-4.5, -2.0, VERTEX.z) * smoothstep(3.58, 3.92, VERTEX.x);
	float wave = sin(1.08 * breeze + VERTEX.z * 1.88 + VERTEX.x * 1.6);
	float tip = sin(3.12 * breeze + VERTEX.x * 4.3 + VERTEX.z * 4.55);
	VERTEX += vec3(0.046 * wave, 0.021 * tip, 0.026 * wave) * max(top, drop);
}

void fragment() {
	vec3 dye = COLOR.rgb;
	ALBEDO = as_seen(dye);
	EMISSION = dye * 0.09;
	ROUGHNESS = 1.0;
}
