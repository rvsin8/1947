shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Old oil paint on timber: COLOR.rgb is the paint. It has faded unevenly, split along the grain and come
// away where hands and weather got at it. UV is in metres, u along the grain.

uniform sampler2D wood_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 paint_all : source_color = vec4(1.0);  // Laid over COLOR, for meshes made without a paint of their own.
uniform float worn : hint_range(0.0, 1.0) = 0.42;
uniform float steady : hint_range(0.0, 1.0) = 0.0;

const vec2 WOOD_TILE = vec2(1.6, 0.8);

varying vec3 at;
varying float facing_up;

#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	if (steady < 1.0) {
		VERTEX += wander(mix(MODEL_MATRIX[3].xyz + CUSTOM0.xyz, VERTEX, COLOR.a)) * (1.0 - steady);
	}
	at = VERTEX;
	facing_up = NORMAL.y;
}

// Where the paint has gone: along the grain, in flakes, and more of it low down.
float bare(vec2 uv, float grain) {
	float field = texture(noise_tex, uv / vec2(2.9, 1.1) + 0.31).r;
	float flakes = texture(noise_tex, uv / vec2(1.10, 0.55)).a;
	float split = texture(noise_tex, uv / vec2(0.95, 0.075)).g;
	float loose = flakes * 0.62 + field * 0.50 + (split - 0.5) * 0.42 + (0.5 - grain) * 0.35 + 0.10 * (1.0 - smoothstep(0.0, 1.0, at.y));
	float limit = mix(1.05, 0.52, worn);
	return smoothstep(limit - 0.018, limit + 0.018, loose);
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec3 wood = as_light(texture(wood_tex, UV / WOOD_TILE).rgb);
	float grain = dot(wood, vec3(0.45, 0.4, 0.15)) * 2.2;
	float gone = bare(UV, grain);
	float above = bare(UV + vec2(0.0, 0.006), grain);
	vec3 paint = COLOR.rgb * as_light(paint_all.rgb) * mix(0.80, 1.16, texture(noise_tex, at.xz / 1.7 + at.y * 0.63).g) * mix(0.86, 1.08, grain);
	// Sun and dust have paled it.
	paint = mix(paint, vec3(0.40, 0.33, 0.24), 0.11 + 0.16 * texture(noise_tex, UV / 0.8 + 0.5).b);
	vec3 below = wood * vec3(0.92, 0.86, 0.80) * mix(1.0, 0.55, (1.0 - above) * gone);
	vec3 c = mix(paint, below, gone);
	c = mix(c, vec3(0.640, 0.485, 0.310), 0.30 * smoothstep(0.3, 0.95, facing_up));
	c *= mix(vec3(0.72, 0.67, 0.62), vec3(1.0), smoothstep(-0.05, 0.55, at.y));
	ALBEDO = as_seen(c);
	NORMAL_MAP = texture(wood_normal, UV / WOOD_TILE).xyz;
	NORMAL_MAP_DEPTH = mix(0.45, 1.0, gone);
	ROUGHNESS = mix(0.58, 0.92, gone);
	SPECULAR = mix(0.28, 0.12, gone);
	LANE_LIGHT_ON_RELIEF;
}
