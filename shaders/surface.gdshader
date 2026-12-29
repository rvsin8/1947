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
uniform float steady : hint_range(0.0, 1.0) = 0.0;  // 1 for things people carry, which must stay in their hands.
uniform float sway : hint_range(0.0, 1.0) = 0.0;  // How much the air moves it: cloth on a line.
uniform float hung_at = 2.4;  // Height of that line.

varying vec3 at;
varying float facing_up;

#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	// COLOR.a = 0 marks finely fitted pieces, which move as a whole. Where pieces have been joined
	// (scripts/world/gather.gd), CUSTOM0 still knows where each of them stands.
	vec3 stands = MODEL_MATRIX[3].xyz + CUSTOM0.xyz;
	if (steady < 1.0) {
		VERTEX += wander(mix(stands, VERTEX, COLOR.a)) * (1.0 - steady);
	}
	if (sway > 0.0) {
		float hang = clamp((hung_at - VERTEX.y) / 1.5, 0.0, 1.2);
		float when = TIME * 1.15 + dot(stands.xz, vec2(0.7, 1.3));
		VERTEX.z += sway * hang * (0.055 * sin(when) + 0.022 * sin(when * 2.3 + VERTEX.x * 4.0) + 0.012 * sin(when * 4.1 - VERTEX.x * 9.0 + VERTEX.y * 3.0));
	}
	at = VERTEX;
	facing_up = NORMAL.y;
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec3 c = texture(albedo_tex, UV / tile).rgb * tint.rgb * as_seen(COLOR.rgb);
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
	LANE_LIGHT_ON_RELIEF;
}
