// Light in the lanes. What reaches a surface that the sun does not: the sky as far as the walls leave it
// open, and the sunlight that the walls across from it throw back. Both were followed ray by ray through
// the finished quarter (tools/light/bake.c) and are kept in a volume; scripts/world/lane_light.gd sets what
// belongs to the hour and to the place the child looks from. docs/lane-light has the reckoning and its errors.
//
// Put LANE_LIGHT; as the last line of fragment(), or LANE_LIGHT_ON_RELIEF; where a NORMAL_MAP has been set.
// The compatibility path has one scalar sample instead of six directional samples.
// This modest tint follows the measured sky exposure down the lane, including
// the sheltered shop fronts. Leave the eastern world and unbound previews alone.

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
global uniform sampler3D lane_sky_mean : filter_linear, repeat_disable;
global uniform float lane_force;
vec3 sheltered(vec3 p, vec3 n) {
	vec3 q = (p + 0.32*n - vec3(-16.0, -0.55, -28.0))/vec3(50.0,9.0,84.0);
	vec3 edge = min(q,1.0-q) * vec3(50.0,9.0,84.0);
	float amount = lane_force * smoothstep(0.0,1.6,min(edge.x,edge.z)) * smoothstep(0.0,1.0,edge.y);
	if (amount <= 0.0) { return vec3(1.0); }
	// Samples store the square root of radiance. Use a soft shoulder in
	// display space to keep dark skin and cloth readable in covered rooms.
	float sky = texture(lane_sky_mean,q).r;
	float open = smoothstep(0.26,0.71,sky);
	vec3 lift = mix(vec3(0.76,0.79,0.85),vec3(1.045,1.02,0.991),open);
	return mix(vec3(1.0),lift,amount);
}
#define LANE_LIGHT ALBEDO *= sheltered((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL)
#define LANE_LIGHT_ON_RELIEF LANE_LIGHT
#else

global uniform sampler3D lane_sky_mean : filter_linear, repeat_disable;
global uniform sampler3D lane_sky_way : filter_linear, repeat_disable;
global uniform sampler3D lane_sun_a_mean : filter_linear, repeat_disable;
global uniform sampler3D lane_sun_a_way : filter_linear, repeat_disable;
global uniform sampler3D lane_sun_b_mean : filter_linear, repeat_disable;
global uniform sampler3D lane_sun_b_way : filter_linear, repeat_disable;
global uniform vec3 lane_tops;  // The brightest value in each pair of pictures.
global uniform vec3 lane_fill_even;  // The authored light in the shade, as a curve in the normal's height.
global uniform vec3 lane_fill_up;
global uniform vec3 lane_fill_curve;
global uniform vec3 lane_sun_a;  // The sun's light at either key, and how much of the way there it is.
global uniform vec3 lane_sun_b;
global uniform vec3 lane_gain;  // How far the eye has opened, for each colour.
global uniform float lane_force;  // 0 where another part of the story has other walls.

const vec3 LANE_LOW = vec3(-16.0, -0.55, -28.0);
const vec3 LANE_WIDE = vec3(50.0, 9.0, 84.0);
const float LANE_OFF_THE_WALL = 0.35;
const float LANE_SHOULDER = 1.4;

// Mean radiance and direction to the light on a face turned to n. With k the length of the direction, the
// curve a + (1 - a)(p + 1) q^p has the same mean, and the same first moment to within 3 to 10 in a hundred;
// it never falls below nought, and is narrower the more the light comes from one side (Sloan and others; Geomerics).
vec3 lane_bent(vec3 l_root, vec3 l_way, vec3 l_n) {
	l_way = l_way * 2.0 - 1.0;
	float l_k = clamp(length(l_way), 1e-4, 0.98);
	float l_q = 0.5 + 0.5 * dot(l_way, l_n) / l_k;
	float l_p = 1.0 + 2.0 * l_k;
	float l_a = (1.0 - l_k) / (1.0 + l_k);
	return l_root * l_root * (l_a + (1.0 - l_a) * (l_p + 1.0) * pow(max(l_q, 0.0), l_p));
}

vec4 lane_light(vec3 l_spot, vec3 l_face, vec3 l_n) {
	if (lane_force <= 0.0) {
		return vec4(0.0);
	}
	vec3 l_at = (l_spot + l_face * LANE_OFF_THE_WALL - LANE_LOW) / LANE_WIDE;
	vec2 l_out = abs(l_at.xz - 0.5) * LANE_WIDE.xz - (LANE_WIDE.xz * 0.5 - 2.0);
	float l_within = 1.0 - smoothstep(0.0, 2.0, max(l_out.x, l_out.y));
	if (l_within <= 0.0) {
		return vec4(0.0);
	}
	// Against an open field of the same earth, for which the light in the shade was chosen by eye.
	float l_field = 0.5 * (1.0 + l_n.y) + 0.105 * (1.0 - l_n.y);
	vec3 l_open = lane_bent(texture(lane_sky_mean, l_at).rgb, texture(lane_sky_way, l_at).rgb, l_n) * lane_tops.x / l_field * lane_gain;
	// An eye that has got used to the shade: even at 1, slower and slower above it (Naka and Rushton, 1966).
	float l_seen = dot(l_open, vec3(0.35, 0.45, 0.20));
	l_open *= (1.0 + LANE_SHOULDER) / (l_seen + LANE_SHOULDER);
	vec3 l_light = (lane_fill_even + l_n.y * (lane_fill_up + l_n.y * lane_fill_curve)) * l_open;
	if (lane_sun_a.r > 0.0) {
		l_light += lane_bent(texture(lane_sun_a_mean, l_at).rgb, texture(lane_sun_a_way, l_at).rgb, l_n) * lane_tops.y * lane_sun_a;
	}
	if (lane_sun_b.r > 0.0) {
		l_light += lane_bent(texture(lane_sun_b_mean, l_at).rgb, texture(lane_sun_b_way, l_at).rgb, l_n) * lane_tops.z * lane_sun_b;
	}
	return vec4(l_light, lane_force * l_within);
}

// The normal as the engine will bend it by the map.
vec3 lane_relief(vec3 l_map, float l_depth, vec3 l_t, vec3 l_b, vec3 l_n) {
	vec3 l_m = vec3(l_map.xy * 2.0 - 1.0, 0.0);
	l_m.z = sqrt(max(0.0, 1.0 - dot(l_m.xy, l_m.xy)));
	return normalize(mix(l_n, l_t * l_m.x + l_b * l_m.y + l_n * l_m.z, l_depth));
}

#define LANE_LIGHT IRRADIANCE = lane_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), normalize(mat3(INV_VIEW_MATRIX) * NORMAL))
#define LANE_LIGHT_ON_RELIEF IRRADIANCE = lane_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), normalize(mat3(INV_VIEW_MATRIX) * lane_relief(NORMAL_MAP, NORMAL_MAP_DEPTH, TANGENT, BINORMAL, NORMAL)))
#endif
