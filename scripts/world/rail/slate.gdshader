shader_type spatial;
render_mode diffuse_burley, specular_disabled;

#include "res://shaders/seen.gdshaderinc"

uniform sampler2D writing : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

// The sweep is broad on the right, narrowing towards the heel of the hand.
// Little ridges of powder at both ends and one clean streak in the middle.
#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec2 p = UV * vec2(2.30, 1.36);
	vec3 dust = texture(grain, p / vec2(0.75, 0.45)).rgb;
	vec3 flecks = texture(grain, p / 0.21).rgb;
	vec2 edge = (dust.gb - 0.5) * vec2(0.0026, 0.0038);
	vec2 ink = texture(writing, UV + edge).rg;
	float chalk = clamp(ink.r * (0.70 + flecks.b * 0.5 + dust.g * 0.33), 0.0, 1.0);
	float x = (p.x - 1.788) / 0.497;
	float h = p.y - 0.517 + x * 0.064 - x * x * 0.051;
	float folds = texture(grain, vec2(x * 0.10, h * 3.1)).g;
	float fuzz = texture(grain, vec2(x * 0.38, h * 12.5)).b;
	float brim = length(vec2(x, h / (0.16 + x * 0.023))) + (folds - 0.5) * 0.27 + (fuzz - 0.5) * 0.09;
	float rubbed = 1.0 - smoothstep(0.76, 1.08, brim);
	float ridge = exp(-abs(brim - 0.9) * 16.0);
	float drag = 1.0 - smoothstep(0.004, 0.033, abs(h + 0.009 + 0.01 * x));
	float wipe = rubbed * (0.40 + folds * 0.6 + fuzz * 0.4) * (1.0 - drag * 0.74);
	float remnant = ink.g * (1.0 - smoothstep(0.53, 0.76, folds + 0.20 * (flecks.r - 0.5)));
	remnant *= (1.0 - drag * 0.96) * (0.42 + 0.7 * fuzz);

	vec3 base = vec3(0.019, 0.032, 0.033) * (0.62 + 0.41 * dust.r + 0.37 * flecks.g);
	base += vec3(0.026, 0.031, 0.029) * (wipe + ridge);
	base += vec3(0.255, 0.251, 0.221) * remnant;
	vec3 colour = mix(base, vec3(1.0, 0.972, 0.87), chalk * chalk);
	float dark = min(min(p.x, 2.30 - p.x), min(p.y, 1.36 - p.y));
	ALBEDO = as_seen(colour * mix(0.46, 1.0, smoothstep(0.0, 0.07, dark)));
	ROUGHNESS = 0.96;
	// Powder catches a little skylight even when the entrance is behind us.
	EMISSION = as_seen(vec3(0.28, 0.247, 0.20)) * chalk * chalk * (OUTPUT_IS_SRGB ? 0.51 : 0.94);
	LANE_LIGHT;
}
