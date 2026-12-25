shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The air round a small flame, and with `moths` the insects that circle it: dark specks lit from within.

uniform vec3 colour : source_color = vec3(1.0, 0.62, 0.28);
uniform float strength = 0.35;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float shiver = 1.0 + 0.05 * sin(TIME * 11.0) + 0.03 * sin(TIME * 23.0 + 1.0);
	ALBEDO = colour * (exp(-r * r * 9.0) * 0.75 + exp(-r * 4.0) * 0.45) * smoothstep(1.0, 0.6, r) * strength * shiver;
}
