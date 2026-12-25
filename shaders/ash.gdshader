shader_type spatial;
render_mode world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// Flakes of ash that come down on the evening of 14 August, turning over as they fall. The box round the
// eye works as in drift.gdshader.

#include "seen.gdshaderinc"

uniform float box = 9.0;
uniform vec3 wind = vec3(0.16, -0.20, 0.09);

varying float near;
varying float pale;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.rgb;
	float kind = INSTANCE_CUSTOM.a;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 at = seed * box + wind * TIME * (0.55 + 0.7 * kind) + 0.30 * vec3(sin(TIME * 0.7 + kind * 40.0), 0.0, cos(TIME * 0.6 + kind * 29.0));
	at = eye + mod(at - eye + box * 0.5, box) - box * 0.5;
	vec3 off = abs(at - eye) / (box * 0.5);
	near = (1.0 - smoothstep(0.75, 1.0, max(off.x, max(off.y, off.z)))) * smoothstep(0.5, 1.2, distance(at, eye));
	float a = TIME * (0.8 + kind) + kind * 50.0;
	float b = TIME * (0.6 + kind * 0.7) + kind * 23.0;
	vec3 across = vec3(cos(a), 0.0, sin(a));
	vec3 up = normalize(vec3(-sin(a) * sin(b), cos(b), cos(a) * sin(b)));
	vec2 corner = UV - 0.5;
	VERTEX = at + (across * corner.x + up * corner.y * 0.7) * (0.008 + 0.014 * kind * kind);
	NORMAL = vec3(0.0, 1.0, 0.0);
	pale = kind;
}

void fragment() {
	vec2 p = UV - 0.5;
	float torn = length(p) + 0.09 * sin(atan(p.y, p.x) * 5.0 + pale * 30.0);
	ALBEDO = as_seen(mix(vec3(0.035, 0.031, 0.029), vec3(0.24, 0.22, 0.20), pale * pale));
	ALPHA = smoothstep(0.48, 0.36, torn) * near * 0.85;
}
