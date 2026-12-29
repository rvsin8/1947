shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Limit occlusion to the paving. No darkening on the track or the platform edge.
uniform vec4 bounds;
varying vec2 paving;

void vertex() {
	paving = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 d = 2.0 * UV - 1.0;
	vec2 edge = min(paving - bounds.xz, bounds.yw - paving);
	float within = smoothstep(0.0, 0.07, min(edge.x, edge.y));
	ALBEDO = vec3(0.072, 0.042, 0.065);
	ALPHA = COLOR.a * within * (1.0 - smoothstep(0.0, 1.0, length(d)));
}
