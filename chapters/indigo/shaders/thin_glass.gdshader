shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx, shadows_disabled;
// Bottles and jars: nearly nothing where one looks straight through, and a bright rim. COLOR.rgb is
// the tint of the glass.

#include "seen.gdshaderinc"

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	ALBEDO = as_seen(mix(COLOR.rgb * vec3(0.20, 0.23, 0.20), vec3(0.42, 0.46, 0.42), rim));
	ALPHA = mix(0.07, 0.55, rim);
	ROUGHNESS = 0.08;
	SPECULAR = 0.35;
}
