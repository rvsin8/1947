shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Cotton of the cast. UV counts repeats of the weave along the real threads. UV2.x is the distance in metres to the edge
// of a loose sheet. COLOR.r: tone, COLOR.g: openness to the sky, COLOR.a: how freely the cloth hangs.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 border : source_color = vec4(0.0);  // alpha: there is a woven border
uniform float relief : hint_range(0.0, 2.0) = 0.42;
uniform float thin : hint_range(0.0, 1.0) = 0.35;  // how much light comes through
uniform float dust : hint_range(0.0, 1.0) = 0.24;
uniform float normal_scale = 1.0;  // repeats of the weave picture for one repeat of the print
uniform bool folded = false;  // held in the hands and folded by bones that only move: its light is worked out from its shape
instance uniform vec4 breath = vec4(0.0);  // sway sideways and ahead in metres, time offset, strength of the air

varying float low;

void vertex() {
	low = VERTEX.y;
	float t = TIME * 1.1 + breath.z;
	float loose = COLOR.a;
	float wave = sin(t + VERTEX.y * 5.0 + VERTEX.x * 3.0) * 0.6 + sin(t * 1.73 + VERTEX.z * 7.0) * 0.4;
	VERTEX.x += loose * (breath.x + 0.0045 * breath.w * wave);
	VERTEX.z += loose * (breath.y + 0.0060 * breath.w * sin(t * 0.83 + VERTEX.y * 4.0 + VERTEX.x * 6.0));
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	if (folded) {
		vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = n * sign(dot(n, VIEW));
		TANGENT = normalize(cross(NORMAL, vec3(0.0, 1.0, 0.31)));
		BINORMAL = cross(NORMAL, TANGENT);
	}
	vec3 weave = texture(albedo_tex, UV).rgb;
	vec3 c = weave * tint.rgb;
	if (border.a > 0.5) {
		float d = UV2.x;
		float aa = max(fwidth(d), 0.0004);
		float wide = smoothstep(0.030 + aa, 0.030 - aa, d);
		float line = smoothstep(0.040 + aa, 0.040 - aa, d) * smoothstep(0.035 - aa, 0.035 + aa, d);
		float yarn = weave.g / 0.9;
		c = mix(c, border.rgb * yarn, wide);
		c = mix(c, vec3(0.62, 0.40, 0.11) * yarn, line * 0.85);
	}
	c *= COLOR.r;
	c = mix(c, vec3(0.45, 0.33, 0.21) * (0.5 + 0.5 * COLOR.r), dust * smoothstep(0.55, 0.02, low));
	ALBEDO = c * mix(vec3(0.62, 0.49, 0.38), vec3(1.0), smoothstep(0.0, 0.9, COLOR.g));
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.28;
	NORMAL_MAP = texture(normal_tex, UV * normal_scale).xyz;
	// Forty threads to a repeat: finer than a pixel they would only shimmer.
	float threads = max(length(dFdx(UV)), length(dFdy(UV))) * normal_scale * 40.0;
	NORMAL_MAP_DEPTH = relief * (1.0 - smoothstep(0.25, 0.95, threads));
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
	BACKLIGHT = c * thin * COLOR.g;
	LANE_LIGHT_ON_RELIEF;
}
