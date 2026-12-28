shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Combed and plaited hair as closed surfaces. V runs along the strands.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.05, 0.04, 0.03, 1.0);
uniform float shine : hint_range(0.0, 1.0) = 0.28;

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	float s = texture(albedo_tex, UV).r;
	ALBEDO = tint.rgb * (0.35 + 0.85 * s) * COLOR.r * mix(0.45, 1.0, smoothstep(0.0, 0.8, COLOR.g));
	NORMAL_MAP = texture(normal_tex, UV).xyz;
	NORMAL_MAP_DEPTH = 0.8;
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 0.42 + 0.20 * s;
	SPECULAR = shine;
	LANE_LIGHT_ON_RELIEF;
}
