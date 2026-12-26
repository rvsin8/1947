shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, world_vertex_coords;

#include "seen.gdshaderinc"
varying vec3 p;

float tooth(vec2 at) {
	vec2 t = fract(at);
	vec2 m = floor(at);
	vec4 a = dot(m,vec2(31.73,176.12)) + vec4(0.,31.73,176.12,207.85);
	vec4 b = fract(sin(a)*6300.26);
	t *= t*(3.-2.*t);
	return mix(mix(b.x,b.y,t.x),mix(b.z,b.w,t.x),t.y);
}
void vertex(){
	p = VERTEX;
	VERTEX.y += 0.009*sin(2.8*p.x + 3.8*p.z - TIME*2.12);
}
void fragment() {
	// Upstream of the first pier the water meets itself in a small eddy.
	vec2 flow = p.xz-vec2(238.0,35.18);
	float radius = length(flow);
	float whirl = atan(flow.y,flow.x)+sin(radius*3.1-TIME*1.9);
	vec2 st = vec2(p.x*2.6, p.z - TIME*0.67);
	float wake = 1.0-smoothstep(0.96,2.55,radius);
	st += wake*vec2(sin(whirl+TIME*1.45),cos(whirl+TIME*1.45))*0.24;
	float irregular = tooth(st*vec2(1.0,0.52));
	float wave = tooth(st*vec2(0.67,5.8) + 1.2*irregular);
	float ink = tooth(st*vec2(0.42,1.7) - vec2(TIME*0.27,0.0) + sin(p.x*1.2));
	float side = smoothstep(2.0,5.8,abs(p.x-238.0) + ink - 0.5);
	float flash = smoothstep(0.747,0.84,wave + ink*0.075);
	float loop = smoothstep(0.79,0.98,sin(whirl*2.0+radius*11.0-TIME*2.9 + wave*1.45)) * wake;
	flash = max(flash,loop*0.56);
	vec3 blue = mix(vec3(0.064,0.155,0.152),vec3(0.227,0.39,0.407),smoothstep(0.26,0.67,ink));
	blue = mix(blue,vec3(0.065,0.098,0.047),side*0.87);
	vec3 glint = vec3(0.62,0.55,0.29) * flash * (1.0 - side);
	ALBEDO = as_seen(blue + glint*0.38);
	EMISSION = as_seen(glint*0.22);
	ROUGHNESS = 0.55;
	SPECULAR = 0.19;
}
