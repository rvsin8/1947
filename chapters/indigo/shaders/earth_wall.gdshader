shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_disabled;
// Mud plaster over thin brick, as in the reference picture: stained, cracked, and flaked away in
// places down to the brick. UV is in metres, with v = height, so brick courses line up everywhere.

uniform sampler2D plaster_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool painted = false;
uniform float brick_show : hint_range(0.0, 1.0) = 0.4;
uniform vec4 coat : source_color = vec4(0.0);  // A thin wash of lime or colour over the plaster; alpha is its cover.
uniform float relief : hint_range(0.0, 2.0) = 0.45;

const float PLASTER_TILE = 4.0;
const float BRICK_TILE = 2.0;

varying vec3 at;
varying float facing_up;

uniform float steady : hint_range(0.0, 1.0) = 0.0;  // 1 for what was built with a ruler.
#include "wander.gdshaderinc"

void vertex() {
	// COLOR.a = 0 marks finely fitted pieces, which move as a whole. CUSTOM0: see surface.gdshader.
	VERTEX += wander(mix(MODEL_MATRIX[3].xyz + CUSTOM0.xyz, VERTEX, COLOR.a)) * (1.0 - steady);
	at = VERTEX;
	facing_up = NORMAL.y;
}

// Flakes come away in the order stored in the noise texture's alpha, more of them low down.
float bare_brick(vec2 uv, float field, float low) {
	float order = texture(noise_tex, uv / PLASTER_TILE).a;
	float loose = order + (field - 0.5) * 0.85 + low * 0.055;
	float limit = mix(1.15, 0.66, brick_show);
	return smoothstep(limit - 0.008, limit + 0.008, loose);
}

#include "seen.gdshaderinc"

// A thin mineral wash and a row of hand-painted points on the inside wall.
// The same plaster and patches of exposed brick break through the colour.
vec3 border(vec3 clay, vec2 p, float wear, float grit) {
	float y = p.y + 0.009 * sin(5.0 * p.x) + grit * 0.012;
	float u = abs(p.x + 0.8);
	float chip = smoothstep(0.18,0.58,wear + 0.57 * grit);
	float niche = max(u - 0.50,abs(y - 1.39) - 0.37);
	vec3 teal = vec3(0.036,0.146,0.153);
	vec3 red = vec3(0.36,0.072,0.029);
	vec3 lime = vec3(0.82,0.64,0.41);
	vec3 dye = clay;
	if (y < 0.82) {
		dye = y < 0.66 ? teal : red;
		float point = abs(fract(p.x * 5.0) - 0.5) * 0.18 + abs(y - 0.735);
		if (point < 0.055 || abs(abs(y - 0.735) - 0.07) < 0.009) {
			dye = lime;
		}
	} else if (niche < 0.156) {
		dye = teal;
		if (abs(niche - 0.132) < 0.014 || abs(niche - 0.024) < 0.008) {
			dye = red;
		}
		float along = u > 0.5 ? y - 1.39 : u;
		if (abs(fract(along * 7.5) - 0.5) * 0.12 + abs(niche - 0.073) < 0.033) {
			dye = lime;
		}
	} else {
		return clay;
	}
	return mix(clay, dye * (0.59 + 0.95 * clay), 0.84 * chip);
}

void fragment() {
	float field = texture(noise_tex, UV / 13.0 + 0.21).r;
	float shade = texture(noise_tex, UV / 7.3 + 0.64).g;
	float low = 1.0 - smoothstep(0.0, 1.5, at.y);
	float side = 1.0 - smoothstep(0.45, 0.8, abs(facing_up));
	float bare = brick_show > 0.0 ? bare_brick(UV, field, low) * side : 0.0;

	vec3 c = texture(plaster_tex, UV / PLASTER_TILE).rgb;
	vec3 n = texture(plaster_normal, UV / PLASTER_TILE).xyz;
	if (bare > 0.001) {
		vec3 brick = mix(texture(brick_tex, UV / BRICK_TILE).rgb * vec3(0.80, 0.75, 0.75), c, 0.22);
		// The plaster above the hole throws a thin shadow on to the brick.
		float above = bare_brick(UV + vec2(0.012, -0.028), field, low);
		brick *= mix(0.58, 1.0, above);
		c = mix(c, brick, bare);
		n = mix(n, texture(brick_normal, UV / BRICK_TILE).xyz, bare);
	}
	float grit = texture(noise_tex, UV / 0.62).b - 0.5;
	c *= mix(0.86, 1.12, shade) * (1.0 + grit * 0.22) * COLOR.rgb;
	// Dust pales whatever faces the sky; damp and dirt darken the foot of the wall.
	c = mix(c, vec3(0.640, 0.485, 0.310), smoothstep(0.35, 0.9, facing_up) * 0.42);
	c = mix(c, coat.rgb * mix(0.90, 1.06, shade), coat.a * smoothstep(0.12, 0.42, field + grit * 0.5));
	float foot = smoothstep(0.0, 0.75, at.y + (shade - 0.5) * 0.9);
	c *= mix(vec3(0.70, 0.64, 0.58), vec3(1.0), foot);
	if (painted && at.x < 4.68 && at.y < 2.0) {
		c = as_seen(border(as_light(c), at.zy, shade + 0.16 - bare, grit));
	}
	ALBEDO = c;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = 1.0;
}
