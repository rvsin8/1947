shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_disabled;
uniform sampler2D weave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

#include "courtyard.gdshaderinc"
varying vec2 floor_at;
void vertex() {
	vec2 p = VERTEX.xz;
	VERTEX.y += 0.016 * sin(p.x * 1.7 + 0.6) * cos(p.y * 1.3 - 0.4) + 0.008 * sin(p.x * 3.9 + p.y * 2.7);
	VERTEX += wander(VERTEX);
	floor_at = VERTEX.xz;
	VERTEX.y += 0.003 * sin(UV.y * 29.0 + UV.x * 8.0);
}

float thread(float distance_to_line, float radius, float aa) {
	return 1.0 - smoothstep(radius - aa, radius + aa, abs(distance_to_line));
}

void fragment() {
	vec2 metres = (UV - 0.5) * vec2(1.62, 1.12);
	vec3 wear = texture(noise_tex, UV * 1.7).rgb;
	vec2 p = metres + (wear.rg - 0.5) * 0.011;
	float aa = clamp(fwidth(p.x) + fwidth(p.y), 0.001, 0.018) * 0.55;
	vec3 cotton = vec3(0.77,0.56,0.32);
	vec3 blue = vec3(0.024,0.078,0.128);
	vec3 rose = vec3(0.41,0.058,0.025);
	vec3 ochre = vec3(0.62,0.25,0.043);
	// The two sides of each lozenge advance by one warp thread per row.
	vec2 cell = abs(fract(p / 0.32 + 0.5) - 0.5) * 0.32;
	float diamond = cell.x + cell.y;
	vec3 dye = mix(blue, rose, thread(diamond,0.125,aa));
	dye = mix(dye, cotton, thread(diamond - 0.122,0.010,aa));
	dye = mix(dye, ochre, thread(diamond - 0.068,0.013,aa));
	dye = mix(dye, cotton, thread(diamond,0.026,aa));
	dye = mix(dye, ochre, thread(diamond - 0.26,0.009,aa));
	vec2 sides = vec2(0.81,0.56) - abs(p);
	float edge = min(sides.x, sides.y);
	vec3 border = mix(rose,blue,thread(edge - 0.084,0.037,aa));
	border = mix(border,cotton,thread(abs(edge-0.084)-0.04,0.008,aa));
	border = mix(border,ochre,thread(edge-0.084,0.009,aa));
	border = mix(border,blue,thread(edge,0.019,aa));
	dye = mix(border,dye,smoothstep(0.149-aa,0.149+aa,edge));
	vec3 yarn = as_light(texture(weave_tex, metres / 0.082).rgb);
	dye = mix(dye,cotton,0.07 + 0.18 * smoothstep(0.42,0.75,wear.b));
	ALBEDO = as_seen(family_shade(floor_at) * dye * yarn * (1.38 + 0.52 * wear.r));
	NORMAL_MAP = texture(weave_normal,metres / 0.082).xyz;
	NORMAL_MAP_DEPTH = 0.42;
	ROUGHNESS = 1.0;
}
