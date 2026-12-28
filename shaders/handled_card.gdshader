shader_type canvas_item;
render_mode unshaded;

// Sun-worn stock, scuffed corners and an incomplete ring from
// the tin. Marks on the reverse mirror those on the face.
uniform bool reverse = false;
uniform bool carried = true;
uniform sampler2D fibre : filter_linear, repeat_enable;

void fragment() {
	vec2 xy = vec2(reverse ? 1.0-UV.x : UV.x, UV.y);
	vec2 p = xy*vec2(1012.,484.);
	vec2 n = texture(fibre,p*vec2(.00087,.00168)).rg-.5;
	vec2 nick = texture(fibre,p*.007).rg-.5;
	float speck = texture(fibre,p*.0023).b-.5;
	float fibre_line = texture(fibre,p*vec2(.0011,.013)).r-.5;
	float s = min(min(p.x,1012.-p.x),min(p.y,484.-p.y));
	float edge = min(min(p.x+484.-p.y - 17.,1012.-p.x+p.y-8.),s);
	float fray = (1.-smoothstep(1.,28.,edge+2.*nick.x));
	float side = (xy.x-.27)*(xy.x-.27)*.5;
	vec3 paper = mix(vec3(.965,.881,.699),vec3(.887,.767,.57),side+xy.y*.29);
	paper += speck*.033 + n.x*.044 + fibre_line*.041;
	if (carried) {
		vec2 about = (p - vec2(89.,386.)) * vec2(1.,1.002);
		float mark = length(about) - 174.0 + n.x*1.24+speck*1.15;
		float stain = exp(-abs(mark)*.27)*.23+exp(-abs(mark+6.)*.25)*.10;
		float breaks = cos(atan(about.y,about.x)*7.+n.y*2.)*.51+.55;
		paper -= vec3(.42,.62,.68) * ((stain+.049*(1.-smoothstep(-7.,3.,mark)))*clamp(.52+breaks*.7+nick.y,.08,1.));
		float fold = p.x - 743. - 8.*xy.y+fibre_line*.48;
		float scar = exp(-abs(fold)*.42)*.114+exp(-abs(fold)*.072)*.065;
		paper += (.083*exp(-abs(fold+3.)*.53)-scar);
		paper -= vec3(.035,.069,.112)*fray;
		paper += .054*exp(-abs(p.x+484.-p.y-52.)*.136);
	}
	paper -= vec3(.069,.090,.11)*exp(-max(edge,0.)*.16);
	float opacity = smoothstep(-.6,1.2,edge+nick.x*2.4-1.);
	COLOR = vec4(paper,COLOR.a*opacity);
}
