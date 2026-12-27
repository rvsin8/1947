shader_type canvas_item;
#include "birds.gdshaderinc"
// The handkerchief, seen from above: two pictures of the same cloth, one spread flat and one with all
// four corners tied. Each quarter shows the one that fits.

uniform sampler2D flat_tex : source_color, filter_linear_mipmap;
uniform sampler2D tied_tex : source_color, filter_linear_mipmap;
uniform float tied_0 = 0.0;
uniform float tied_1 = 0.0;
uniform float tied_2 = 0.0;
uniform float tied_3 = 0.0;

void fragment() {
	float right = smoothstep(0.44, 0.56, UV.x);
	float below = smoothstep(0.44, 0.56, UV.y);
	float k = mix(mix(tied_0, tied_1, right), mix(tied_2, tied_3, right), below);
	vec4 a = texture(flat_tex, UV);
	vec4 b = texture(tied_tex, UV);
	// Mixed as cut-out pictures, so that no dark rim appears where only one of them has cloth.
	float alpha = mix(a.a, b.a, k);
	vec3 rgb = mix(a.rgb * a.a, b.rgb * b.a, k) / max(alpha, 0.001);
	// The shadow runs out before the picture does; the cloth itself is not touched.
	vec2 near = smoothstep(vec2(0.0), vec2(0.03), UV) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - UV);
	alpha *= mix(near.x * near.y, 1.0, smoothstep(0.88, 0.99, alpha));
	// Leave the knots and their labels clear. The folded sides tuck under.
	rgb = printed(rgb,(UV-0.5)*vec2(1.36,1.74)+0.5);
	COLOR = vec4(rgb, alpha);
}
