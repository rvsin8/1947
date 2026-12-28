shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Cotton coverlets in the sun. The lining folds over the rope.
// UV2 contains the fraction hanging and its length below the rope.
// A narrow running stitch follows the cuts on both faces.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D prints_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float breeze = 1.0;
#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	VERTEX += wander(VERTEX);
	float t = TIME*1.05+VERTEX.x*0.24+VERTEX.z*0.37;
	float hang = UV2.x;
	VERTEX.z += (0.092*sin(t)+0.022*cos(t*1.49+UV.x*3.1-UV2.y*2.2))*hang*hang*breeze;
	VERTEX.y += 0.012*hang*cos(t+UV.x*3.7)*breeze;
}

float lozenge(vec2 p) {
	return abs(p.x)+abs(p.y);
}

float below(float limit,float val,float feather) {
	return 1.0-smoothstep(limit-feather,limit+feather,val);
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec2 q = vec2(UV.x/2.06+0.5,UV2.x);
	vec2 foot = fwidth(q);
	float soft = clamp(0.49*max(foot.x,foot.y),0.00037,0.046);
	float edge = min(min(q.x,1.0-q.x),1.0-q.y);
	float serial = floor(COLOR.a*12.0+0.5);
	vec3 main = COLOR.rgb;
	vec3 wheat = vec3(0.74,0.54,0.27);
	vec3 lac = vec3(0.35,0.034,0.021);
	vec3 indigo = vec3(0.016,0.054,0.088);
	vec3 ochre = vec3(0.64,0.215,0.018);
	vec3 other = mod(serial,2.0)>0.5 ? wheat : ochre;
	if (main.r>0.43) { other = mod(serial,2.0)>0.5 ? lac : indigo; }
	vec3 third = mod(serial,3.0)>1.0 ? indigo : lac;
	if (main.r<0.10) { third = mix(lac,ochre,0.33); }
	vec2 p = vec2(q.x,UV2.y*0.59);
	vec3 print_mark = texture(prints_tex,UV*2.41).rgb;
	float rub = texture(noise_tex,UV*0.72+vec2(serial)).r;
	float sprigs = print_mark.g*smoothstep(0.35,0.81,rub);
	vec3 color = mix(main,other,sprigs*0.52);
	vec2 cuts = abs(fract(p*vec2(6.0,5.0)+0.5)-0.5);
	float join = min(cuts.x,cuts.y);
	float block = mod(serial,3.0);
	if (block<0.5) {
		vec2 diamond = fract(p*vec2(4.0,3.0))-0.5;
		float d = lozenge(diamond);
		color = mix(color,other,below(0.33,d,soft*4.0));
		color = mix(color,third,below(0.225,d,soft*4.0));
		color = mix(color,other,below(0.086,d,soft*4.0));
	} else if (block<1.5) {
		float repeat = 4.0+mod(serial,2.0)*2.0;
		vec2 cell = fract(q*repeat)-0.5;
		float star = min(lozenge(cell)*0.72,max(abs(cell.x),abs(cell.y)));
		float big = lozenge(vec2(q.x-0.5,q.y-0.44));
		color = mix(color,third,below(0.368,big,soft));
		color = mix(color,other,below(0.339,big,soft));
		color = mix(color,main,below(0.30,big,soft));
		color = mix(color,other,below(0.204,star,soft*repeat));
		color = mix(color,main,below(0.125,star,soft*repeat));
	} else {
		float patch = mod(floor(p.x*6.0)+floor(p.y*5.0),2.0);
		float across = 0.5+0.5*sin(62.83*q.y);
		color = mix(color,mix(third,main,0.16+sprigs*0.63),0.80*patch);
		color = mix(color,other,below(0.009,join,soft*6.0)*across);
	}
	if (UV.y<0.0) {
		color = mix(color,mix(main,wheat,0.13),0.78);
		color = mix(color,other,print_mark.g*0.52);
	}
	float along = min(q.x,1.0-q.x)<(1.0-q.y) ? q.y : q.x;
	float saw = abs(fract(along*12.0)-0.5);
	float points = 0.115-saw*0.137;
	color = mix(color,other,below(points,edge,soft));
	color = mix(color,third,below(0.057,edge,soft));
	color = mix(color,other,below(0.014,edge,soft));
	float rhombus = saw+abs(edge-0.036)*18.0;
	color = mix(color,wheat,below(0.25,rhombus,soft*14.0));
	vec2 diag = UV*mat2(vec2(0.71,-0.71),vec2(0.71,0.71));
	vec2 run = fract(diag*12.0);
	float stitch = min(abs(run.x-0.5),abs(run.y-0.5));
	float detail = 1.0-smoothstep(0.0008,0.005,soft);
	vec3 weave = as_light(texture(weave_tex,UV/0.056).rgb);
	float ridge = smoothstep(0.009,0.10,stitch);
	color *= mix(0.76,1.0,ridge)*mix(0.87,1.14,rub)*weave*1.78;
	float thread = detail*below(0.025,stitch,soft*14.0);
	color = mix(color,wheat,thread*step(0.42,fract((diag.x+diag.y)*71.0))*0.62);
	ALBEDO = as_seen(color);
	ROUGHNESS = 0.91;
	SPECULAR = 0.12;
	NORMAL_MAP = texture(weave_normal,UV/0.056).xyz;
	NORMAL_MAP_DEPTH = 0.33;
	BACKLIGHT = color*vec3(0.32,0.22,0.115);
	LANE_LIGHT_ON_RELIEF;
}
