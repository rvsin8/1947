shader_type canvas_item;
// Full-screen painterly finish: ink outline (luminance Sobel, off by default; F8 in Phase 2),
// paper grain, warm vignette, and a fade-to-colour control.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float outline_strength : hint_range(0.0, 1.0) = 0.0;
uniform float outline_width = 1.0;
uniform vec4 ink_color : source_color = vec4(0.07, 0.06, 0.16, 1.0);
uniform float grain : hint_range(0.0, 0.2) = 0.045;
uniform float vignette : hint_range(0.0, 1.0) = 0.4;
global uniform float brightness;  // What the player has set.
// OpenGL swallows the darkest tones when the world is drawn with fewer points than the window has.
// This lifts what is left to where it was. 0 where nothing is lost.
global uniform float lost_darks;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * outline_width;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	if (outline_strength > 0.0) {
		float tl = luma(texture(screen_tex, SCREEN_UV + px * vec2(-1.0, -1.0)).rgb);
		float t = luma(texture(screen_tex, SCREEN_UV + px * vec2(0.0, -1.0)).rgb);
		float tr = luma(texture(screen_tex, SCREEN_UV + px * vec2(1.0, -1.0)).rgb);
		float l = luma(texture(screen_tex, SCREEN_UV + px * vec2(-1.0, 0.0)).rgb);
		float r = luma(texture(screen_tex, SCREEN_UV + px * vec2(1.0, 0.0)).rgb);
		float bl = luma(texture(screen_tex, SCREEN_UV + px * vec2(-1.0, 1.0)).rgb);
		float b = luma(texture(screen_tex, SCREEN_UV + px * vec2(0.0, 1.0)).rgb);
		float br = luma(texture(screen_tex, SCREEN_UV + px * vec2(1.0, 1.0)).rgb);
		float gx = -tl - 2.0 * l - bl + tr + 2.0 * r + br;
		float gy = -tl - 2.0 * t - tr + bl + 2.0 * b + br;
		float edge = smoothstep(0.15, 0.5, length(vec2(gx, gy)));
		c = mix(c, ink_color.rgb, edge * outline_strength * 0.8);
	}
	c += lost_darks * exp(-c / 0.09);
	if (brightness != 1.0) {
		c = pow(c, vec3(1.0 / brightness));
	}
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float g = hash12(floor(SCREEN_UV * res * 0.5)) - 0.5;
	c += g * grain;
	vec2 q = SCREEN_UV - 0.5;
	float v = 1.0 - smoothstep(0.2, 0.85, length(q) * 1.15);
	c *= mix(1.0 - vignette, 1.0, v);
	COLOR = vec4(c, 1.0);
}
