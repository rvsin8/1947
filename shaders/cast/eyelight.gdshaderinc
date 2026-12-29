// What a face gives back to whoever stands close to it: Kiran's pale shirt and the lit ground at her feet throw a little
// light up into the face that bends towards her, and the open sky over her shoulder lies as one point in each eye. Gone at
// seven metres, and never more than a share of the light that the shade has at that hour: at night there is next to none.

#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
float shade_now() {
	return dot(lane_fill_even, vec3(0.35, 0.45, 0.20));
}
#endif

// Both in the camera's own space: `at` is VERTEX, `n` NORMAL.
float close_by(vec3 at) {
	return 1.0 - smoothstep(1.2, 7.0, length(at));
}

float from_the_child(vec3 at, vec3 n) {
	vec3 to = normalize(-normalize(at) + vec3(-0.22, -0.18, 0.0));
	return close_by(at) * smoothstep(-0.15, 1.0, dot(n, to));
}

float in_the_eye(vec3 at, vec3 n) {
	vec3 bounced = reflect(normalize(at), n);
	// Not a high power: of an eye seen from the side that came out as no number at all on one driver, and the skin's soft light
	// made a black square of half a face.
	float off = clamp(1.0 - dot(bounced, normalize(vec3(-0.34, 0.52, 0.78))), 0.0, 2.0);
	return exp(-min(140.0 * off, 60.0)) * (1.0 - smoothstep(2.5, 7.0, length(at)));
}
