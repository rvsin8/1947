shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

#include "seen.gdshaderinc"

varying vec3 ink;
varying float glaze;

void vertex() {
	vec2 p = VERTEX.xz;
	float distance_to_eye = distance(VERTEX,CAMERA_POSITION_WORLD);
	// The last blades sink into the green pigment of the distant field.
	VERTEX.y -= 1.54*smoothstep(18.0,26.0,distance_to_eye);
	float tip = UV.y;
	float breeze = sin(dot(p,vec2(0.66,0.22)) - TIME*2.25) + 0.55*sin(p.y*0.95 + p.x*0.44 - TIME*2.76);
	VERTEX.xz += vec2(0.106,0.056) * (breeze + 0.68) * tip * tip;
	// A travelling wave shows the silver undersides for a breath.
	float sweep = sin(p.x*0.71 + p.y*0.27 - TIME*1.72);
	float stripe = 0.5 + 0.5 * sin(p.x*0.87 + 0.7*sin(p.y*0.76) + 0.7*sweep);
	float ripple = smoothstep(0.42, 1.22, sweep + 0.27*breeze);
	float swathe = smoothstep(-0.1,0.22,cos(p.y*0.34) + sin(p.x*0.14));
	vec3 dark = mix(vec3(0.021,0.108,0.066), vec3(0.059,0.132,0.038), swathe);
	vec3 silk = mix(vec3(0.129,0.326,0.098), vec3(0.378,0.414,0.096), swathe);
	glaze = smoothstep(0.53,1.0,tip) * (0.28 + 0.72*stripe + 0.82*ripple);
	silk = mix(silk, vec3(0.543,0.514,0.123), 0.22 + 0.41*ripple);
	dark = mix(dark, vec3(0.018,0.067,0.054), 0.58);
	ink = mix(dark,silk,tip*0.75 + 0.23*stripe) * COLOR.rgb;
	NORMAL = normalize(vec3(0.18*breeze,1.0,0.21*stripe));
}

void fragment() {
	ALBEDO = as_seen(ink + glaze * vec3(0.173,0.139,0.043));
	ROUGHNESS = 0.97;
	BACKLIGHT = vec3(0.095,0.091,0.013);
}
