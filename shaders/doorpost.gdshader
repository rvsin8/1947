shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "seen.gdshaderinc"
#include "birds.gdshaderinc"
#include "grain.gdshaderinc"
uniform bool bird = false;
uniform bool paper = false;

void fragment() {
	vec2 p = vec2(UV.x-0.5,0.5-UV.y)*size;
	p.y += at_height;
	vec3 grit = texture(flecks,p*8.7).rgb;
	float wave = sin((p.y+p.x*1.3)*13.) + 0.38*sin(p.y*24.+0.5);
	float grain = texture(flecks,vec2(p.x*3.36+wave*0.004,p.y*0.271)).g;
	float tooth = texture(flecks,p*14.).r;
	float aa = min(fwidth(p.y),0.005);
	float incised = score(p,aa);
	vec3 dye;
	if (bird) {
		float light = relief(UV + (grit.xy-0.5)*0.006,1.0);
		float worn = min(1.,smoothstep(0.17,0.62,grain) + tooth*0.83);
		dye = mix(vec3(0.022,0.09,0.14),vec3(0.84,0.664,0.38),light*worn);
		dye *= 0.46+0.91*grain+0.17*grit.b;
	} else if (paper) {
		dye = on_paper(UV,grit,tooth,grain,incised);
	} else {
		dye = vec3(0.59,0.338,0.167)*(0.56+grain*0.83+0.15*tooth);
		dye *= 0.94+0.083*sin(p.x*608.+grain*3.);
		dye = mix(dye,vec3(0.017,0.018,0.032),incised);
	}
	ROUGHNESS = 0.87;
	SPECULAR = 0.24;
	ALBEDO = as_seen(dye);
}
