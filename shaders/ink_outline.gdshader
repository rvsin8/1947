shader_type spatial;
// Ink lines where something near stands in front of something far, and thinner ones where a surface
// turns away. Fades with distance, so that the haze keeps its softness. OpenGL, which Godot falls back
// to on old computers, does not know which way the surfaces face; there only the first kind is drawn.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D normal_tex : hint_normal_roughness_texture, repeat_disable, filter_nearest;
#endif
uniform vec3 ink : source_color = vec3(0.110, 0.060, 0.045);
uniform float strength : hint_range(0.0, 1.0) = 0.82;
uniform float width = 1.25;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float metres(vec2 uv, mat4 back) {
	float depth = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 p = back * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return min(-p.z / p.w, 400.0);
}

vec3 turned(vec2 uv) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return vec3(0.0, 0.0, 1.0);
#else
	return texture(normal_tex, uv).xyz * 2.0 - 1.0;
#endif
}

void fragment() {
	vec2 px = width * max(VIEWPORT_SIZE.y / 900.0, 1.0) / VIEWPORT_SIZE;
	float here = metres(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = metres(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = metres(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = metres(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = metres(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// Second differences of 1/distance are zero on any flat surface, however steeply it is seen.
	float bend = max(abs(1.0 / l + 1.0 / r - 2.0 / here), abs(1.0 / u + 1.0 / d - 2.0 / here)) * here;
	float edge = smoothstep(0.030, 0.085, bend);
	vec3 n = turned(SCREEN_UV);
	float fold = max(1.0 - dot(n, turned(SCREEN_UV + vec2(px.x, 0.0))), 1.0 - dot(n, turned(SCREEN_UV + vec2(0.0, px.y))));
	float crease = smoothstep(0.22, 0.60, fold) * 0.55;
	float near = 1.0 - smoothstep(9.0, 46.0, here);
	ALBEDO = ink;
	ALPHA = max(edge, crease) * strength * near;
}
