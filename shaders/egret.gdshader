shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

// Pigment alpha marks the wing. Rotate the wrist about the elbow and
// carry the outer primaries through a fraction later on each stroke.
mat2 beat(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
	if (COLOR.a < 0.75) {
		float x = abs(VERTEX.x);
		float side = sign(VERTEX.x);
		float elbow = min(0.264, x - 0.018);
		float wrist = INSTANCE_CUSTOM.y * smoothstep(0.265, 0.573, x);
		mat2 turn = beat(INSTANCE_CUSTOM.x);
		vec2 pos = turn * vec2(elbow, 0.0) + turn * beat(wrist) * vec2(max(0.0, x - 0.282), VERTEX.y - 0.034);
		VERTEX.xy = vec2((pos.x + 0.018) * side, pos.y + 0.034);
		NORMAL.xy = beat(side * (INSTANCE_CUSTOM.x + wrist)) * NORMAL.xy;
	}
}

#include "seen.gdshaderinc"

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = as_seen(COLOR.rgb);
	EMISSION = as_seen(COLOR.rgb * 0.115);
	BACKLIGHT = vec3(0.79, 0.64, 0.36) * COLOR.rgb;
	ROUGHNESS = 1.0;
}
