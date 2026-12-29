shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// An original small garden of counting stitches. The three widths of
// red cotton meet under the flower heads. Opposing directions of floss
// catch light differently, as though the two sisters took turns.
uniform sampler2D weave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float steady = 0.0;
uniform bool tray = false;
uniform bool folded = false;
varying vec2 apron;
#include "seen.gdshaderinc"

void vertex() {
	apron = VERTEX.xz;
	float wind = 0.016*sin(TIME*1.2+VERTEX.x*2.6)+0.005*sin(TIME*2.6-UV.x*7.0);
	VERTEX.z += wind * smoothstep(0.10,1.35,UV.y) * (1.0-steady);
}

float inside(float distance_to_edge, float feather) {
	return 1.0-smoothstep(-feather,feather,distance_to_edge);
}

void fragment() {
	vec2 cloth = UV;
	vec3 straw = vec3(0.95,0.54,0.08);
	vec3 saffron = vec3(0.85,0.23,0.031);
	vec3 rose = vec3(0.77,0.112,0.138);
	vec3 bone = vec3(0.94,0.74,0.43);
	vec3 leaf = vec3(0.118,0.246,0.108);
	float foot = max(fwidth(cloth.x),fwidth(cloth.y));
	float softness = clamp(foot*6.3,0.009,0.095);
	float stitching = 1.0-smoothstep(0.002,0.009,foot);
	float streak = texture(noise_tex,cloth*vec2(1.8,0.34)).r;
	// count threads from the selvedge, including an occasional skipped thread
	vec2 count = cloth+vec2(streak-0.5,texture(noise_tex,cloth.yx*1.7).g-0.5)*0.006;
	vec2 q = mix(count,floor(count*410.0)*0.002439,stitching*0.80);
	vec2 v = q/0.204;
	v.x += 0.5*mod(floor(v.y),2.0);
	vec2 p = fract(v)-0.5;
	vec2 a = abs(p);
	float d = a.x+a.y;
	float petal = min(abs(a.x-0.20)+a.y,abs(a.y-0.20)+a.x);
	float down = step(a.x,a.y);
	float alternate = mod(floor(v.x)+floor(v.y),2.0);
	float inner = inside(petal-0.154,softness);
	float field = max(inner,inside(abs(d-0.401)-0.021,softness));
	float dotwork = inside(abs(d-0.114)-0.054,softness);
	field = max(field,dotwork);
	float pair = mod(down+alternate,2.0);
	vec3 silk = mix(mix(straw,saffron,down),mix(rose,bone,down),alternate);
	silk = mix(silk,straw,dotwork);
	float heart = inside(d-0.059,softness);
	silk = mix(silk,leaf,heart);
	field = max(heart,field);
	// End panel and narrow side borders, each worked from the nearest edge
	float edge = min(min(q.x,abs(q.x-1.237)),abs(q.y-1.618)*0.54);
	vec2 step_rows = vec2(0.5-abs(fract((q.x+q.y)/0.087)-0.5),edge/0.087);
	float border = max(inside(abs(step_rows.y-0.3-step_rows.x)-0.21,softness),
			max(inside(abs(edge-0.012)-0.006,foot),inside(abs(edge-0.108)-0.006,foot)));
	float hem = inside(edge-0.124,foot);
	field = mix(field,border,hem);
	silk = mix(silk,mix(straw,bone,step(0.5,step_rows.y)),hem);
	float seam = inside(abs(fract(q.x/0.4123)-0.5)*-0.4123+0.203,foot);
	vec3 cotton = COLOR.rgb*mix(0.73,1.21,streak)*(1.0-0.26*seam);
	float lines = sin(2610.0*mix(q.x,q.y,pair));
	silk *= 0.93+0.08*stitching*lines+0.08*pair;
	vec3 dye = mix(cotton,silk,field);
	vec3 coarse = as_light(texture(weave_tex,cloth/0.060).rgb);
	vec3 cloth_color = dye*mix(coarse*1.76,vec3(1.0),field*0.58);
	if (tray) {
		cloth_color *= 0.31 + 0.69 * smoothstep(0.17,0.227,length(apron));
	}
	if (folded) {
		cloth_color *= mix(vec3(0.34,0.34,0.49),vec3(1.47,1.32,1.2),COLOR.a);
	}
	ALBEDO = as_seen(cloth_color);
	ROUGHNESS = mix(0.97,0.56,field);
	NORMAL_MAP = texture(weave_normal,cloth/0.060).rgb;
	NORMAL_MAP_DEPTH = mix(0.42,0.19,field);
	SPECULAR = mix(0.12,0.32,field);
	BACKLIGHT = ALBEDO*vec3(0.40,0.33,0.22);
}
