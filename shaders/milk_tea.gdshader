shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Two thin curls turn together above the surface, opening into cooler air.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float rise = 0.0;

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x - 0.5;
	vec2 p = vec2(x * .40, y * .5 - .117 * rise);
	float broken = texture(grain, p * vec2(.48, .72) + .11).r;
	float eddy = texture(grain, p * vec2(.9, 1.6) - vec2(0., .047 * rise)).r;
	float roll = y * (.15 * sin(5.3 * y - 1.4 * rise) + .22 * (broken - .5));
	float a = .065 + .062 * y;
	float left = 1.0 - smoothstep(0.0, a, abs(x + .093 - roll - .024 * sin(y * 13.7 - rise * 3.1)));
	float right = 1.0 - smoothstep(0.0, a * .86, abs(x - .068 - roll + .038 * sin(y * 10.3 - rise * 2.6)));
	float thin = smoothstep(.02, .25, y) * (1.0 - smoothstep(.43, 1., y));
	ALBEDO = vec3(1., .899, .72);
	ALPHA = thin * (.34 * left + .21 * right) * (.17 + 1.7 * eddy * eddy) * (.82 + .2 * broken);
}
