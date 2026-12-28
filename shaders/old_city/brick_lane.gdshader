shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// The lanes, paved with brick set on edge and worn by feet, with earth and dust lying over it and a dip
// where a wheel has gone. It takes the place of trodden.gdshader on the very same mesh: COLOR.r is how
// wet a spot is, COLOR.g how much it is walked on, COLOR.b how much straw lies there. Past the last
// houses the paving gives out and the earth goes on.

uniform sampler2D earth_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marks_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

const float EARTH_TILE = 5.0;
const vec2 ON_EDGE = vec2(0.196, 0.054);  // The side that shows of a brick set on edge, with its joint.

varying vec3 at;

#include "res://shaders/wander.gdshaderinc"
#include "res://shaders/seen.gdshaderinc"

float chance(vec2 cell) {
	vec3 c = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	c += dot(c, c.yzx + 33.33);
	return fract((c.x + c.y) * c.z);
}

void vertex() {
	VERTEX += wander(VERTEX);
	at = VERTEX;
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	vec3 field = texture(noise_tex, p / 9.0).rgb;
	vec3 near_field = texture(noise_tex, p / 2.3 + 0.37).rgb;
	vec3 fine = texture(noise_tex, p / 0.61).rgb;
	vec4 marks = texture(marks_tex, p / 3.0);
	float wet = clamp(COLOR.r + (near_field.r - 0.5) * 0.55 * smoothstep(0.02, 0.25, COLOR.r), 0.0, 1.0);
	float worn = clamp(COLOR.g + (near_field.g - 0.5) * 0.7, 0.0, 1.0);

	// Earth.
	vec2 turned = vec2(p.x * 0.79 - p.y * 0.61, p.x * 0.61 + p.y * 0.79);
	vec3 soil = as_light(mix(texture(earth_tex, p / EARTH_TILE).rgb, texture(earth_tex, turned / 3.1 + 0.4).rgb, smoothstep(0.40, 0.60, field.b)));
	soil *= mix(0.84, 1.08, field.g) * (1.0 + (marks.g - 0.22) * 0.30);
	vec2 soil_slope = (texture(earth_normal, p / EARTH_TILE).xy * 2.0 - 1.0) * 0.8;

	// Brick. Its courses lie across the way people go: they turn where the lane turns.
	bool east = p.x > -4.94 && p.y < -10.2 && p.y > -14.6 || p.y < -20.75 && p.x > -0.5;
	vec2 q = east ? p.yx : p;
	q.y += (texture(noise_tex, vec2(q.x / 4.7, q.y / 9.3)).r - 0.5) * 0.10;
	float row = floor(q.y / ON_EDGE.y);
	float along = q.x / ON_EDGE.x + 0.5 * mod(row, 2.0) + chance(vec2(row, 3.0)) * 0.22;
	vec2 cell = vec2(floor(along), row);
	vec2 in_cell = vec2(fract(along), fract(q.y / ON_EDGE.y)) - 0.5;
	vec2 to_edge = (0.5 - abs(in_cell)) * ON_EDGE;
	vec2 span = fwidth(p);
	float step_size = max(span.x, span.y);
	float close = 1.0 - smoothstep(0.012, 0.040, step_size);
	float fired = chance(cell);
	float other = chance(cell + 17.3);
	float soft = clamp(step_size * 0.7, 0.0008, 0.020);
	float joint = 0.0040 + 0.0050 * fine.g;
	float raised = mix(0.78, smoothstep(joint - soft, joint + 0.0035 + soft, min(to_edge.x, to_edge.y)), close);
	float tone = mix(0.40 + near_field.g * 0.22, fired, close);
	vec3 clay = mix(vec3(0.200, 0.090, 0.060), vec3(0.420, 0.232, 0.150), tone);
	clay = mix(clay, vec3(0.110, 0.062, 0.052), step(0.91, other) * 0.7 * close);
	clay *= mix(0.86, 1.10, fine.g);
	// Feet have rounded it along the middle, and polished it.
	clay = mix(clay, clay * 1.12 + vec3(0.035, 0.030, 0.024), worn * 0.55);
	vec3 brick = mix(soil * 0.50, clay, raised);
	vec2 brick_slope = vec2(fired - 0.5, other - 0.5) * vec2(0.16, 0.22) * raised * close;
	vec2 bevel = vec2(sign(in_cell.x) * smoothstep(0.016, 0.002, to_edge.x), -sign(in_cell.y) * smoothstep(0.016, 0.002, to_edge.y)) * 0.42 * close;
	brick_slope += bevel;
	if (east) {
		brick_slope = brick_slope.yx * vec2(-1.0, -1.0);
	}

	// Where the paving is. It ends by the open ground, and nobody ever paved the nook with the shelter.
	float paved = (1.0 - smoothstep(14.0, 16.8, p.x + (near_field.r - 0.5) * 2.4)) * smoothstep(-8.35, -7.75, p.x + (near_field.g - 0.5) * 0.5);
	// Dust blows against the walls, and mud has filled the hollows.
	float dust = smoothstep(0.42, 0.74, field.r * 0.62 + near_field.b * 0.34 + (1.0 - worn) * 0.26);
	float hole = smoothstep(0.655, 0.690, texture(noise_tex, p / 6.7 + 0.11).r * 0.75 + near_field.g * 0.25);
	float cover = clamp(max(dust * (0.52 + 0.40 * (1.0 - raised)), hole), 0.0, 1.0);
	cover = mix(1.0, cover, paved);

	vec3 c = mix(brick, soil, cover);
	vec2 slope = mix(brick_slope, soil_slope, cover);
	float straw = marks.b * smoothstep(0.34, 0.80, COLOR.b + (near_field.b - 0.5) * 0.8);
	c = mix(c, vec3(0.56, 0.43, 0.23), straw * 0.62);

	float damp = smoothstep(0.08, 0.50, wet);
	float pool = smoothstep(0.72, 0.80, wet + (fine.g - 0.5) * 0.16 - raised * (1.0 - cover) * 0.05);
	c *= mix(vec3(1.0), vec3(0.50, 0.46, 0.43), damp);
	c = mix(c, vec3(0.070, 0.060, 0.046), pool * 0.80);
	slope *= 1.0 - pool * 0.97;
	c *= mix(vec3(1.05, 0.99, 0.94), vec3(0.95, 1.0, 1.05), smoothstep(0.35, 0.65, field.g));

	ALBEDO = as_seen(c);
	NORMAL_MAP = vec3(clamp(slope, vec2(-0.9), vec2(0.9)) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	float smooth_brick = worn * (1.0 - cover) * raised;
	ROUGHNESS = mix(mix(mix(0.95, 0.66, smooth_brick), 0.55, damp), 0.05, pool);
	SPECULAR = mix(mix(0.10, 0.30, smooth_brick), 0.5, max(damp * 0.4, pool));
	LANE_LIGHT_ON_RELIEF;
}
