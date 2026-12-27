shader_type canvas_item;
// Each sheet holds two separate panoramas. Inset the central seam so filtering
// can never pick up the edge of the adjoining illustration.
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform vec4 view = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool lower = false;
uniform float dust = 0.0;
uniform float clock = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = view.xy + UV * view.zw;
	vec2 atlas = vec2(uv.x, (uv.y * 466.0 + (lower ? 473.0 : 2.0)) / 941.0);
	vec3 c = texture(picture, atlas).rgb;
	if (dust > 0.0) {
		vec2 p = uv * vec2(1672.0, 466.0);
		float band = smoothstep(0.22, 0.56, uv.y) * (1.0 - smoothstep(0.63, 0.96, uv.y));
		float puff = noise(p * vec2(0.006, 0.011) + vec2(clock * 0.16, clock * 0.05)) * 0.65 + noise(p * vec2(0.017, 0.026) + vec2(clock * 0.30, -clock * 0.07)) * 0.35;
		c = mix(c, vec3(0.83, 0.74, 0.60), clamp(band * smoothstep(0.35, 0.85, puff) * dust, 0.0, 1.0));
	}
	COLOR = vec4(c, COLOR.a);
}
