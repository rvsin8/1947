shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

// The webbing, the warm pads of the fingers and the backs of the nails
// are painted on the same surface in both poses. Along each finger the
// UV follows its two creases and the tip. Keep the nails matte.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 skin = vec3(0.39,0.155,0.084);
uniform float lift = 0.0;
varying vec3 hand;

#include "res://shaders/seen.gdshaderinc"

void vertex() {
	// Give the thumb room to pass over the other hand on the way down.
	float thumb = clamp((VERTEX.y - 0.005)/0.012,0.0,1.0) * clamp((-VERTEX.z-0.003)/0.013,0.0,1.0);
	VERTEX.y += thumb * lift;
	hand = VERTEX;
}

void fragment() {
	float along = 1.0 - UV.y;
	vec2 at = vec2((UV.x - 0.5) * 4.45, (along - 0.714) * 4.8);
	float cuticle = length(vec2(at.x, at.y * (at.y > 0.0 ? 1.28 : 1.0)));
	float top = smoothstep(0.53, 0.77, COLOR.b);
	float nail = top * (1.0 - smoothstep(0.87,1.04,cuticle));
	float arch = 0.008*at.x*at.x;
	float lines = min(abs(along - 0.175 - arch), abs(along - 0.343 + arch));
	float crease = (1.0-smoothstep(0.001,0.009,lines))*top*(1.0-smoothstep(0.63,1.31,abs(at.x)));
	float dusk = texture(grain, (hand.xy + hand.zz*vec2(0.32,1.0))*29.0).r;
	vec3 tone = mix(skin, skin * vec3(1.07,0.79,0.77), COLOR.g);
	tone *= 1.0-0.19*crease;
	vec3 pink = mix(vec3(0.52,0.227,0.147),vec3(0.61,0.326,0.215), smoothstep(0.46,0.72,at.y + 0.15*at.x*at.x));
	vec3 dye = mix(tone,pink,nail);
	ALBEDO = as_seen(dye * COLOR.r * (0.925 + 0.135*dusk));
	SPECULAR = mix(0.22,0.32,nail);
	ROUGHNESS = mix(0.78,0.48,nail);
}
