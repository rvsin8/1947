shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Entirely procedural atmosphere. Scumbled streaks in angular space drift slowly
// behind the roofline. Smoke appears in the August haze, never as a decorative fire.
uniform float clock = 0.0;
uniform float open_sky : hint_range(0.0, 1.0) = 0.0;
uniform float turned = 0.0;  // Clockwise round the horizon, in radians.
uniform vec3 zenith : source_color = vec3(0.735, 0.720, 0.680);
uniform vec3 sun_way = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_glow : source_color = vec3(0.93, 0.83, 0.65);
uniform vec3 tint = vec3(1.0);  // The hour of the day, laid over the picture.
uniform vec4 veil : source_color = vec4(0.0);  // Dust and smoke in front of it; alpha is how thick.
uniform vec4 far_fire : source_color = vec4(0.0);  // Glow low in the south, beyond the lane's gate.

varying vec3 way;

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

// OpenGL hands colours over as they are shown on the screen, and wants them back like that. To mix
// light they have to be linear, as they are everywhere else.
vec3 linear(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(c, vec3(2.2)) : c;
}

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = CLIP_SPACE_FAR * POSITION.w;  // As far away as the depth buffer goes.
}

void fragment() {
	vec3 d = normalize(way);
	float angle = atan(d.x, -d.z) - turned;
	vec2 p = vec2(angle, d.y) * vec2(3.7, 9.0);
	p.x += clock * 0.009;
	// The direction components make the pattern continuous across the south seam.
	vec2 q = vec2(sin(p.x / 3.7) * 5.0, cos(p.x / 3.7) * 3.5 + p.y);
	float w = noise(q) * 0.58 + noise(q * vec2(2.1, 3.8)) * 0.27 + noise(q * vec2(6.0, 17.0)) * 0.15;
	float grain = noise(q * vec2(43.0, 115.0));
	float edge = clamp(d.y * 1.9 + w * 0.32, 0.0, 1.0);
	vec3 c = mix(vec3(0.86, 0.697, 0.478), vec3(0.225, 0.332, 0.44), edge);
	float cloud = smoothstep(0.39, 0.64, w + grain * 0.045);
	c = mix(c, linear(zenith) * vec3(1.28, 1.19, 1.09) * (1.15 - 0.28 * w), cloud * 0.8);
	c += (grain - 0.5) * 0.026;
	float smoke_x = sin(angle + 0.65 - d.y * 0.6) * 14.0 + (w - 0.5) * 1.5;
	float smoke = exp(-smoke_x * smoke_x / (0.2 + max(d.y, 0.0) * 4.0)) * (1.0 - smoothstep(0.07, 0.52, d.y));
	c *= 1.0 - smoke * (0.35 + w * 0.52) * clamp(far_fire.a * 6.0, 0.0, 1.0);
	float toward = max(dot(d, normalize(sun_way)), 0.0);
	c *= tint;
	c = mix(c, linear(veil.rgb) * mix(1.12, 0.80, clamp(d.y * 1.6, 0.0, 1.0)), veil.a);
	c = mix(c, linear(sun_glow), pow(toward, 4.0) * 0.55 + pow(toward, 40.0) * 0.3);
	// East of the city, the light behind the stalks is visible through
	// irregular bands of monsoon haze. Drift uses the scene's own clock.
	if (open_sky > 0.0) {
		float height = max(d.y, 0.0);
		float rise = 1.0 - smoothstep(0.36, 1.0, sun_way.y);
		vec2 gust = q * vec2(2.1, 1.18) + vec2(0.0, w * 0.6);
		float slope = 0.28 + sin(q.x * 1.75 + 0.42 * q.y) * 0.047;
		float bank = noise(gust) * 0.47 + noise(gust * vec2(2.1, 2.9)) * 0.21 + w * 0.29 + 0.03 * grain;
		float mass = bank - 0.52 * abs(height - slope);
		float cloud_mass = smoothstep(0.352, 0.53, mass);
		float silver = smoothstep(0.37, 0.436, mass) * (1.0 - smoothstep(0.449, 0.515, mass));
		float sunward = pow(toward, 4.0);
		vec3 horizon = mix(vec3(0.64, 0.624, 0.505), vec3(1.0, 0.585, 0.287), rise * sunward);
		vec3 vault = mix(horizon, vec3(0.093, 0.269, 0.395), smoothstep(0.02, 0.72, height));
		vec3 pigment = mix(vec3(0.337, 0.368, 0.406), vec3(0.781, 0.738, 0.615),
			clamp(w * 1.08 + sunward * 0.1, 0.0, 1.0));
		pigment += vec3(0.34, 0.24, 0.131) * silver * (0.6 + 0.8 * sunward);
		vault = mix(vault, pigment, cloud_mass * 0.85 * smoothstep(0.035, 0.235, height));
		vault += (grain - 0.5) * 0.039;
		float rim = distance(d, normalize(sun_way));
		float key = (0.18 * sunward + 0.58 * exp(-5.5 * rim)) * (1.0 - 0.64 * cloud_mass);
		vault += linear(sun_glow) * key * (0.76 + 0.62 * rise);
		float disk = (1.0 - smoothstep(0.024, 0.029, rim)) * (1.0 - 0.80 * cloud_mass);
		vault = mix(vault, vec3(1.28, 1.21, 0.88), disk);
		c = mix(c, vault * tint, open_sky * smoothstep(-0.028, 0.12, height) * 0.94);
	}
	float south = max(dot(normalize(d.xz), vec2(-0.25, 0.97)), 0.0);
	c += linear(far_fire.rgb) * far_fire.a * pow(south, 7.0) * exp(-max(d.y, 0.0) * 5.0);
	ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(1.0 / 2.2)) : c;
}
