shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back;
#include "seen.gdshaderinc"

// The lines between insulators are 11 mm across. Spread a subpixel line
// over adjacent samples, keeping the falloff perpendicular to the wire.
varying float edge;
varying float width_px;

void vertex() {
	vec3 eye = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 axis = mat3(MODELVIEW_MATRIX) * TANGENT;
	vec3 across = normalize(cross(eye, axis) + vec3(1e-7));
	float pixel = 2.0 * max(-eye.z, 0.01) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float radius = max(0.0055, 1.55 * pixel);
	VERTEX += NORMAL * (radius - 0.0055);
	edge = dot(mat3(MODELVIEW_MATRIX) * NORMAL, across) * radius / pixel;
	width_px = 0.0055 / pixel;
}

void fragment() {
	ALBEDO = as_seen(vec3(0.025, 0.020, 0.017));
	ALPHA = (1.0 - smoothstep(max(width_px - 0.6, 0.0), width_px + 0.85, abs(edge))) * clamp(2.3 * width_px, 0.32, 1.0);
}
