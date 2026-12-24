shader_type spatial;
// Gouache look: banded warm sun ramp, indigo shadows (from ambient), brush-noise albedo,
// optional brick pattern. Shadows pick up the environment ambient colour (set indigo).
render_mode diffuse_lambert;

uniform vec4 albedo : source_color = vec4(0.8, 0.7, 0.55, 1.0);
uniform vec4 sun_tint : source_color = vec4(1.0, 0.84, 0.58, 1.0);
uniform float ramp_edge : hint_range(0.0, 0.9) = 0.3;
uniform float ramp_soft : hint_range(0.01, 0.4) = 0.08;
uniform float brush_scale = 5.0;
uniform float brush_strength : hint_range(0.0, 0.5) = 0.14;
uniform float brick_amount : hint_range(0.0, 1.0) = 0.0;
uniform float emission_amount : hint_range(0.0, 3.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec3 wpos;
varying vec3 wnormal;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash13(i), hash13(i + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(hash13(i + vec3(0.0, 1.0, 0.0)), hash13(i + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(hash13(i + vec3(0.0, 0.0, 1.0)), hash13(i + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(hash13(i + vec3(0.0, 1.0, 1.0)), hash13(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float n = vnoise(wpos * brush_scale) * 0.6 + vnoise(wpos * brush_scale * 3.1) * 0.4;
	vec3 c = albedo.rgb * (1.0 + (n - 0.5) * 2.0 * brush_strength);
	if (brick_amount > 0.0) {
		vec3 an = abs(wnormal);
		float u = an.x > an.z ? wpos.z : wpos.x;
		float row_h = 0.075;
		float row = floor(wpos.y / row_h);
		float uu = u / 0.23 + mod(row, 2.0) * 0.5;
		float fy = fract(wpos.y / row_h);
		float fx = fract(uu);
		float mortar = clamp(step(fy, 0.14) + step(fx, 0.05), 0.0, 1.0);
		float tone = hash13(vec3(floor(uu), row, 1.0));
		c = mix(c, c * (0.82 + 0.3 * tone), brick_amount);
		c = mix(c, c * 0.65 + vec3(0.14, 0.12, 0.09), mortar * brick_amount);
	}
	c *= 1.0 - wetness * 0.35;
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.25, wetness);
	SPECULAR = wetness * 0.4;
	EMISSION = c * emission_amount;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(ramp_edge - ramp_soft, ramp_edge + ramp_soft, ndl);
	float mid = smoothstep(-ramp_soft, ramp_soft + 0.1, ndl) * 0.45;
	float band = max(lit, mid) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * sun_tint.rgb * band / PI;
	vec3 half_vector = normalize(LIGHT + VIEW);
	float shininess = mix(4.0, 64.0, wetness);
	float highlight = pow(max(dot(NORMAL, half_vector), 0.0), shininess);
	SPECULAR_LIGHT += LIGHT_COLOR * sun_tint.rgb * highlight * wetness * 0.4 * max(ndl, 0.0) * ATTENUATION / PI;
}
