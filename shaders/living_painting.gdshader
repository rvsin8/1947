shader_type canvas_item;
// A painted scene that moves a little, as if seen through a slowly moving window. Its map gives each
// part a nearness (red), so near things slide past far ones; leaves stir (green), and smoke drifts
// across a sky painted on without the things in front of it (blue).

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D map_tex : filter_linear, repeat_disable;
uniform sampler2D sky_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D drift_tex : filter_linear, repeat_disable;
uniform vec2 size = vec2(2576.0, 720.0);  // Of the picture, in its own pixels.
uniform vec4 view = vec4(0.0, 0.0, 1.0, 1.0);  // The part shown: left, top, width, height.
uniform vec2 slide = vec2(0.0);  // How far the nearest things have moved, in picture pixels.
uniform float pivot = 0.4;  // The nearness that stays still.
uniform float clock = 0.0;
uniform float dust = 0.0;
uniform bool smoking = false;

const int STEPS = 24;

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

// The first thing met on the way from near to far.
vec2 look(vec2 uv) {
	vec2 reach = slide / size;
	float before = 1.0;
	vec2 q = uv;
	for (int i = 0; i <= STEPS; i++) {
		float level = 1.0 - float(i) / float(STEPS);
		q = uv - (level - pivot) * reach;
		if (texture(map_tex, q).r >= level) {
			break;
		}
		before = level;
	}
	// Settle between the last two steps.
	for (int i = 0; i < 3; i++) {
		vec2 nearer = uv - (texture(map_tex, q).r - pivot) * reach;
		q = mix(q, nearer, 0.6);
	}
	return q;
}

vec3 smoke(vec2 uv) {
	vec2 p = uv * size;
	vec2 across = uv * vec2(1.0, size.y / 470.0);  // Both sky textures stop at row 470.
	vec2 drift = (texture(drift_tex, across).rg - 128.0 / 255.0) * 2.0 * 74.0;
	vec2 curl = vec2(noise(p * 0.012 + vec2(0.0, clock * 0.30)) - 0.5, noise(p * 0.012 + vec2(37.0, clock * 0.26)) - 0.5);
	vec2 churn = curl * min(length(drift) * 0.30, 16.0);
	float cycle = clock / 6.0;
	float a = fract(cycle);
	float b = fract(cycle + 0.5);
	vec2 scale = vec2(1.0 / size.x, 1.0 / 470.0);
	vec3 first = texture(sky_tex, across - (drift * (a - 0.35) + churn) * scale).rgb;
	vec3 second = texture(sky_tex, across - (drift * (b - 0.35) + churn) * scale).rgb;
	return mix(first, second, abs(a * 2.0 - 1.0));
}

void fragment() {
	vec2 uv = view.xy + UV * view.zw;
	vec2 q = look(uv);
	vec3 marks = texture(map_tex, q).rgb;
	vec2 p = q * size;
	vec2 stir = vec2(noise(p * 0.022 + vec2(clock * 0.8, 0.0)) - 0.5, noise(p * 0.022 + vec2(5.0, clock * 0.7)) - 0.5);
	vec3 c = texture(picture, q + stir * 7.0 * marks.g / size).rgb;
	if (smoking) {
		c = mix(c, smoke(q), marks.b);
	}
	if (dust > 0.0) {
		// Dust hangs over the road between the walkers in front and the far trees.
		float band = smoothstep(0.05, 0.18, marks.r) * smoothstep(0.62, 0.30, marks.r) * smoothstep(150.0, 330.0, p.y) * smoothstep(640.0, 470.0, p.y);
		float puff = noise(p * vec2(0.006, 0.011) + vec2(clock * 0.16, clock * 0.05)) * 0.65 + noise(p * vec2(0.017, 0.026) + vec2(clock * 0.30, -clock * 0.07)) * 0.35;
		c = mix(c, vec3(0.83, 0.74, 0.60), clamp(band * smoothstep(0.35, 0.85, puff) * dust, 0.0, 1.0));
	}
	COLOR = vec4(c, COLOR.a);
}
