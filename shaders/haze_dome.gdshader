shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The sky, smoke and far city around the courtyard: the rooftop picture's far layer, bent round the
// horizon in four mirrored quarters. North (-z) is the way the picture itself faces, so the
// rooftops shot can dissolve into the courtyard under the same sky.

uniform sampler2D layer_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D motion_tex : filter_linear, repeat_disable;
uniform vec4 rect;  // The layer's place in the picture, in picture pixels.
uniform vec2 picture;
uniform float focal;
uniform float horizon = 452.0;  // Picture row of the horizon.
uniform float clock = 0.0;
uniform float turned = 0.0;  // Clockwise round the horizon, in radians.
uniform vec3 zenith : source_color = vec3(0.735, 0.720, 0.680);
uniform vec3 sun_way = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_glow : source_color = vec3(0.93, 0.83, 0.65);
uniform vec3 tint = vec3(1.0);  // The hour of the day, laid over the picture.
uniform vec4 veil : source_color = vec4(0.0);  // Dust and smoke in front of it; alpha is how thick.
uniform vec4 far_fire : source_color = vec4(0.0);  // Glow low in the south, beyond the lane's gate.

varying vec3 way;

#include "smoke.gdshaderinc"

// OpenGL hands colours over as they are shown on the screen, and wants them back like that. To mix
// light they have to be linear, as they are everywhere else.
vec3 linear(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(c, vec3(2.2)) : c;
}

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = CLIP_SPACE_FAR * POSITION.w;  // As far away as the depth buffer goes.
}

void fragment() {
	vec3 d = normalize(way);
	float quarter = (atan(d.x, -d.z) - turned) / (PI * 0.5);
	float n = floor(quarter + 0.5);
	float turn = (quarter - n) * PI * 0.5;
	turn = mod(n, 2.0) < 0.5 ? turn : -turn;
	float rise = d.y / max(length(d.xz), 0.001);
	vec2 p = vec2(picture.x * 0.5 + tan(turn) * focal, horizon - rise / cos(turn) * focal);
	vec2 size = rect.zw - rect.xy;
	// Above the picture's top edge the sky folds back on itself, frays and melts into plain haze.
	float over = max(-p.y, 0.0);
	float fray = noise(p * 0.006) - 0.5 + (noise(p * 0.019) - 0.5) * 0.4;
	vec2 held = vec2(p.x + fray * over * 0.8, min(abs(p.y) * (p.y < 0.0 ? 0.55 : 1.0) + 2.0, horizon + 60.0));
	held.x = clamp(held.x, rect.x + 2.0, rect.z - 2.0);
	vec2 uv = (held - rect.xy) / size;
	vec3 c;
	if (over <= 0.0) {
		c = linear(smoke_and_fire(uv, held, size));
	} else {
		c = linear(textureLod(layer_tex, uv, min(over / 60.0, 6.0)).rgb);
		c = mix(c, linear(zenith), smoothstep(0.0, 620.0, over));
	}
	float toward = max(dot(d, normalize(sun_way)), 0.0);
	c *= tint;
	c = mix(c, linear(veil.rgb) * mix(1.12, 0.80, clamp(d.y * 1.6, 0.0, 1.0)), veil.a);
	c = mix(c, linear(sun_glow), pow(toward, 4.0) * 0.55 + pow(toward, 40.0) * 0.3);
	float south = max(dot(normalize(d.xz), vec2(-0.25, 0.97)), 0.0);
	c += linear(far_fire.rgb) * far_fire.a * pow(south, 7.0) * exp(-max(d.y, 0.0) * 5.0);
	ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(1.0 / 2.2)) : c;
}
