shader_type spatial;
// Two short lenses. Read the distance to the actual geometry so the rim
// of a cup and the contour of a cheek stay sharp when the view moves.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D colour_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float focus = 0.9;
uniform float aperture = 0.005;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 point = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float circle = 1.0 + focus * point.w / point.z;
	float amount = smoothstep(0.18, 0.79, circle);
	vec2 radius = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * aperture * amount;
	// A small, fixed aperture pattern, with a second ring between the blades.
	vec3 soft = texture(colour_tex, SCREEN_UV).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(0.0, -0.93)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(0.805, 0.465)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(-0.805, 0.465)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(0.0, 0.80)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(0.693, -0.4)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(-0.693, -0.4)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(0.37, 0.01)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(-0.19, -0.36)).rgb;
	soft += texture(colour_tex, SCREEN_UV + radius * vec2(-0.19, 0.34)).rgb;
	ALBEDO = soft * 0.1;
	ALPHA = amount;
}
