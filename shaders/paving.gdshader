shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Brick on edge, along the kūcha. The middle of each course is
// disturbed by a line of smaller bricks carrying wash water away.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	VERTEX += wander(VERTEX);
}

float fired(vec2 cell) {
	vec3 c = fract(vec3(cell.xyx)*vec3(0.14081,0.1027,0.1572));
	c += dot(c,c.yzx+18.49);
	return fract((c.x+c.z)*c.y);
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec2 p = UV;
	vec3 patina = texture(noise_tex,p/1.45).rgb;
	vec3 large = texture(noise_tex,p/5.64+0.36).rgb;
	vec3 grit = as_light(texture(earth_tex,p/2.88).rgb);
	float grit_l = dot(grit,vec3(0.39,0.51,0.1));
	float middle = abs(p.y-6.64+(large.r-0.5)*0.056);
	float edge = min(min(p.y,13.90-p.y),min(p.x,24.44-p.x));
	vec2 drift = p + 0.038*(large.rg-0.5)+0.009*(patina.rg-0.5);
	bool turned = middle<0.234 || edge<0.23;
	vec2 unit = turned ? vec2(0.203,0.064) : vec2(0.063,0.209);
	vec2 offset = drift/unit;
	offset.x += 0.45*mod(floor(offset.y),2.0);
	vec2 cell = floor(offset);
	vec2 signed_position = fract(offset)-0.5;
	vec2 line = (0.5-abs(signed_position))*unit;
	float gap = min(line.x,line.y);
	float h = fired(cell);
	float rub = smoothstep(0.32,0.60,large.b+0.19*patina.r);
	vec2 span = fwidth(drift);
	float soft = clamp(0.67*max(span.x,span.y),0.00037,0.030);
	float nearby = 1.0-smoothstep(0.014,0.077,max(span.x,span.y));
	float inset = mix(0.0016,0.0047,patina.r);
	float raised = smoothstep(inset-soft,0.0031+inset+soft,gap);
	float shoulder = (1.0-smoothstep(0.001,0.013,gap))*nearby;
	float clay = mix(0.49,h,nearby*0.67);
	vec3 color = mix(vec3(0.215,0.084,0.042),vec3(0.47,0.266,0.137),clay);
	color *= (0.68+grit_l*0.73)*(0.82+patina.b*0.38);
	color *= 1.0+(large.g-0.50)*0.46;
	color *= mix(0.52,1.00,mix(0.90,raised,nearby));
	vec3 powder = vec3(0.425,0.282,0.161)*(0.74+grit_l*0.72);
	color = mix(color,powder,0.64*rub);
	float dip = 1.0-smoothstep(0.063,0.088,middle);
	float wet = (1.0-smoothstep(0.118,0.72,middle+0.42*(patina.g-0.5)))*smoothstep(0.12,0.68,large.g);
	color *= 1.0-0.26*dip-0.37*wet-0.33*(1.0-smoothstep(0.0,0.69,edge));
	float shine = dip*smoothstep(0.33,0.62,large.b+0.13*patina.r);
	color = mix(color,vec3(0.066,0.056,0.038),shine*0.72);
	vec2 n = texture(earth_normal,p/2.88).rg*2.0-1.0;
	n *= 0.29;
	vec2 bevel = line.x<line.y ? vec2(sign(signed_position.x),0.0) : vec2(0.0,-sign(signed_position.y));
	n += shoulder*(1.0-0.36*rub)*0.34*bevel;
	n *= 1.0-shine*0.96;
	NORMAL_MAP = normalize(vec3(n,1.0))*0.5+0.5;
	ALBEDO = as_seen(color);
	ROUGHNESS = 0.97-0.18*wet-0.52*shine;
	SPECULAR = 0.15+0.46*shine;
	LANE_LIGHT_ON_RELIEF;
}
