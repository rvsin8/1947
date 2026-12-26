shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
// Dyed cotton out in the sun: light comes through it, it has creases from lying folded, and some of it
// is block-printed. COLOR.rgb is the dye; UV is in metres, v down the cloth; UV2 is where a point lies
// on the whole cloth (0..1), and how far below the line it hangs, in metres.

uniform sampler2D weave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D prints_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 parcel;
uniform bool carried = false;
// Positive from the lane, negative from the courtyard. Zero leaves the wind alone.
uniform float hold = 0.0;
varying vec3 at;
#include "seen.gdshaderinc"

void vertex() {
	if (!carried && parcel.y == 0.0) {
		float h = UV2.y / 1.44;
		float grip = abs(hold) * (1.0 - smoothstep(0.17, 0.69, abs(UV.x - 0.19)));
		// Lift only the near apron of the folded sheet. Cotton gathers
		// into horizontal pleats below the fixed section at the line.
		if (UV.y > 0.0 && hold > 0.0) {
			float bunch = smoothstep(0.16, 0.57, UV.y) * grip;
			float crease = UV.y * 24.0 + UV.x * 3.0;
			VERTEX.y += bunch * ((UV.y - 0.33) * 0.88 + 0.036 * sin(crease));
			VERTEX.z += bunch * (0.105 + 0.068 * cos(crease));
			NORMAL = normalize(NORMAL + vec3(0.0, 1.35 * bunch * sin(crease) * sign(NORMAL.z), 0.0));
		}
		if (UV.y < 0.0) {
			float pull = grip * smoothstep(0.0, 0.75, -UV.y);
			VERTEX.z -= pull * (hold < 0.0 ? 0.11 : 0.025);
			VERTEX.y += pull * 0.025;
		}
		h *= 1.0 - 0.82 * grip;
		float gust = 0.5 + 0.5 * sin(TIME * 1.2 + UV.x * 2.0);
		VERTEX.z += h * h * (0.18 * gust + 0.025 * sin(TIME * 3.1 + UV.x * 7.0));
		VERTEX.y += h * h * (0.055 * gust + 0.02 * sin(TIME * 2.5 + UV.x * 6.0));
	}
	// A carried bundle turns with Father, even when he steps onto the train.
	at = carried ? transpose(mat3(MODEL_MATRIX)) * (VERTEX - MODEL_MATRIX[3].xyz) : VERTEX;
}

// A torn-off corner and five running stitches along the bias. Widths in metres.
vec3 mend(vec3 dye, vec2 p) {
	p.x += 0.14 * p.y;
	p.y -= p.x * 0.08;
	float aa = max(0.001, length(fwidth(p)) * 0.55);
	float edge = max(abs(p.x) - 0.097, abs(p.y) - 0.068);
	edge = max(edge, p.x - p.y - 0.108);
	float piece = 1.0 - smoothstep(-aa, aa, edge);
	float hem = 1.0 - smoothstep(0.002, 0.004 + aa, abs(edge + 0.009));
	vec3 cotton = mix(vec3(0.81,0.70,0.48), vec3(0.43,0.31,0.19), hem);
	// Five rounded loops with a small ridge where the thread catches light.
	float n = clamp(floor(p.x / 0.03 + 0.5), -2.0, 2.0);
	vec2 thread = vec2(p.x - n * 0.03, p.y - 0.031 + p.x * 0.15 + 0.0015 * sin(4.0 * n));
	thread.x -= clamp(thread.x, -0.005, 0.005);
	float stitch = length(thread) - 0.006;
	float ridge = 1.0 - smoothstep(0.0, 0.004 + aa, abs(thread.y + 0.002));
	cotton = mix(cotton, vec3(0.32,0.014,0.008) + vec3(0.28,0.039,0.018)*ridge, 1.0-smoothstep(-aa,aa,stitch));
	return mix(dye, cotton, piece);
}

void fragment() {
	vec2 uv = UV;
	vec2 patch_pos = vec2(UV.x - 0.19, -UV.y - 0.73);
	bool visible_side = UV.y < 0.0;
	if (carried || parcel.y != 0.0) {
		// Project along the sloping shoulder, including after static batching.
		vec3 d = carried ? at : at - parcel;
		float facing = carried ? d.z : dot(d.xz, vec2(0.68,-0.733));
		float across = carried ? d.x : dot(d.xz, vec2(0.733,0.68));
		uv = vec2(across, (0.215-d.y)*0.86 + (facing-0.14)*0.51);
		patch_pos = uv * vec2(1.12,1.32);
		patch_pos.x += 0.012 * sin(uv.y * 46.0);
		visible_side = facing > 0.07;
	}
	vec3 weave = as_light(texture(weave_tex, uv / 0.055).rgb);
	vec4 ink = texture(prints_tex, vec2(uv.x / 0.62, uv.y / 0.62));
	float print_mask = ink.g * 0.50;
	if (!carried && parcel.y == 0.0 && UV2.x > 0.8) {
		print_mask = texture(prints_tex, vec2(uv.x / 0.46, (UV2.x - 0.8)*5.0)).r * 0.73;
	}
	vec3 dye = mix(vec3(0.044,0.100,0.32), vec3(0.52,0.35,0.18),print_mask);
	vec3 sewn = mend(dye, patch_pos);
	vec3 c = (visible_side ? sewn : dye) * weave * 1.85 * mix(0.86,1.15,texture(noise_tex,uv/1.9).r);
	ALBEDO = as_seen(c);
	NORMAL_MAP = texture(weave_normal, uv / 0.055).xyz;
	NORMAL_MAP_DEPTH = 0.30;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = ALBEDO * 0.52;
}
