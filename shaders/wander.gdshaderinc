// Nothing here was built with a ruler: every wall, beam and door is nudged by the same slow noise,
// so edges waver but pieces that touch still touch. Needs `noise_tex` in the shader that includes it.

vec3 wander(vec3 spot) {
	vec2 p = vec2(spot.x + spot.y * 0.43, spot.z - spot.y * 0.29);
	vec3 slow = vec3(
			textureLod(noise_tex, p * 0.071, 0.0).r,
			textureLod(noise_tex, p * 0.071 + 0.37, 0.0).r,
			textureLod(noise_tex, p * 0.071 + 0.71, 0.0).r) - 0.5;
	vec3 quick = vec3(
			textureLod(noise_tex, p * 0.43 + 0.13, 0.0).r,
			textureLod(noise_tex, p * 0.43 + 0.53, 0.0).r,
			textureLod(noise_tex, p * 0.43 + 0.83, 0.0).r) - 0.5;
	return slow * vec3(0.11, 0.055, 0.11) + quick * vec3(0.030, 0.026, 0.030);
}
