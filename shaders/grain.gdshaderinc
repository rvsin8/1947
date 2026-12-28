// Same plank under the graphite in both places. Coordinates are metres.
// Left and right endpoints are unequal where the pencil has slipped.
uniform vec3 marks[6];
uniform vec2 size = vec2(0.108,0.59);
uniform float at_height = 0.97;
uniform float rubbed = -1.0;

float score(vec2 p, float spread) {
	float lead = 0.0;
	for(int i=0;i<6;i++){
		vec3 line = marks[i];
		float y = line.x + (p.x+0.05)*(0.036*cos(float(i+1)*4.7));
		y += 0.00047*sin(p.x*163.+float(i));
		float d = length(vec2(max(max(p.x-line.z,line.y-p.x),0.),p.y-y));
		lead = max(lead,1.-smoothstep(0.00095,0.00193+spread,d));
	}
	return lead;
}

vec3 on_paper(vec2 uv, vec3 grit, float tooth, float grain, float incised) {
	vec3 dye;
	float edge = min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
	if(edge < (0.002+0.008*grit.r)) discard;
	float fold = abs(uv.x-0.305-0.032*uv.y);
	float creased = 1.-0.19*exp(-fold*93.)+0.14*exp(-abs(fold-0.008)*140.);
	dye = vec3(0.89,0.803,0.593)*(0.846+0.28*tooth)*creased;
	float rows = (1.-uv.y+sin(uv.x*4.7-0.68)*0.018);
	float within = (1.-smoothstep(0.336,0.464,abs(uv.x-0.5)+grit.g*0.042));
	float area = within * smoothstep(0.015,0.077,rows)*(1.-smoothstep(0.946,0.994,rows));
	float laid = 1.-smoothstep(rubbed-0.043,rubbed+0.027,rows);
	float stroke = 0.048*sin(rows*6.283*26.+grit.b*1.7);
	float graphite = clamp(0.62+stroke+(grain-0.47)*0.84+(tooth-0.46)*0.67,0.0,1.);
	dye = mix(dye,vec3(0.018,0.016,0.028),graphite*area*laid*(1.-0.96*incised));
	return dye;
}
