shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx, alpha_to_coverage;
// Pierced wooden screens. COLOR.rgb is the paint or wood; the picture's alpha is where there is wood.

uniform sampler2D lattice_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float tile = 0.34;  // Metres for one repeat: two stars.

varying vec3 at;

#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	VERTEX += wander(mix(MODEL_MATRIX[3].xyz + CUSTOM0.xyz, VERTEX, COLOR.a));
	at = VERTEX;
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec4 screen = texture(lattice_tex, UV / tile);
	vec2 texel = UV / tile * vec2(textureSize(lattice_tex, 0));
	float coarse = max(0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))), 0.0);
	ALBEDO = as_seen(COLOR.rgb * as_light(screen.rgb) * mix(0.8, 1.15, texture(noise_tex, at.xz / 1.3 + at.y * 0.7).g));
	// From far away the thin bars would vanish, so they thicken.
	ALPHA = clamp(screen.a * (1.0 + coarse * 0.35), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = texel;
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	LANE_LIGHT;
}
