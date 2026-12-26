shader_type spatial;
// The old time and the new are on one surface. A sleeve pushes a little
// powder ahead of it and takes most from the centre of the stroke.
uniform sampler2D writing : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#include "res://shaders/seen.gdshaderinc"

void fragment() {
	vec3 tooth = texture(noise_tex, UV * vec2(5.0, 3.0)).rgb;
	vec3 chalk = texture(writing, UV + (tooth.gb - 0.5) * 0.002).rgb;
	float sweep = UV.y - 0.34 + 0.20 * (UV.x - 0.59) - 0.16 * pow(abs(UV.x - 0.8), 2.0);
	vec3 lint = texture(noise_tex, vec2(UV.x * 1.9, sweep * 14.0)).rgb;
	float rim = length(vec2((UV.x - 0.79) * 4.45, sweep * 6.3)) + (lint.g - 0.5) * 0.18;
	float smear = (1.0 - smoothstep(0.72, 1.0, rim)) * (0.30 + lint.b + 0.25 * rim);
	float remains = smoothstep(0.28, 0.66, lint.r * 0.65 + tooth.g * 0.35);
	vec3 slate = vec3(0.021, 0.039, 0.036) * (0.8 + tooth.b * 0.40);
	slate += vec3(0.020, 0.022, 0.021) * smear;
	slate += vec3(0.078, 0.080, 0.074) * chalk.g * (0.22 + remains);
	float pressure = (0.83 + 0.29 * tooth.r) * (chalk.r + 0.47 * chalk.b);
	ALBEDO = as_seen(mix(slate, vec3(0.98, 0.94, 0.80), clamp(pressure, 0.0, 1.0)));
	ROUGHNESS = 0.96;
	SPECULAR = 0.09;
}
