shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Local coordinates survive the turn between the architectural walk
// and the story. On the bank, flagstones laid across the long axis.
// On the posts and dome the same broken lime wash carries up the wall.
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 face;
#include "seen.gdshaderinc"

void vertex(){
	local = VERTEX;
	face = NORMAL;
}

void fragment(){
	vec3 n = abs(face);
	vec2 p = n.y>.67 ? local.xz : (n.x>n.z ? local.zy : local.xy);
	vec3 lime = as_light(texture(plaster,p*.47).rgb);
	vec3 m = texture(weather,p*.136).rgb;
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.9))*(.86+.19*m.r+.16*m.g);
	c *= mix(vec3(.9),min(lime*1.63,vec3(1.3)),.31);
	float ff = 1.-smoothstep(.033,.155,max(fwidth(p.x),fwidth(p.y)));
	if (n.y>.84 && local.y<.02) {
		float row = floor(p.y/.642);
		vec2 q = vec2(p.x/1.263+.5*mod(row,2.),p.y/.642);
		vec2 edge = abs(fract(q)-.5);
		float line = max(edge.x,edge.y);
		float joint = smoothstep(.489,.499,line);
		float stone = fract(sin(dot(floor(q),vec2(4.02,122.91)))*914.1);
		c *= 1.-.16*stone-.54*joint*ff;
		c = mix(c,c*vec3(.47,.52,.48),smoothstep(.55,.82,m.b)*.24);
	} else {
		float foot = (1.-smoothstep(-.04,1.03,local.y))*smoothstep(.24,.72,m.b);
		float rust = smoothstep(.67,.86,m.r)*smoothstep(.40,.81,m.g);
		c *= vec3(1.)-foot*vec3(.26,.30,.38)-rust*vec3(.14,.176,.27);
	}
	ALBEDO = as_seen(c);
	NORMAL_MAP = texture(grain,p*.47).xyz;
	NORMAL_MAP_DEPTH = .192;
	ROUGHNESS = .79;
	SPECULAR = .16;
}
