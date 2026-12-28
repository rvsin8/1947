shader_type canvas_item;
render_mode unshaded;

// Soft newsprint, the shadow of type on the other side, the bruise
// of a long crease and the missing edge of a sheet torn against a rule.
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform vec2 extent;
uniform bool note = false;
uniform bool flap = false;
uniform float turn = 1.;
uniform float weekday = 0.;

void fragment() {
	vec2 p = UV*extent;
	vec2 t = p + vec2(0., flap ? 318. : weekday);
	vec2 nick = texture(grain,t*.0039).gb-.5;
	float smudge = texture(grain,t*vec2(.0008,.00125)).g-.5;
	float lines = texture(grain,t*vec2(.001,.017)).r-.5;
	float tooth = texture(grain,t*.027).r-.5;
	float left = p.x+nick.r*2.+tooth*2.;
	float right = extent.x-p.x+smudge*4.+tooth*1.6;
	float across = min(left,right);
	float bottom = extent.y-p.y;
	float edge = min(across,min(p.y,bottom)+nick.g*3.+tooth*2.);
	if (note) {
		float holes = length(vec2(fract((p.x+5.)/35.)-.5,(p.y-10.)/35.))-.078;
		edge = min(edge,holes*35.);
		edge = min(edge,extent.x-p.x+bottom-16.);
	} else if (flap) {
		edge = min(across,min(p.y+8.,bottom+nick.g*4.+tooth*2.));
	} else {
		edge = min(edge,left+p.y-24.+nick.y*5.);
		edge = min(edge,right+bottom-31.+nick.x*8.);
	}

	vec3 sheet = note ? vec3(.974,.895,.702) : vec3(.89,.846,.728);
	sheet += .054*lines+.082*smudge+.036*tooth+.021*nick.x;
	sheet -= vec3(.09,.142,.19)*(exp(-max(edge,0.)*.113)+.34*(1.-smoothstep(0.,44.,edge)));
	if (note) {
		float y = abs(fract((p.y-23.)/39.)-.5);
		sheet -= vec3(.108,.056,.017)*(1.-smoothstep(.006,.021,y));
		sheet -= vec3(.02,.12,.14)*(1.-smoothstep(.07,1.3,abs(p.x-33.)));
	} else {
		float gutter = t.x - 325. + 3.*t.y/extent.y + nick.x;
		float mark = exp(-abs(gutter)*.23)*.16+exp(-abs(gutter)*.062)*.026;
		sheet += .134*exp(-abs(gutter-5.)*.25)-mark;
		float line = abs(fract(t.y/12.+sin(t.x*.097)*.037)-.5);
		float col = abs(fract((t.x+line*4.)/192.)-.5);
		sheet -= .052*(.54+nick.y)*(1.-smoothstep(.06,.27,line))*(1.-smoothstep(.44,.47,col));
		if (flap) {
			sheet *= .985-.16*(1.-turn)-.12*exp(-p.y*.06);
		} else {
			float crease = p.y-318.+.51*nick.r;
			sheet -= .09*exp(-abs(crease)*.18);
		}
	}
	COLOR = vec4(sheet,COLOR.a*smoothstep(-.34,1.19,edge-2.8));
}
