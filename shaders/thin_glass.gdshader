shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx, shadows_disabled;
// Bottles and jars: nearly nothing where one looks straight through, and a bright rim. COLOR.rgb is
// the tint of the glass.

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(COLOR.rgb, vec3(0.86, 0.90, 0.86), rim * 0.5);
	ALPHA = mix(0.16, 0.72, rim);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
