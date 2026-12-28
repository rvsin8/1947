shader_type canvas_item;
// Lays the map out on screen: the whole sheet, a finer drawing of Punjab for the close view, and
// the paint and ink that come and go on top. All sheets are linear in longitude and latitude.

uniform sampler2D sheet_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D punjab_tex : filter_linear_mipmap, repeat_disable;

// Each rectangle is west, north, width, height in degrees.
uniform vec4 sheet_rect;
uniform vec4 punjab_rect;

uniform vec2 view_center;
uniform vec2 view_span;
uniform float punjab_mix : hint_range(0.0, 1.0) = 0.0;
// How far each wash has spread, and how strong it is.
uniform float whole_spread : hint_range(0.0, 1.0) = 0.0;
uniform float whole_strength : hint_range(0.0, 1.0) = 0.0;

vec2 to_uv(vec2 lonlat, vec4 rect) {
	return vec2(lonlat.x - rect.x, rect.y - lonlat.y) / rect.zw;
}

float inside(vec2 uv, float feather) {
	vec2 d = min(uv, 1.0 - uv);
	return smoothstep(0.0, feather, min(d.x, d.y));
}

void fragment() {
	vec2 lonlat = view_center + (UV - 0.5) * view_span * vec2(1.0, -1.0);
	vec3 c = texture(sheet_tex, to_uv(lonlat, sheet_rect)).rgb;
	vec2 puv = to_uv(lonlat, punjab_rect);
	c = mix(c, texture(punjab_tex, puv).rgb, punjab_mix * inside(puv, 0.05));
	// Diffuse pigment around the two cities, with no political outline.
	float radius = length((lonlat - vec2(74.6, 31.55)) * vec2(0.82, 1.0));
	float tint = 1.0 - smoothstep(0.0, 4.3, radius + 4.3 * (1.0 - whole_spread));
	c *= mix(vec3(1.0), vec3(1.0, 0.79, 0.53), tint * whole_strength);
	// The sheet falls into shadow towards the bottom, where the captions sit.
	c *= mix(1.0, 0.76, smoothstep(0.62, 0.98, UV.y));
	COLOR = vec4(c, COLOR.a);
}
