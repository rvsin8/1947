shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
// Strands on small cards: brows, lashes, beards, the short hairs along a hairline.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.05, 0.04, 0.03, 1.0);
uniform float shine : hint_range(0.0, 1.0) = 0.22;

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec4 s = texture(albedo_tex, UV);
	ALBEDO = tint.rgb * (0.45 + 0.75 * s.r) * COLOR.r * mix(0.45, 1.0, smoothstep(0.0, 0.8, COLOR.g));
	// Keep the soft normals set in head.py on both sides of a card.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Far away the strands grow a little, so that a beard does not thin out with distance.
	float far = clamp(max(fwidth(UV.x) * 128.0, fwidth(UV.y) * 256.0) * 0.10, 0.0, 0.30);
	ALPHA = smoothstep(0.30 - far, 0.78 - far, s.a);
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 0.48;
	SPECULAR = shine;
	BACKLIGHT = tint.rgb * 0.35;
	LANE_LIGHT;
}
