shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

#include "seen.gdshaderinc"

varying vec3 ink;
varying float glaze;

void vertex() {
	vec2 p = VERTEX.xz;
	float tip = UV.y;
	float breeze = sin(dot(p,vec2(0.66,0.22)) - TIME*2.25) + 0.55*sin(p.y*0.95 + p.x*0.44 - TIME*2.76);
	VERTEX.xz += vec2(0.08,0.036) * (breeze + 0.44) * tip * tip;
	float stripe = 0.5 + 0.5 * sin(p.x*0.87 + 0.7*sin(p.y*0.76) + 0.7*sin(p.x*0.71 - TIME*1.7));
	float swathe = smoothstep(-0.1,0.22,cos(p.y*0.34) + sin(p.x*0.14));
	vec3 dark = mix(vec3(0.048,0.111,0.051), vec3(0.101,0.139,0.039), swathe);
	vec3 silk = mix(vec3(0.237,0.336,0.085), vec3(0.47,0.433,0.105), swathe);
	glaze = smoothstep(0.74,1.0,tip) * (0.4 + 0.6*stripe);
	ink = mix(dark,silk,tip*0.75 + 0.23*stripe) * COLOR.rgb;
	NORMAL = normalize(vec3(0.18*breeze,1.0,0.21*stripe));
}

void fragment() {
	ALBEDO = as_seen(ink + glaze * vec3(0.054,0.047,0.003));
	ROUGHNESS = 0.97;
	BACKLIGHT = vec3(0.14,0.10,0.01);
}
