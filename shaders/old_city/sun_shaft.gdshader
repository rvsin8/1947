shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Dust hanging where the sun comes in between two houses. A few leaning sheets; they fade when looked at
// along their own plane, close to the eye and towards the ground. COLOR.a is how much there is of it.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 light = vec3(1.0, 0.8, 0.5);
uniform float strength = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float drift = texture(noise_tex, at.xz / 3.7 + vec2(at.y * 0.13 - TIME * 0.006, TIME * 0.004)).r;
	float curl = texture(noise_tex, vec2(at.x + at.z, at.y) / 1.9 - vec2(TIME * 0.010, TIME * 0.007)).r;
	float across = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	float down = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.72, UV.y);
	float faced = smoothstep(0.10, 0.55, abs(dot(normalize(VIEW), normalize(NORMAL))));
	float eye = smoothstep(0.7, 2.8, -VERTEX.z);
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float clear = smoothstep(0.0, 0.7, VERTEX.z - behind.z / behind.w);
	ALBEDO = light * strength * COLOR.a * across * down * faced * eye * clear * mix(0.35, 1.25, drift * curl * 2.2);
}
