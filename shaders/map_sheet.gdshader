shader_type canvas_item;
// North is up. The near sheet has more penwork. Both are linear in lon/lat.
uniform sampler2D sheet_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D punjab_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 sheet_rect;   // west, north, width, height
uniform vec4 punjab_rect;
uniform vec2 view_center;
uniform vec2 view_span;
uniform float punjab_mix : hint_range(0.0, 1.0) = 0.0;
uniform float stain : hint_range(0.0, 1.0) = 0.0;

vec2 to_uv(vec2 lonlat, vec4 rect) {
	return vec2(lonlat.x - rect.x, rect.y - lonlat.y) / rect.zw;
}

// A dab of yellow earth on absorbent paper. Its long axis follows the
// fall of the rivers towards the south-west. There is no political outline.
vec3 ochre(vec3 c, vec2 place) {
	vec2 d = place - vec2(74.1, 31.45);
	vec2 p = vec2(dot(d, vec2(.90, .44)), dot(d, vec2(-.44, .90))) / vec2(5.4, 2.45);
	float grain = dot(c, vec3(.32, .51, .17));
	float tooth = sin(d.x*2.8 + d.y*2.1)*.039 + sin(d.y*6.2 - d.x*1.6)*.033
			+ sin(d.x*20.0)*sin(d.y*28.0)*.018;
	float radius = length(p) + tooth + .19*(grain - .78);
	float reach = stain*1.27 - radius;
	float edge = smoothstep(-.05, .10, reach) * (1.0-smoothstep(.10, .25, reach));
	float wet = smoothstep(-.14, .40, reach) * (1.0 - smoothstep(.38, 1.20, radius));
	float pigment = (wet + edge*.74*(1.0-stain)) * smoothstep(.0, .22, stain);
	return c * (1.0 + vec3(.074, -.028, -.20)*pigment);
}

void fragment() {
	vec2 lonlat = view_center + (UV - 0.5) * view_span * vec2(1.0, -1.0);
	vec3 c = texture(sheet_tex, to_uv(lonlat, sheet_rect)).rgb;
	vec2 puv = to_uv(lonlat, punjab_rect);
	vec2 lip = min(puv, 1.0 - puv);
	c = mix(c, texture(punjab_tex, puv).rgb, punjab_mix * smoothstep(0.0, 0.05, min(lip.x, lip.y)));
	if (stain > 0.0 && min(lip.x, lip.y) > -.025) {
		c = ochre(c, lonlat);
	}
	// The sheet falls into shadow towards the bottom, where the captions sit.
	c *= mix(1.0, 0.76, smoothstep(0.62, 0.98, UV.y));
	COLOR = vec4(c, COLOR.a);
}
