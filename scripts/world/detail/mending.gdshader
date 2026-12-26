shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
// The mend and its stitches share the cloth's surface, tangents and motion.
uniform sampler2D weave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D prints_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D repair : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool folded = false;

#include "res://shaders/wander.gdshaderinc"
#include "res://shaders/seen.gdshaderinc"

void vertex() {
	VERTEX += wander(VERTEX);
	if (!folded) {
		// The doubled top stays put. A breath catches the corner and runs
		// across the width. Both leaves are carried by the same air.
		float loose = smoothstep(0.02, 1.48, UV2.y);
		float when = TIME * 1.1 + UV.x * 1.8;
		float puff = smoothstep(0.4, 1.0, sin(when * 0.67));
		float lift = puff * smoothstep(-0.42, 0.54, UV.x) * loose * loose;
		VERTEX.z += loose * (0.065 * sin(when) + 0.022 * sin(when * 2.4 + UV2.y * 3.5)) + lift * 0.18;
		VERTEX.y += lift * 0.115;
		VERTEX.x -= lift * 0.055;
	}
}

void fragment() {
	vec2 st = folded ? UV2 : (UV - vec2(0.14, 0.86)) / vec2(0.34, 0.255) + 0.5;
	vec3 thread = texture(repair, st).rgb;
	vec3 cotton = as_light(texture(weave_tex, UV / 0.055).rgb);
	vec3 mottling = texture(noise_tex, UV / 0.67).rgb;
	vec3 dye = vec3(0.037, 0.082, 0.245);
	if (!folded) {
		// The old printed hem and the faded sprigs are quiet beside the mend.
		float hem = clamp((1.0 - UV2.x) / 0.20, 0.0, 1.0);
		float border = texture(prints_tex, vec2(UV.x / 0.46, 1.0 - hem)).r;
		float sprigs = texture(prints_tex, UV / 0.62).g;
		dye = mix(dye, vec3(0.52, 0.34, 0.18), hem < 1.0 ? border * 0.85 : sprigs * 0.32);
	}
	dye *= 0.8 + 0.36 * mottling.r;
	dye *= 1.0 - thread.g * 0.85;
	dye = mix(dye, vec3(0.87, 0.79, 0.59), thread.r);
	dye = mix(dye, vec3(0.47, 0.042, 0.021) + vec3(0.28, 0.075, 0.04) * thread.r, thread.b);
	vec3 colour = as_seen(dye * cotton * 1.80 * (0.9 + 0.2 * mottling.b));
	ALBEDO = colour;
	NORMAL_MAP = texture(weave_normal, UV / 0.055).xyz;
	NORMAL_MAP_DEPTH = 0.28 + thread.r * 0.13;
	ROUGHNESS = 0.95;
	SPECULAR = 0.10;
	BACKLIGHT = folded ? vec3(0.0) : colour * vec3(0.84, 0.87, 0.91) * (1.0 - 0.65 * thread.r);
}
