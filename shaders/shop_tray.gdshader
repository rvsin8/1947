shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One dented brass plate in the sisters' shop. The worn circles are there
// whether or not a cup is standing in one. Local dimensions in metres.
#include "seen.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int served = 0;
varying vec2 flat_position;

void vertex() {
	flat_position = VERTEX.xz;
}

float stroke(float d, float width, float aa) {
	return 1.0 - smoothstep(width-aa, width+aa, abs(d));
}

void fragment() {
	vec2 p = flat_position;
	float aa = max(fwidth(p.x), fwidth(p.y)) * 0.68 + 0.00005;
	float resolve = 1.0 - smoothstep(0.0007, 0.0045, aa);
	vec3 age = texture(noise_tex, p * 7.0).rgb;
	vec3 nicks = texture(noise_tex, p * 49.0).rgb;
	float radius = length(p);
	float r = radius + (age.b - 0.5) * 0.0014;
	float a = atan(p.y, p.x + 0.000001);
	float beading = cos(42.0*a);
	float inside = stroke(r-0.148, 0.0006, aa) + stroke(r-0.151, 0.0004, aa);
	float leaves = stroke(abs(r-0.164) - 0.006 * (1.0 + cos(24.0*a)), 0.00064, aa);
	float border = max(stroke(r-0.181, 0.00098, aa), stroke(r-0.188+0.0018*beading, 0.00076, aa));
	float petal = stroke(abs(r-0.03)-0.008*(1.0+cos(8.0*a)), 0.00073, aa);
	float incised = max(max(inside, border), max(leaves, petal)) * resolve;
	float bright = max(stroke(r-0.198,0.0019,aa),stroke(r-0.185,0.001,aa));
	float shade = 1.0;
	float marks = 0.0;
	vec2 foot = vec2(0.091,0.0);
	for (int i=0; i<3; i++) {
		float d = length(p-foot);
		marks = max(marks, stroke(d - 0.028 + (age.g - 0.5)*0.0028,0.0019,aa));
		if(i >= served) {
			shade *= 0.26 + smoothstep(0.024,0.034,d)*0.47 + smoothstep(0.026,0.063,d)*0.27;
		}
		foot = vec2(-0.5*foot.x + 0.8660254*foot.y, -0.8660254*foot.x - 0.5*foot.y);
	}
	// Light falls across the tooling and the rolled lip. Dark recesses
	// are tarnished. Finger-worn places at the edge catch more light.
	vec3 brass = mix(vec3(0.34,0.157,0.045), vec3(0.929,0.718,0.336), age.r);
	float wear = (0.9 + nicks.r * 0.23) * (1.0 + 0.38*bright - 0.61*incised - 0.29*marks*age.g);
	ALBEDO = as_seen(brass * wear * shade);
	METALLIC = 0.42 + bright * 0.18;
	ROUGHNESS = 0.21 + age.g * 0.22 + incised * 0.18;
	SPECULAR = 0.68;
}
