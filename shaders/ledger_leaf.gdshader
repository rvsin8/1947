shader_type canvas_item;
render_mode unshaded;

uniform bool loose_leaf = false;

// A sheet in the sisters' ledger. Fibres follow the fold, not the window.
float grain(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx+33.33);
	return fract((p.x + p.y) * p.z);
}

float wash(vec2 at) {
	vec2 u = floor(at);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(at));
	return mix(mix(grain(u),grain(u+vec2(1.0,0.0)),f.x),
		mix(grain(u+vec2(0.0,1.0)),grain(u+vec2(1.0)),f.x),f.y);
}

void fragment() {
	vec2 p = UV*vec2(1032.,570.);
	float fold = abs(p.x-(loose_leaf ? 5. : 516.) + 0.55*sin(p.y*0.016));
	float shore = min(min(p.y,570.-p.y),min(p.x,1032.-p.x));
	float salt = grain(floor(p*1.34))-.5;
	float stock = wash(p*vec2(0.036, 0.043));
	float thread = wash(p*vec2(0.72, 0.23));
	float sun = smoothstep(0.04,0.84,UV.x-UV.y*.22+.08);
	vec3 paper = mix(vec3(0.914,0.829,0.669),vec3(0.989,0.927,0.794),sun);
	paper += (stock-.5)*0.034 + (thread-.5)*0.029 + salt*.049;
	paper -= vec3(.058,.069,.070)*(1.-smoothstep(0.,14.,shore+stock*2.));
	paper -= vec3(.11,.105,.08)*exp(-fold*.038);
	paper -= vec3(.29,.26,.20)*exp(-fold*.19);
	paper += .031*exp(-abs(fold-38.)*.05);
	float slope = (1.-smoothstep(0.,74.,UV.x*1032.+(1.-UV.y)*620.));
	paper -= vec3(.115,.13,.138)*slope;
	COLOR = vec4(paper,COLOR.a);
}
