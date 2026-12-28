shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Animals made by tools/make_animals.py. COLOR.rgb is the coat, COLOR.a how much a point breathes; UV.x
// goes along with the head, UV.y with the tail, or with the wings of one that flies. x is forward.

#include "seen.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float flies : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 nature = vec4(1.0, 0.0, 0.3, 1.0);  // Size, moment, how restless, tint.
instance uniform vec3 neck = vec3(0.0);  // What the head turns about.
instance uniform vec2 gait = vec2(0.0);
instance uniform float flap = 0.0;  // Wing beats: 0 gliding, 1 rowing hard.

varying vec3 spot;

void vertex() {
	spot = VERTEX;
	// A four-beat walk. The near and far legs take opposite steps.
	if (gait.y > 0.0) {
		float phase = gait.x + step(0.,VERTEX.z)*3.14159265 + step(0.,VERTEX.x)*1.5707963;
		float below = 1.0 - smoothstep(0.11,0.66,VERTEX.y);
		VERTEX.x += 0.247 * cos(phase)*below*gait.y;
		VERTEX.y += (0.018*sin(gait.x*2.0) + 0.093*max(0.,sin(phase))*below)*gait.y;
	}
	float when = TIME + nature.y * 17.0;
	VERTEX += NORMAL * COLOR.a * 0.011 * nature.x * (0.5 + 0.5 * sin(when * mix(1.5, 2.6, nature.z)));
	// The head: long pauses, then a slow turn or nod.
	float calm = smoothstep(0.25, 0.75, sin(when * 0.31) * 0.5 + 0.5);
	float nod = (sin(when * 0.9) * 0.05 + sin(when * 3.1) * 0.030 * nature.z) * calm * UV.x;
	float turn = (sin(when * 0.23 + 1.0) * 0.22 + sin(when * 0.61) * 0.10) * nature.z * UV.x;
	vec3 r = VERTEX - neck;
	r.xy = mat2(vec2(cos(nod), sin(nod)), vec2(-sin(nod), cos(nod))) * r.xy;
	r.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * r.xz;
	VERTEX = neck + r;
	if (flies > 0.0) {
		float beat = sin(when * 13.0) * flap + sin(when * 0.8) * 0.10 * (1.0 - flap);
		VERTEX.y += UV.y * UV.y * 0.26 * beat;
	} else {
		// A switch of the tail now and then.
		float lash = sin(when * 2.6) * smoothstep(0.55, 0.95, sin(when * 0.42 + 2.0)) + 0.12 * sin(when * 0.7);
		VERTEX.z += UV.y * UV.y * 0.24 * nature.x * lash;
	}
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	// Hair: fine streaks lying backwards and down.
	float lie = texture(noise_tex, vec2(spot.x * 2.2 + spot.y * 0.8, spot.y * 11.0 + spot.z * 13.0) / nature.x).a;
	float patch = texture(noise_tex, spot.xy * 0.9 / nature.x + 0.3).r;
	vec3 c = COLOR.rgb * nature.w * mix(0.78, 1.22, lie) * mix(0.88, 1.12, patch);
	ALBEDO = as_seen(c);
	float dark = 1.0 - smoothstep(0.004, 0.02, dot(COLOR.rgb, vec3(0.333)));
	ROUGHNESS = mix(0.88, 0.22, dark);
	SPECULAR = mix(0.12, 0.5, dark);
	BACKLIGHT = as_seen(c) * 0.12;
	LANE_LIGHT;
}
