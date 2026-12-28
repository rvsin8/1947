shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// The small things of assets/meshes/props, as their ORMMaterial3D draws them, in the light of the lanes.
// An engine material cannot ask for that light; keepings.gd puts this in its place where it is reckoned.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

#include "lane_light.gdshaderinc"

void fragment() {
	vec3 orm = texture(orm_tex, UV).rgb;
	ALBEDO = texture(albedo_tex, UV).rgb;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
	SPECULAR = 0.4;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	NORMAL_MAP = texture(normal_tex, UV).xyz;
	LANE_LIGHT_ON_RELIEF;
}
