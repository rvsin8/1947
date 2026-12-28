shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;
// Grass, weeds and creepers on small cards, many at a time. INSTANCE_CUSTOM.r picks one of the eight
// pictures, .g the moment it sways, .b how much; .a = 1 for a plant that hangs down.

uniform sampler2D tufts_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying float up;

#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	float pick = floor(INSTANCE_CUSTOM.r * 7.99);
	up = 1.0 - UV.y;
	float loose = INSTANCE_CUSTOM.a > 0.5 ? UV.y : up;
	// Half a point off the edges, so that no neighbour shows.
	vec2 inside = clamp(UV, vec2(0.004), vec2(0.996));
	UV = (inside + vec2(mod(pick, 4.0), floor(pick / 4.0))) * vec2(0.25, 0.5);
	vec3 foot = MODEL_MATRIX[3].xyz;
	VERTEX += wander(foot);
	float beat = TIME * (1.1 + INSTANCE_CUSTOM.g * 0.7) + INSTANCE_CUSTOM.g * 40.0 + foot.x * 0.6;
	VERTEX.xz += vec2(sin(beat) + 0.4 * sin(beat * 2.7), 0.6 * cos(beat * 0.8)) * INSTANCE_CUSTOM.b * 0.05 * loose * loose;
	// Lit like the ground it grows on, not like a card.
	NORMAL = normalize(mix(NORMAL * sign(NORMAL.y + 0.001), vec3(0.0, 1.0, 0.0), INSTANCE_CUSTOM.a > 0.5 ? 0.25 : 0.85));
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec4 c = texture(tufts_tex, UV, -0.8);
	vec2 texel = UV * vec2(textureSize(tufts_tex, 0));
	float coarse = max(0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))), 0.0);
	c.a = clamp(c.a * (1.0 + max(coarse - 0.5, 0.0) * 0.45), 0.0, 1.0);
	ALBEDO = c.rgb * as_seen(COLOR.rgb * mix(0.62, 1.0, clamp(up * 2.2, 0.0, 1.0)));
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.40;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = texel;
	BACKLIGHT = c.rgb * vec3(0.42, 0.42, 0.20);
	ROUGHNESS = 1.0;
	LANE_LIGHT;
}
