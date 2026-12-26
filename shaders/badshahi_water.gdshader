shader_type spatial;
render_mode specular_disabled;
uniform vec3 shade : source_color = vec3(0.18, 0.32, 0.32);
uniform vec3 sky : source_color = vec3(0.68, 0.76, 0.72);

void fragment() {
	vec2 p = UV - 0.5;
	float edge = 0.5 - max(abs(p.x), abs(p.y));
	float crest = sin(dot(p, vec2(23.0, 96.0)) + TIME * 0.82);
	float wave = sin(p.y * 280.0 - TIME + 2.5 * crest + p.x * 17.0);
	float grazing = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	float light = 0.47 * grazing * grazing + 0.07 * crest + 0.04 * wave;
	light += 0.28 * smoothstep(1.53, 2.0, wave + crest);
	ALBEDO = mix(shade, sky, max(light, 0.0) * smoothstep(0.0, 0.045, edge));
	ROUGHNESS = 1.0;
}
