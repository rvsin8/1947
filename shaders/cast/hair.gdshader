shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
// Strands on small cards: brows, lashes, beards, the short hairs along a hairline.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.05, 0.04, 0.03, 1.0);
uniform float shine : hint_range(0.0, 1.0) = 0.22;
uniform bool baked = false;  // The compact figures carry the colour in their corners, as on the screen.

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec4 s = texture(albedo_tex, UV);
	// No hair is black: even the darkest gives back three or four parts in a hundred, and that is what draws the single strand.
	ALBEDO = (tint.rgb * 1.5 + vec3(0.011, 0.0075, 0.005)) * (0.45 + 0.75 * s.r) * COLOR.r * mix(0.45, 1.0, smoothstep(0.0, 0.8, COLOR.g));
	if (baked) {
		vec3 c = (COLOR.rgb * 1.08 + vec3(0.035, 0.026, 0.020)) * (0.55 + 0.60 * s.r);
		ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(2.2));
	}
	// Keep the soft normals set in head.py on both sides of a card.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Far away the strands grow a little, so that a beard does not thin out with distance.
	float far = clamp(max(fwidth(UV.x) * 128.0, fwidth(UV.y) * 256.0) * 0.07, 0.0, 0.18);
	ALPHA = smoothstep(0.30 - far, 0.78 - far, s.a);
	AO = baked ? 1.0 : COLOR.g;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 0.48;
	SPECULAR = shine;
	BACKLIGHT = (baked ? ALBEDO : tint.rgb) * 0.35;
	LANE_LIGHT;
}
