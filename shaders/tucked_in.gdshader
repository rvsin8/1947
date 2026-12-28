shader_type canvas_item;
render_mode unshaded;
uniform sampler2D flecks : filter_linear_mipmap, repeat_enable;
#include "grain.gdshaderinc"

void fragment() {
	vec2 p = vec2(UV.x-0.5,0.5-UV.y)*size;
	p.y += at_height;
	vec3 grit = texture(flecks,p*8.7).rgb;
	float wave = sin((p.y+p.x*1.3)*13.) + 0.38*sin(p.y*24.+0.5);
	float grain = texture(flecks,vec2(p.x*3.36+wave*0.004,p.y*0.271)).g;
	float tooth = texture(flecks,p*14.).r;
	float aa = min(fwidth(p.y),0.005);
	float incised = score(p,aa);
	vec3 dye = on_paper(UV,grit,tooth,grain,incised);
	COLOR *= vec4(pow(max(dye, vec3(.0)),vec3(.455))*vec3(1.0,.97,.86),1.0);
}
