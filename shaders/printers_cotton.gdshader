shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "seen.gdshaderinc"
#include "birds.gdshaderinc"
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thread : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 block = vec2(-1.0,0.0);
uniform vec2 extent = vec2(0.480,0.376);
uniform float feed = -1.;

void fragment() {
	vec2 p = UV/extent;
	vec3 linen = as_light(texture(weave,UV/0.066).rgb) * vec3(1.84,1.66,1.22);
	float edge = min(min(UV.x,UV.y),min(extent.x-UV.x,extent.y-UV.y));
	float hem = smoothstep(0.0003,0.0008,abs(edge-0.013));
	float fold = abs(p.x-0.5 + sin(p.y*2.1)*0.004);
	linen *= 0.84 + 0.15*smoothstep(0.0,0.019,fold);
	linen = mix(linen*vec3(.34,.122,.076),linen,hem);
	if (feed>=.0) {
		// A finished repeat runs over the front of the folded cloth
		// as the printer draws the next length beneath her block.
		float step_v = (UV.y-.127)/.167-feed;
		float cycle = floor(step_v+.5);
		vec2 surface = vec2((UV.x-extent.x*.5)/.476+.5,(step_v-cycle)*.45+.5);
		linen = mix(linen,printed(linen,surface),step(-.1,cycle));
	} else {
		linen = printed(linen,p);
	}
	// Near-contact shadow on the cloth, including in the lightest rendering.
	vec2 gap = abs(UV-vec2(block.x*extent.x,feed<.0 ? extent.y*.5 : .127))-vec2(.064);
	float ink_shadow = (1.0-smoothstep(.0,.032+block.y*.29,max(gap.x,gap.y)));
	linen *= 1.0 - ink_shadow*0.53*(1.0-smoothstep(.0,.13,block.y));
	ALBEDO = as_seen(linen);
	ROUGHNESS = .93;
	NORMAL_MAP = texture(thread,UV/.066).xyz;
	NORMAL_MAP_DEPTH = .43;
}
