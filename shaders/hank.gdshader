shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The ends of a loop follow two wooden pins. Its free length falls
// under its own weight, and a ripple dies away as the hands part.
uniform float apart = 0.14;
uniform float wave = 0.0;
#include "seen.gdshaderinc"

void vertex() {
	float u = clamp(VERTEX.x/0.14,-1.0,1.0);
	float slack = clamp((0.158-apart)/0.092,0.0,1.0);
	float bow = 1.0-u*u;
	VERTEX.x += u*(apart-0.14);
	VERTEX.y -= bow*(0.007+sqrt(slack)*0.101+slack*VERTEX.z*0.043);
	VERTEX.z += bow*(wave*0.009*sin(u*6.2+wave*3.1));
}

void fragment() {
	float thread = 0.83+0.34*clamp(UV.y*0.5,0.0,1.0);
	ALBEDO = as_seen(COLOR.rgb*thread);
	ROUGHNESS = 0.55;
	SPECULAR = 0.39;
	BACKLIGHT = COLOR.rgb*0.22;
}
