// Small-scale occlusion survives even when the sun is behind the wall.
// Each pair contains two positions in the horizontal plane.
uniform vec4 parents = vec4(100.0);
uniform vec4 kin = vec4(100.0);

float underfoot(vec2 offset) {
	float r = dot(offset, offset);
	return 1.0 - 0.47 * (1.0 - smoothstep(0.0, 0.065, r))
			- 0.23 * (1.0 - smoothstep(0.0, 0.30, r));
}

float family_shade(vec2 p) {
	float a = underfoot(p - parents.xy) * underfoot(p - parents.zw);
	return a * underfoot(p - kin.xy) * underfoot(p - kin.zw);
}
