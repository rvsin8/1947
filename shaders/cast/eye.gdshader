shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// An eye lies in the shade of its lids. That shade, baked per vertex, is most of what makes it look at somebody.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform float age : hint_range(0.0, 1.0) = 0.0;

#include "res://shaders/lane_light.gdshaderinc"
#include "res://shaders/cast/eyelight.gdshaderinc"

void fragment() {
	vec2 q = UV - vec2(0.5);
	float r = length(q) * 2.0 * 1.75;
	// The iris lies behind the clear front of the eye: seen from the side it shifts.
	vec3 v = normalize(VIEW);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	vec2 slide = vec2(dot(v, t), dot(v, cross(NORMAL, t)));
	float inside = 1.0 - smoothstep(0.30, 0.46, r);
	vec3 c = texture(albedo_tex, UV - vec2(slide.x, -slide.y) * 0.010 * inside).rgb;
	// With the years a pale ring comes round the iris and the white yellows.
	c = mix(c, vec3(0.34, 0.33, 0.33), age * 0.55 * smoothstep(0.32, 0.41, r) * (1.0 - smoothstep(0.42, 0.47, r)));
	c = mix(c, c * vec3(0.93, 0.84, 0.70), age * smoothstep(0.44, 0.50, r));
	float shade = smoothstep(0.05, 0.75, COLOR.g);
	ALBEDO = c * mix(vec3(0.26, 0.17, 0.14), vec3(0.92), shade);
	AO = mix(0.50, 1.0, shade);
	AO_LIGHT_AFFECT = 0.55;
	ROUGHNESS = mix(0.09, 0.22, smoothstep(0.44, 0.60, r));
	SPECULAR = 0.55 * mix(0.45, 1.0, shade);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	EMISSION = (ALBEDO * from_the_child(VERTEX, NORMAL) * 0.75 + vec3(0.92, 0.96, 1.0) * in_the_eye(VERTEX, NORMAL) * 1.5 * shade) * shade_now();
#endif
	LANE_LIGHT;
}
