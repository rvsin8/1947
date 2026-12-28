// Smoke that drifts and flames that flicker inside the rooftop picture's far layer. Needs `layer_tex`,
// `motion_tex` and `clock` in the shader that includes it.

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

vec3 smoke_and_fire(vec2 uv, vec2 p, vec2 size) {
	vec3 motion = texture(motion_tex, uv).rgb;
	vec2 drift = (motion.rg - 128.0 / 255.0) * 128.0;
	float flow = length(drift);
	// Billows turn over slowly while they climb.
	vec2 curl = vec2(noise(p * 0.017 + vec2(0.0, clock * 0.32)) - 0.5, noise(p * 0.017 + vec2(37.0, clock * 0.27)) - 0.5);
	vec2 churn = curl * min(flow * 0.55, 20.0);
	// Two copies of the picture, half a cycle apart, each sliding along the drift and fading before it jumps back.
	float cycle = clock / 6.5;
	float a = fract(cycle);
	float b = fract(cycle + 0.5);
	vec3 first = texture(layer_tex, uv - (drift * (a - 0.35) + churn) / size).rgb;
	vec3 second = texture(layer_tex, uv - (drift * (b - 0.35) + churn) / size).rgb;
	vec3 c = mix(first, second, abs(a * 2.0 - 1.0));
	// Flames lick upward and flicker.
	float flame = motion.b;
	if (flame > 0.004) {
		vec2 lick = vec2(noise(vec2(p.x * 0.10, p.y * 0.09 + clock * 5.0)) - 0.5, noise(vec2(p.x * 0.13 + 9.0, p.y * 0.07 + clock * 6.5)) - 0.35);
		vec3 hot = texture(layer_tex, uv + lick * vec2(9.0, 15.0) * flame / size).rgb;
		float beat = 0.72 + 0.62 * noise(vec2(clock * 5.2, floor(p.x / 160.0) * 7.0)) * (0.7 + 0.6 * noise(p * 0.12 + vec2(0.0, clock * 4.0)));
		c = mix(c, hot * beat + vec3(0.30, 0.10, 0.01) * flame * (beat - 0.6), clamp(flame * 1.6, 0.0, 1.0));
	}
	return c;
}
