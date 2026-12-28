shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;
// Leaf sprays on a tree. INSTANCE_CUSTOM.rgb holds the direction out of the crown, so the whole
// crown shades as one soft mass; .a picks the spray and the moment it sways.

uniform sampler2D leaves_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 0.89, 0.72, 1.0);  // Olive, as in the picture.
uniform float sway = 0.05;

varying vec3 outward;
varying vec3 card;

void vertex() {
	vec3 out_dir = normalize(INSTANCE_CUSTOM.rgb * 2.0 - 1.0);
	float pick = floor(INSTANCE_CUSTOM.a * 4.0);
	UV = (UV + vec2(mod(pick, 2.0), floor(pick / 2.0))) * 0.5;
	float beat = TIME * (0.9 + INSTANCE_CUSTOM.a * 0.8) + INSTANCE_CUSTOM.a * 40.0;
	VERTEX += vec3(sin(beat), sin(beat * 1.3) * 0.5, cos(beat * 0.8)) * sway * length(VERTEX.xy);
	outward = (VIEW_MATRIX * vec4(out_dir, 0.0)).xyz;
	card = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	// Sampled a little sharper than usual, so that far crowns stay speckled and airy.
	vec4 c = texture(leaves_tex, UV, -1.3);
	// Tiny leaves average away in the distance, so far trees need a helping hand to stay full.
	vec2 texel = UV * vec2(textureSize(leaves_tex, 0));
	float coarse = max(0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))), 0.0);
	c.a = clamp(c.a * (1.0 + max(coarse - 1.3, 0.0) * 0.10), 0.0, 1.0);
	// Sprays seen edge-on would show as straight green lines.
	c.a *= smoothstep(0.10, 0.36, abs(dot(normalize(card), VIEW)));
	ALBEDO = c.rgb * tint.rgb * COLOR.rgb * 1.25;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = texel;
	NORMAL = normalize(outward);
	BACKLIGHT = c.rgb * vec3(0.62, 0.58, 0.28);
	ROUGHNESS = 1.0;
	LANE_LIGHT;
}
