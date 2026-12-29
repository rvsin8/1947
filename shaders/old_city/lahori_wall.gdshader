shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_disabled;
// The walls of the old city: thin hand-made brick in lime, bare or under coats of plaster and wash.
// Every brick is reckoned here, none is a photograph: each has its own firing, its own tilt and worn
// edges. UV is in metres with v = -height, so courses run on from house to house. COLOR.rgb is the wash
// (or, on bare brick, a tone) as linear light.
//
// brick_show, relief and coat mean what they mean in earth_wall.gdshader, because court_finish.gd sets them.

uniform sampler2D plaster_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float brick_show : hint_range(0.0, 2.5) = 0.4;  // Above 1 the wall was never plastered.
uniform vec4 coat : source_color = vec4(0.0);
uniform float relief : hint_range(0.0, 2.0) = 0.8;
uniform float aged : hint_range(0.0, 1.0) = 0.6;  // Rain, soot and salt.
uniform vec3 wash = vec3(1.0);  // Laid over COLOR, for meshes made without a wash of their own. Linear light.
uniform vec4 dado = vec4(0.0);  // A band of colour along the foot of a wall: linear light, and its height in metres.
uniform float quarter : hint_range(0.0, 1.0) = 0.0;  // 1 for far houses drawn at one go: each takes a wash by its place.
uniform float steady : hint_range(0.0, 1.0) = 0.0;

const float PLASTER_TILE = 4.0;
const float COURSE = 0.046;
const vec2 LENGTHS = vec2(0.164, 0.110);  // Along the wall, and across it: the courses take turns.

varying vec3 at;
varying float facing_up;
varying flat vec3 own;

#include "res://shaders/wander.gdshaderinc"
#include "res://shaders/seen.gdshaderinc"

float chance(vec2 cell) {
	vec3 c = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	c += dot(c, c.yzx + 33.33);
	return fract((c.x + c.y) * c.z);
}

void vertex() {
	if (steady < 1.0) {
		VERTEX += wander(mix(MODEL_MATRIX[3].xyz + CUSTOM0.xyz, VERTEX, COLOR.a)) * (1.0 - steady);
	}
	at = VERTEX;
	facing_up = NORMAL.y;
	own = vec3(1.0);
	if (quarter > 0.0) {
		float pick = chance(floor(MODEL_MATRIX[3].xz * 0.37));
		own = pick < 0.34 ? vec3(0.52, 0.30, 0.20) : pick < 0.56 ? vec3(0.62, 0.52, 0.38)
				: pick < 0.70 ? vec3(0.56, 0.37, 0.19) : pick < 0.82 ? vec3(0.34, 0.41, 0.40) : vec3(0.46, 0.25, 0.17);
	}
}

