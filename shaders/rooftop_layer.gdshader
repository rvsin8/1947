shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;
// One depth layer of the rooftop picture. The mesh is a flat grid; its vertices are pushed out along
// the original camera's rays to the depth stored in depth_tex, and the picture is projected back on
// to it, so from the starting point the layers line up into the original picture exactly.

uniform sampler2D layer_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : filter_nearest, repeat_disable;
uniform sampler2D motion_tex : filter_linear, repeat_disable;
uniform vec4 rect;  // The layer's place in the picture: left, top, right, bottom in picture pixels.
uniform vec2 picture;
uniform float focal;  // In picture pixels.
uniform float depth_scale;
uniform float grid_step;
uniform float slot;  // 0 for the farthest layer. Keeps layers apart in the depth buffer.
uniform float slots;
uniform float clock = 0.0;
uniform bool drifting = false;  // The far layer: smoke drifts, flames flicker.
uniform float leaf_sway = 0.0;

varying vec3 at;

#include "smoke.gdshaderinc"

void vertex() {
	vec2 cell = round(UV * vec2(textureSize(depth_tex, 0) - 1));
	vec2 packed = floor(texelFetch(depth_tex, ivec2(cell), 0).rg * 255.0 + 0.5);
	float nearness = (packed.x * 256.0 + packed.y) / 65535.0 * 8.0;
	vec2 p = min(rect.xy + cell * grid_step, picture);
	VERTEX = vec3((p.x - picture.x * 0.5) / focal, (picture.y * 0.5 - p.y) / focal, -1.0) * depth_scale / nearness;
	at = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = (POSITION.z + slot * POSITION.w) / slots;
}

void fragment() {
	vec2 size = rect.zw - rect.xy;
	vec2 p = vec2(at.x, -at.y) / -at.z * focal + picture * 0.5;
	vec2 uv = (p - rect.xy) / size;
	vec4 c = texture(layer_tex, uv);
	if (drifting) {
		c.rgb = smoke_and_fire(uv, p, size);
	} else if (leaf_sway > 0.0) {
		// Only leaves are green; let them stir.
		float leaf = smoothstep(0.0, 0.05, c.g - max(c.r * 0.93, c.b * 1.18)) * smoothstep(rect.y + 300.0, rect.y + 200.0, p.y);
		vec2 stir = vec2(noise(p * 0.035 + vec2(clock * 0.9, 0.0)) - 0.5, noise(p * 0.035 + vec2(5.0, clock * 0.8)) - 0.5);
		c = mix(c, texture(layer_tex, uv + stir * 5.0 * leaf_sway / size), leaf);
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
