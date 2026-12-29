shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Trodden earth to look at from close by: cracks where mud has dried, grit, straw, prints of feet, and
// water in the low places. COLOR.r is how wet a spot is, COLOR.g how much it is walked on, COLOR.b how
// much straw and litter lies there. UV is in metres on the plan (x, z).

uniform sampler2D earth_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marks_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marks_normal : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D swept_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float swept : hint_range(0.0, 1.0) = 0.0;  // 1 for a courtyard that is swept every morning.
uniform float water_moves : hint_range(0.0, 1.0) = 0.0;

const float EARTH_TILE = 5.0;
const float MARKS_TILE = 3.0;

varying vec3 at;

#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	VERTEX += wander(VERTEX);
	at = VERTEX;
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec2 p = at.xz;
	vec3 field = texture(noise_tex, p / 9.0).rgb;
	vec3 near_field = texture(noise_tex, p / 2.3 + 0.37).rgb;
	float wet = clamp(COLOR.r + (near_field.r - 0.5) * 0.55 * smoothstep(0.02, 0.25, COLOR.r), 0.0, 1.0);
	// Trodden smooth along the middle; at the edges dry, cracked and littered.
	float worn = clamp(COLOR.g + (near_field.g - 0.5) * 0.7, 0.0, 1.0);

	// The same earth twice, at different sizes and turned, so that it never shows its repeat.
	vec2 turned = vec2(p.x * 0.79 - p.y * 0.61, p.x * 0.61 + p.y * 0.79);
	vec3 c = as_light(mix(texture(earth_tex, p / EARTH_TILE).rgb, texture(earth_tex, turned / 3.1 + 0.4).rgb, smoothstep(0.40, 0.60, field.b)));
	vec2 slope = texture(earth_normal, p / EARTH_TILE).xy * 2.0 - 1.0;

	vec4 marks = texture(marks_tex, p / MARKS_TILE);
	vec4 marks_n = texture(marks_normal, p / MARKS_TILE) * 2.0 - 1.0;
	// Mud cracks where water stood and has gone.
	float cracked = smoothstep(0.58, 0.76, field.r + (0.5 - worn) * 0.22) * (1.0 - smoothstep(0.35, 0.6, wet)) * (1.0 - swept);
	float grit = mix(0.95, 0.40, worn);
	float straw = marks.b * smoothstep(0.30, 0.75, COLOR.b + (near_field.b - 0.5) * 0.8);
	// Feet leave prints where it is soft, neither dust nor water.
	float soft = smoothstep(0.10, 0.30, wet + (field.g - 0.45) * 0.8) * (1.0 - smoothstep(0.70, 0.9, wet));

	c *= mix(0.90, 1.12, field.g) * mix(0.93, 1.08, worn);
	c *= 1.0 - marks.r * cracked * 0.55;
	c *= 1.0 + (marks.g - 0.22) * 0.50 * grit;
	c *= 1.0 + (marks.a - 0.5) * 0.55 * soft;
	c = mix(c, vec3(0.62, 0.47, 0.25), straw * 0.72);
	slope += marks_n.xy * mix(0.55, 1.0, cracked) * grit * 0.75 + marks_n.zw * soft * 1.1;
	if (swept > 0.0) {
		vec3 broom = texture(swept_tex, turned / 2.6).rgb;
		float kept = swept * smoothstep(0.62, 0.40, field.r) * (1.0 - wet);
		slope += (broom.rg * 2.0 - 1.0) * kept * 1.0;
		c *= 1.0 + (broom.b - 0.5) * 0.45 * kept;
	}

	// Damp earth is darker; standing water is darker still, flat, and shows the sky.
	float damp = smoothstep(0.08, 0.50, wet);
	float pool = smoothstep(0.72, 0.80, wet + (marks.g - 0.3) * 0.10 - (marks.a - 0.5) * 0.25);
	c *= mix(vec3(1.0), vec3(0.56, 0.50, 0.45), damp);
	c = mix(c, vec3(0.085, 0.066, 0.044), pool * 0.80);
	slope *= 1.0 - pool * 0.97;
	if (water_moves > 0.0) {
		vec2 ripple = vec2(texture(noise_tex, p * 0.9 + vec2(0.03, 0.05) * TIME).r, texture(noise_tex, p * 0.9 - vec2(0.04, 0.02) * TIME + 0.4).r) - 0.5;
		slope += ripple * pool * water_moves * 0.22;
	}
	// Pigment between bunches of rice. The bands run along the bund,
	// becoming the entire crop in the distance where no blades are drawn.
	if (COLOR.a < 0.999) {
		float band = smoothstep(-0.3,0.35,cos(p.y*0.34) + sin(p.x*0.14));
		float stalks = smoothstep(0.11,0.8,field.r + near_field.r * 0.28);
		vec3 green = mix(vec3(0.047,0.125,0.061), vec3(0.155,0.215,0.038), band);
		float away = smoothstep(8.0, 24.0, distance(at, CAMERA_POSITION_WORLD));
		green *= 0.52 + 0.6 * stalks + 0.33 * away;
		c = mix(c, green, (1.0-COLOR.a) * (0.62+0.38*away) * smoothstep(0.1,0.47,near_field.b + away));
	}
	// The swept floor already carries the distance to its four walls.
	// Darken the join in proportion to the part of the sky it cannot see.
	// Three fixed rope beds interrupt the soft light too.
	if (swept > 0.5 && max(abs(p.x),abs(p.y)) < 4.63) {
		vec2 town = max(vec2(0.0),abs(p - vec2(-2.30,-1.6)) - vec2(0.79,0.31));
		vec2 yard = max(vec2(0.0),abs(p - vec2(-2.4,0.75)) - vec2(0.79,0.31));
		vec2 rug = p - vec2(2.58,-1.60);
		vec2 bed = max(vec2(0.0),abs(vec2(dot(rug,vec2(0.574,-0.819)),dot(rug,vec2(0.819,0.574)))) - vec2(0.76,0.30));
		float shade = 1.0 - smoothstep(0.0,0.55,sqrt(min(dot(bed,bed),min(dot(town,town),dot(yard,yard)))));
		float foot = 1.0 - smoothstep(0.0,0.84,4.5-max(abs(p.x),abs(p.y)));
		c *= mix(vec3(1.0),vec3(0.53,0.49,0.45),max(foot,shade));
	}
	ALBEDO = as_seen(c) * tint.rgb;
	NORMAL_MAP = vec3(clamp(slope, vec2(-0.95), vec2(0.95)) * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(mix(0.95, 0.62, damp), 0.045, pool);
	// Water down in the drain sees the walls more than the sky.
	SPECULAR = mix(0.10, mix(0.5, 0.20, water_moves), max(damp * 0.4, pool));
	LANE_LIGHT_ON_RELIEF;
}
