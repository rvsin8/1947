shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Dyed cotton out in the sun: light comes through it, it has creases from lying folded, and some of it
// is block-printed. COLOR.rgb is the dye; UV is in metres, v down the cloth; UV2 is where a point lies
// on the whole cloth (0..1), and how far below the line it hangs, in metres.

uniform sampler2D weave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D prints_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float stripes = 0.0;  // Metres for one pair of stripes along x; 0 for none.
uniform vec4 second : source_color = vec4(0.78, 0.69, 0.52, 1.0);  // The colour of prints and stripes.
uniform float printed : hint_range(0.0, 1.0) = 0.0;
uniform float sway : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D plate : filter_linear_mipmap, repeat_disable;
uniform bool trailing_bird = false;

// Kiran can hear better here than she can see. The two moving profiles
// are the alpha channel of a small orthographic view at the lane door.
uniform float near_voice = 0.0;
uniform sampler2D visitors : filter_linear, repeat_disable;

float shade(vec2 p, vec2 r) {
	float v = texture(visitors, p).a * 2.0;
	v += texture(visitors, p + vec2( r.x, 0.0)).a;
	v += texture(visitors, p + vec2(-r.x, 0.0)).a;
	v += texture(visitors, p + vec2(0.0,  r.y)).a;
	v += texture(visitors, p + vec2(0.0, -r.y)).a;
	return v / 6.0;
}

varying vec3 at;

#include "wander.gdshaderinc"
#include "seen.gdshaderinc"

void vertex() {
	VERTEX += wander(VERTEX);
	if (sway > 0.0) {
		float hang = clamp(UV2.y / 1.5, 0.0, 1.2);
		float when = TIME * 1.05 + dot(VERTEX.xz, vec2(0.35, 0.65));
		vec3 out_way = normalize(vec3(NORMAL.x, 0.0, NORMAL.z) + 1e-4);
		// Both faces of a cloth move the same way.
		out_way *= sign(out_way.x * 0.61 + out_way.z * 0.79 + 1e-4);
		VERTEX += out_way * sway * hang * (0.060 * sin(when) + 0.024 * sin(when * 2.3 + VERTEX.y * 2.0) + 0.010 * sin(when * 4.3 + dot(VERTEX.xz, vec2(7.0)) + VERTEX.y * 3.0));
	}
	at = VERTEX;
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec3 weave = as_light(texture(weave_tex, UV / 0.055).rgb);
	vec3 other = as_light(second.rgb);
	vec3 dye = COLOR.rgb;
	float blotch = texture(noise_tex, UV / 1.9).r;
	vec3 marks = texture(prints_tex, vec2(UV.x / 0.62, UV.y / 0.62)).rgb;
	if (stripes > 0.0) {
		float s = abs(fract(UV.x / stripes) - 0.5) * 4.0 - 1.0;
		dye = mix(dye, other, smoothstep(-0.06, 0.06, s));
	}
	if (printed > 0.0) {
		// A border along the lower hem, sprigs over the rest.
		float from_hem = (1.0 - UV2.x);
		vec4 border = texture(prints_tex, vec2(UV.x / 0.46, 1.0 - clamp(from_hem / 0.20, 0.0, 1.0)));
		float ink = from_hem < 0.20 ? border.r : marks.g * 0.85;
		if (trailing_bird) {
			// The first block in the lane. Little offsets from one
			// impression to the next break the rows at the hem.
			vec2 cell = vec2(UV.x/0.208,abs(UV.y)/0.217);
			cell.x += .48*mod(floor(cell.y),2.);
			vec2 wobble = .037*sin(5.25*floor(cell)+floor(cell.yx)*3.47);
			vec2 q = (fract(cell)-.5+wobble)*1.34+.5;
			float seen = step(max(abs(q.x-.5),abs(q.y-.5)),.5);
			vec2 uv = vec2(.5*q.x,q.y);
			float block = textureGrad(plate,uv,dFdx(UV)/vec2(.31,.16),dFdy(UV)/vec2(.31,.16)).r;
			float edge = abs(1.-UV2.x-.152);
			ink = from_hem < .136 ? border.r : (from_hem < .175 ? 1.-smoothstep(.002,.005,edge) : block*seen);
			ink *= .84+.15*marks.b;
		}
		dye = mix(dye, other, ink * printed);
	}
	// Dye takes unevenly, and pales where the cloth lies over the line.
	vec3 c = dye * weave * 1.75 * mix(0.84, 1.14, blotch) * (1.0 + (marks.b - 0.5) * 0.55);
	c = mix(c, c * vec3(0.80, 0.74, 0.68), smoothstep(0.62, 0.80, texture(noise_tex, UV / 0.9 + 0.3).g) * 0.35);
	c = as_seen(c);
	ALBEDO = c;
	NORMAL_MAP = texture(weave_normal, UV / 0.055).xyz;
	NORMAL_MAP_DEPTH = 0.35;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = c * vec3(0.95, 0.85, 0.72);
	LANE_LIGHT_ON_RELIEF;
	if (near_voice > 0.0) {
		vec2 p = at.xy - vec2(-3.33, 1.00);
		p += (at.z - 2.15) * vec2(0.18, 0.15) + (marks.bg - 0.5) * 0.003;
		vec2 scale = 1.0 / vec2(2.65, 1.06);
		// Lay one impression on each half of the cloth. Mother stands
		// nearer to Kiran, on the fold that fills more of her view.
		vec2 left = vec2(0.86, 0.0) + (p - vec2(0.176, -0.027)) / 0.46;
		vec2 right = vec2(-0.86, 0.0) + (p - vec2(-0.226, 0.008)) / 0.63;
		vec2 mother = vec2(0.5) - scale * left;
		vec2 neighbour = vec2(0.5) - scale * right;
		vec2 soft = scale * (0.008 + 0.009 * blotch);
		float a = shade(mother, soft) * smoothstep(-0.22, -0.12, p.x);
		float b = shade(neighbour, soft) * (1.0 - smoothstep(0.14, 0.24, p.x));
		float figures = max(a, b);
		float glow = (1.0 - smoothstep(0.28, 0.78, length(p * vec2(0.96, 1.0)))) * near_voice;
		vec3 light = mix(vec3(0.83, 0.405, 0.16), vec3(0.057, 0.030, 0.061), figures);
		// Thin flecks along the sunward edge of a fold.
		float spill = max(shade(mother - soft * vec2(0.6, 2.3), soft) * step(-0.16, p.x),
			shade(neighbour - soft * vec2(0.6, 2.3), soft) * step(p.x, 0.2));
		light += vec3(0.41, 0.17, 0.024) * max(0.0, figures - spill) * marks.b;
		EMISSION = as_seen(light * weave * (0.86 + 0.70 * blotch)) * glow;
		ALBEDO *= 1.0 - 0.47 * glow;
	}
}
