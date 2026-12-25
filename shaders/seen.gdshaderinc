// The colours on the corners of a mesh, and those written out in a shader, are amounts of light. OpenGL
// reckons in the values of the screen instead, and takes textures as they are; without these two, all
// such colours come out nearly black there.

// What a texture's colour is as an amount of light.
vec3 as_light(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(c, vec3(2.2)) : c;
}

// What ALBEDO wants to be told for this amount of light.
vec3 as_seen(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)) : c;
}