// Plaster comes away in the order stored in the noise texture's alpha: more of it low down, where the
// damp climbs, and in ragged crumbs along each edge.
float bare_brick(vec2 uv, float field, float low, float crumbs) {
	float order = texture(noise_tex, uv / vec2(4.3, 3.7)).a;
	float loose = order * 0.80 + (field - 0.5) * 1.05 + low * 0.10 + (crumbs - 0.5) * 0.085;
	float limit = mix(1.10, 0.46, clamp(brick_show, 0.0, 1.0));
	return smoothstep(limit - 0.010, limit + 0.010, loose);
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	vec3 slow = texture(noise_tex, uv / 11.0 + 0.21).rgb;
	vec3 dabs = texture(noise_tex, uv / vec2(1.9, 1.1) + 0.64).rgb;
	vec3 fine = texture(noise_tex, uv / 0.57).rgb;
	float up = max(at.y + 0.1, 0.0);
	float side = 1.0 - smoothstep(0.45, 0.8, abs(facing_up));
	float low = 1.0 - smoothstep(0.0, 1.3, up);
	vec3 tint = COLOR.rgb * wash * own;

	// ---- the brick
	vec2 p = vec2(uv.x, -uv.y);
	// No course is quite level.
	p.y += (texture(noise_tex, vec2(uv.x / 6.1, 0.37)).r - 0.5) * 0.070 + (dabs.r - 0.5) * 0.010;
	float row = floor(p.y / COURSE);
	float long = mod(row, 2.0) < 1.0 ? LENGTHS.x : LENGTHS.y;
	float along = p.x / long + chance(vec2(row, 7.0)) * 3.0;
	vec2 cell = vec2(floor(along), row);
	vec2 in_cell = vec2(fract(along), fract(p.y / COURSE)) - 0.5;
	vec2 to_edge = (0.5 - abs(in_cell)) * vec2(long, COURSE);
	vec2 span = fwidth(uv);
	float step_size = max(span.x, span.y);
	float close = 1.0 - smoothstep(0.009, 0.026, step_size);
	float fired = chance(cell);
	float other = chance(cell + 41.7);
	float gap = min(to_edge.x, to_edge.y);
	float joint = 0.0042 + 0.0042 * fine.g;
	float soft = clamp(step_size * 0.7, 0.0008, 0.016);
	float raised = mix(0.80, smoothstep(joint - soft, joint + 0.0022 + soft, gap), close);
	// Most are rose, some pale, a few burnt nearly black. From far away they melt into dabs.
	float tone = mix(0.36 + dabs.g * 0.28, fired, close);
	vec3 clay = mix(vec3(0.200, 0.084, 0.056), vec3(0.455, 0.230, 0.145), tone);
	clay = mix(clay, vec3(0.135, 0.062, 0.050), step(0.955, other) * 0.65 * close);
	clay = mix(clay, vec3(0.560, 0.345, 0.205), step(other, 0.09) * 0.45 * close);
	clay *= mix(0.86, 1.13, fine.g) * mix(0.78, 1.18, slow.g) * mix(0.88, 1.10, dabs.g);
	vec3 lime = vec3(0.420, 0.325, 0.235) * mix(0.66, 0.98, fine.r);
	vec3 brick = mix(lime * mix(0.80, 0.92, 1.0 - close), clay, raised);
	// Light on the upper edge and shade under the lower one, also where no normal map is drawn.
	float lip = smoothstep(0.012, 0.0, to_edge.y) * sign(in_cell.y) * raised * close;
	brick *= 1.0 + 0.20 * lip;
	vec2 slope = vec2(fired - 0.5, other - 0.5) * vec2(0.20, 0.26) * close * raised;
	slope += vec2(sign(in_cell.x) * smoothstep(0.011, 0.001, to_edge.x), sign(in_cell.y) * smoothstep(0.011, 0.001, to_edge.y)) * 0.55 * close;
	slope += (fine.rg - 0.5) * 0.34;

	vec3 c = brick;
	vec2 lean = slope;
	if (brick_show <= 1.0) {
		// ---- coats of lime over it
		float crumbs = texture(noise_tex, uv / 0.31 + 0.13).g;
		float bare = bare_brick(uv, slow.r, low, crumbs) * side * step(0.001, brick_show);
		float above = bare_brick(uv + vec2(0.010, -0.026), slow.r, low, crumbs) * side;
		vec3 grain = as_light(texture(plaster_tex, uv / PLASTER_TILE).rgb);
		float light = dot(grain, vec3(0.42, 0.42, 0.16)) / 0.365;
		vec3 plaster = tint * mix(0.70, 1.24, clamp(light * 0.52, 0.0, 1.0));
		// Older washes show through the last one, in brush-wide patches; the sun has chalked the rest.
		float older = smoothstep(0.50, 0.60, slow.b * 0.55 + dabs.g * 0.55);
		plaster = mix(plaster, plaster * vec3(1.10, 0.93, 0.76) + vec3(0.020, 0.008, 0.0), older * 0.55);
		float chalk = smoothstep(0.52, 0.80, dabs.r);
		plaster = mix(plaster, mix(plaster, vec3(0.62, 0.55, 0.45), 0.5), chalk * 0.34);
		// Strokes of the brush, mostly sideways.
		plaster *= 1.0 + (texture(noise_tex, uv / vec2(0.90, 0.085)).g - 0.5) * 0.17;
		if (dado.a > 0.0) {
			float edge = dado.a + (dabs.g - 0.5) * 0.05;
			float inside = 1.0 - smoothstep(edge - 0.012, edge + 0.012, at.y);
			float line = 1.0 - smoothstep(0.012, 0.022, abs(at.y - dado.a - 0.055 + (dabs.g - 0.5) * 0.02));
			float worn = smoothstep(0.30, 0.52, slow.g * 0.5 + dabs.b * 0.25 + crumbs * 0.32);
			plaster = mix(plaster, dado.rgb * mix(0.80, 1.18, dabs.r), max(inside, line * 0.8) * mix(0.45, 1.0, worn));
		}
		plaster = mix(plaster, as_light(coat.rgb) * mix(0.86, 1.06, slow.g), coat.a * smoothstep(0.12, 0.42, slow.r + (fine.b - 0.5) * 0.5));
		vec2 rough = (texture(plaster_normal, uv / PLASTER_TILE).xy * 2.0 - 1.0) * 0.48;
		// The coat is a finger thick: it throws a thin shadow on to the brick below its edge.
		c = mix(plaster, brick * mix(0.52, 1.0, above), bare);
		c = mix(c, tint * 1.12, clamp((above - bare) * 0.5, 0.0, 0.35));
		lean = mix(rough, slope, bare);
	} else {
		c *= tint;
		// Rags of an old limewash have stayed on the brick.
		float rag = smoothstep(0.52, 0.66, slow.r * 0.52 + dabs.g * 0.34 + fine.g * 0.18);
		c = mix(c, vec3(0.50, 0.42, 0.32) * mix(0.78, 1.10, fine.g), rag * mix(0.34, 0.50, raised));
	}

	// ---- weather
	// Rain runs down in a few broad stains, not in stripes.
	float rain = texture(noise_tex, vec2(uv.x / 3.1, uv.y / 13.0) + 0.3).r * 0.80 + texture(noise_tex, vec2(uv.x / 1.3, uv.y / 5.7)).g * 0.26;
	c *= mix(vec3(1.0), vec3(0.66, 0.63, 0.64), smoothstep(0.56, 0.78, rain) * aged * side * 0.62);
	// Damp climbs from the ground and leaves a tidemark of salt.
	float tide = 0.50 + (slow.g - 0.5) * 0.95 + (dabs.g - 0.5) * 0.22;
	float salt = smoothstep(tide - 0.20, tide, up) * (1.0 - smoothstep(tide, tide + 0.28, up));
	c = mix(c, vec3(0.58, 0.51, 0.43), salt * aged * 0.34 * side);
	c *= mix(vec3(0.56, 0.52, 0.51), vec3(1.0), smoothstep(-0.05, tide, up));
	// Warm and cool patches, as a brush would lay them.
	c *= mix(vec3(1.055, 0.99, 0.925), vec3(0.955, 1.0, 1.055), smoothstep(0.35, 0.65, texture(noise_tex, uv / 3.7 + 0.5).r));
	c = mix(c, vec3(0.560, 0.440, 0.300), smoothstep(0.35, 0.9, facing_up) * 0.46);

	ALBEDO = as_seen(max(c, vec3(0.0)));
	NORMAL_MAP = vec3(clamp(lean * relief, vec2(-0.8), vec2(0.8)) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 1.0;
	LANE_LIGHT_ON_RELIEF;
}
