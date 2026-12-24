shader_type canvas_item;
// Lays the map out on screen: the whole sheet, a finer drawing of Punjab for the close view, and
// the paint and ink that come and go on top. All sheets are linear in longitude and latitude.

uniform sampler2D sheet_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D punjab_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D divided_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D whole_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D ink_tex : filter_linear_mipmap, repeat_disable;

// Each rectangle is west, north, width, height in degrees.
uniform vec4 sheet_rect;
uniform vec4 punjab_rect;
uniform vec4 ink_rect;

uniform vec2 view_center;
uniform vec2 view_span;
uniform float punjab_mix : hint_range(0.0, 1.0) = 0.0;
// How far each wash has spread, and how strong it is.
uniform float divided_spread : hint_range(0.0, 1.0) = 0.0;
uniform float divided_strength : hint_range(0.0, 1.0) = 0.0;
uniform float whole_spread : hint_range(0.0, 1.0) = 0.0;
uniform float whole_strength : hint_range(0.0, 1.0) = 0.0;
// The partition line is drawn from north to south.
uniform float line_drawn : hint_range(0.0, 1.0) = 0.0;
uniform float line_strength : hint_range(0.0, 1.0) = 0.0;

vec2 to_uv(vec2 lonlat, vec4 rect) {
	return vec2(lonlat.x - rect.x, rect.y - lonlat.y) / rect.zw;
}

float inside(vec2 uv, float feather) {
	vec2 d = min(uv, 1.0 - uv);
	return smoothstep(0.0, feather, min(d.x, d.y));
}

// The washes are multiply tints; alpha holds the order in which the paint reaches each spot.
vec3 paint(vec3 paper, vec4 wash, float spread, float strength) {
	float reached = smoothstep(wash.a - 0.07, wash.a + 0.07, spread * 1.14 - 0.07);
	return paper * mix(vec3(1.0), wash.rgb, reached * strength);
}

void fragment() {
	vec2 lonlat = view_center + (UV - 0.5) * view_span * vec2(1.0, -1.0);
	vec3 c = texture(sheet_tex, to_uv(lonlat, sheet_rect)).rgb;
	vec2 puv = to_uv(lonlat, punjab_rect);
	c = mix(c, texture(punjab_tex, puv).rgb, punjab_mix * inside(puv, 0.05));
	float here = step(0.0, min(min(puv.x, puv.y), min(1.0 - puv.x, 1.0 - puv.y)));
	c = paint(c, texture(divided_tex, puv), divided_spread, divided_strength * here);
	c = paint(c, texture(whole_tex, puv), whole_spread, whole_strength * here);
	vec2 iuv = to_uv(lonlat, ink_rect);
	vec4 ink = texture(ink_tex, iuv);
	float drawn = smoothstep(iuv.y - 0.03, iuv.y + 0.03, line_drawn * 1.06 - 0.03);
	c = mix(c, ink.rgb, ink.a * drawn * line_strength * inside(iuv, 0.002));
	// The sheet falls into shadow towards the bottom, where the captions sit.
	c *= mix(1.0, 0.76, smoothstep(0.62, 0.98, UV.y));
	COLOR = vec4(c, COLOR.a);
}
