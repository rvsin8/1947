shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Everything that is not a wall: earth floors, timber, clay, rope, cloth and iron. UV is in metres.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 tile = vec2(1.0);  // Metres covered by one repeat of the texture.
uniform vec4 tint : source_color = vec4(1.0);
uniform float relief : hint_range(0.0, 2.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float shine : hint_range(0.0, 1.0) = 0.15;
uniform float dust : hint_range(0.0, 1.0) = 0.0;  // How much pale dust lies on upward faces.
uniform float damp : hint_range(0.0, 1.0) = 0.0;  // Sprinkled water: dark patches on the ground.
uniform float glow = 0.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float grit : hint_range(0.0, 1.0) = 0.0;  // Fine grain for looking at from close by.

varying vec3 at;
varying float facing_up;

#include "wander.gdshaderinc"

void vertex() {
	// COLOR.a = 0 marks finely fitted pieces, which move as a whole.
	VERTEX += wander(mix(MODEL_MATRIX[3].xyz, VERTEX, COLOR.a));
	at = VERTEX;
	facing_up = NORMAL.y;
}

void fragment() {
	vec3 c = texture(albedo_tex, UV / tile).rgb * tint.rgb * COLOR.rgb;
	vec3 patches = texture(noise_tex, at.xz / 9.0 + at.y * 0.11).rgb;
	c *= mix(0.88, 1.12, patches.g) * (1.0 + (texture(noise_tex, UV / 0.55).b - 0.5) * grit);
	c = mix(c, vec3(0.640, 0.485, 0.310), dust * smoothstep(0.3, 0.95, facing_up));
	float rough = roughness;
	if (damp > 0.0) {
		float wet = smoothstep(0.52, 0.66, patches.r + (patches.g - 0.5) * 0.35) * damp;
		c *= mix(vec3(1.0), vec3(0.62, 0.57, 0.53), wet);
		rough = mix(rough, 0.72, wet);
	}
	ALBEDO = c;
	NORMAL_MAP = texture(normal_tex, UV / tile).xyz;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = rough;
	SPECULAR = shine;
	METALLIC = metal;
	EMISSION = c * glow;
}
