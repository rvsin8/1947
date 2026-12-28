shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, sss_mode_skin;
// Faces, necks, hands and feet of the cast. COLOR.g is how open a point lies to the sky (baked in assemble.py).
// Limbs carry their colour in the vertices instead, and their openness in COLOR.a.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap;  // green: roughness, blue: how thin the flesh is
uniform sampler2D grain_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool limb = false;
uniform float relief : hint_range(0.0, 3.0) = 1.0;
uniform float warmth : hint_range(0.0, 1.0) = 0.5;

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec3 c;
	float open;
	float thin = 0.0;
	if (limb) {
		// OpenGL adds up its light in the colours of the screen (folk.gdshader does the same). Along an outline the
		// samples of one point lie beyond the triangle, and there a colour can come out below nought, whose
		// power is no number at all: the skin's soft light made black squares of such points.
		c = OUTPUT_IS_SRGB ? COLOR.rgb : pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
		open = clamp(COLOR.a, 0.0, 1.0);
		ROUGHNESS = 0.62;
		NORMAL_MAP = texture(grain_tex, UV).xyz;
		NORMAL_MAP_DEPTH = 0.16 * relief;
		thin = 0.25;
	} else {
		c = texture(albedo_tex, UV).rgb;
		c = mix(vec3(0.045, 0.010, 0.008), c, smoothstep(0.15, 0.75, COLOR.r));
		open = clamp(COLOR.g, 0.0, 1.0);
		vec3 orm = texture(rough_tex, UV).rgb;
		ROUGHNESS = orm.g;
		thin = orm.b;
		NORMAL_MAP = texture(normal_tex, UV).xyz;
		NORMAL_MAP_DEPTH = relief;
	}
	// Light that reaches into folds has been through skin or come off earth, so it is warm.
	ALBEDO = c * mix(vec3(0.74, 0.50, 0.40), vec3(1.0), smoothstep(0.0, 0.85, open));
	AO = open;
	AO_LIGHT_AFFECT = 0.30;
	SPECULAR = 0.40;
	SSS_STRENGTH = 0.55 * warmth + 0.35 * thin;
	BACKLIGHT = vec3(0.42, 0.10, 0.045) * (0.18 + 0.82 * thin) * warmth * open;
	LANE_LIGHT_ON_RELIEF;
}
