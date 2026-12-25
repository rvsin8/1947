shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled;
// Moths round a lamp, each on its own crooked way. INSTANCE_CUSTOM: chance for each.

#include "seen.gdshaderinc"

varying float lit;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec3 lamp = MODEL_MATRIX[3].xyz;
	float t = TIME * (1.3 + c.r * 1.6) + c.g * 40.0;
	float far = 0.13 + 0.20 * c.b + 0.07 * sin(t * 1.7 + c.r * 9.0);
	vec3 at = lamp + vec3(cos(t) * far, 0.10 * sin(t * 2.3 + c.g * 7.0) + 0.05 * sin(t * 5.1), sin(t * 1.1 + c.b) * far);
	float beat = abs(sin(TIME * 34.0 + c.r * 50.0));
	vec2 corner = UV - 0.5;
	vec3 across = normalize(vec3(-sin(t), 0.25, cos(t)));
	vec3 along = normalize(vec3(cos(t), 0.4 * sin(t * 2.0), sin(t)));
	VERTEX = at + across * corner.x * 0.021 * (0.35 + 0.65 * beat) + along * corner.y * 0.012 + vec3(0.0, abs(corner.x) * 0.012 * (1.0 - beat), 0.0);
	lit = 1.0 / (1.0 + 30.0 * far * far);
}

void fragment() {
	vec2 p = abs(UV - 0.5);
	if (p.x * 0.9 + abs(p.y - p.x * 0.5) * 1.5 > 0.45) {
		discard;
	}
	ALBEDO = as_seen(vec3(0.62, 0.42, 0.22) * lit);
}
