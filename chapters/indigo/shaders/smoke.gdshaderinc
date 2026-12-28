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

// A second wisp rises from behind the roofs and blows east.
// Its contours are generated in sky coordinates, independent of the paint.
vec3 city_light(vec3 base, vec2 uv, float seconds) {
	float lift = 0.492 - uv.y;
	if (lift <= 0.0 || lift >= 0.20 || uv.x < 0.79) { return base; }
	vec2 wind = vec2(uv.x - 0.88 - lift * 0.26, lift);
	float grain = noise(wind * 57.0 - vec2(0.14, 0.32) * seconds);
	float edge = abs(wind.x + (grain - 0.5) * lift * 0.23);
	float density = 1.0 - smoothstep(0.001, 0.006 + lift * 0.23, edge);
	density *= smoothstep(0.0, 0.014, lift) * (1.0 - smoothstep(0.04, 0.20, lift));
	return base * (1.0 - density * (0.04 + grain * 0.16));
}
