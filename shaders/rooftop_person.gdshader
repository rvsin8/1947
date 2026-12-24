shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;
// A distant person cut out of the rooftop picture, with just enough step and sway to read as walking.

uniform sampler2D person_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float slot;
uniform float slots;
uniform float clock = 0.0;
uniform float pace = 5.6;
uniform float phase = 0.0;

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = (POSITION.z + slot * POSITION.w) / slots;
}

void fragment() {
	float step_wave = sin(clock * pace + phase);
	vec2 uv = UV;
	// The body rises on each step and leans a little; one foot lifts, then the other.
	uv.y += (abs(step_wave) - 0.5) * 0.012 * (1.0 - uv.y);
	uv.x += step_wave * 0.022 * (1.0 - uv.y);
	float legs = smoothstep(0.62, 0.95, UV.y);
	float foot = UV.x < 0.5 ? step_wave : -step_wave;
	uv.y += legs * max(foot, 0.0) * 0.055;
	vec4 c = texture(person_tex, uv);
	ALBEDO = c.rgb;
	ALPHA = c.a * step(0.0, uv.y) * step(uv.y, 1.0) * step(0.0, uv.x) * step(uv.x, 1.0);
}
