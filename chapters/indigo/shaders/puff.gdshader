shader_type spatial;
render_mode world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, diffuse_lambert_wrap;
// Thin smoke from a small fire: a few soft puffs that rise, widen, lean with the wind and thin out.
// INSTANCE_CUSTOM.r is where a puff is on its way at the start, .g its chance.

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float tall = 2.6;
uniform float seconds = 7.0;
uniform float thick = 0.20;
uniform float wide = 0.95;  // Of a puff at its end, in metres.
uniform vec3 lean = vec3(0.35, 0.0, 0.18);
uniform vec3 colour : source_color = vec3(0.72, 0.69, 0.66);

varying float age;
varying float chance;

void vertex() {
	chance = INSTANCE_CUSTOM.g;
	age = fract(INSTANCE_CUSTOM.r + TIME / seconds);
	vec3 foot = MODEL_MATRIX[3].xyz;
	float up = pow(age, 0.85);
	vec3 at = foot + vec3(0.0, tall * up, 0.0) + lean * up * up * tall * 0.6;
	at.xz += vec2(sin(TIME * 0.7 + age * 5.0 + chance * 3.0), cos(TIME * 0.55 + age * 4.0)) * 0.10 * up;
	vec2 corner = UV - 0.5;
	float turn = chance * 6.28 + age * 1.6;
	corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner;
	VERTEX = at + (INV_VIEW_MATRIX * vec4(corner * mix(wide * 0.105, wide, up), 0.0, 0.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float round_edge = smoothstep(0.5, 0.0, length(UV - 0.5));
	float wisps = texture(noise_tex, UV * 0.55 + chance * 3.0 + vec2(0.0, age * 0.25)).r;
	ALBEDO = colour;
	ALPHA = round_edge * smoothstep(0.28, 0.62, wisps) * smoothstep(0.0, 0.10, age) * pow(1.0 - age, 1.4) * thick;
}
