shader_type canvas_item;
uniform float clock = 0.0;
uniform vec4 view = vec4(0.0, 0.0, 1.0, 1.0);

#include "smoke.gdshaderinc"

void fragment() {
	vec2 uv = view.xy + UV * view.zw;
	COLOR = vec4(city_light(texture(TEXTURE, uv).rgb, uv, clock), COLOR.a);
}
