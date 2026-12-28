shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Work in the locomotive's own frame. The water streaks on the
// tender stay with the plate even when we pass under the bridge.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float steady = 1.;
varying vec3 plate;
varying vec3 facing;
#include "seen.gdshaderinc"

void vertex() {
	plate = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec2 p = vec2(plate.x+.723*plate.z,plate.y+.533*plate.z);
	vec3 small = texture(noise_tex,p*vec2(1.87,2.8)).rgb;
	vec3 large = texture(noise_tex,p*.423).rgb;
	float drain = texture(noise_tex,vec2(p.x*1.953,plate.y*.19)).b;
	float wash = smoothstep(.396,.736,drain+.25*(large.r-.5));
	float filmed = smoothstep(.29,.59,small.g*.25+large.r*.75);
	float dust = smoothstep(.2,.87,facing.y)*(.35+.65*large.b);
	float rust = smoothstep(.62,.78,small.g*.4+drain*.6)*filmed;
	float foot = 1.-smoothstep(.4,2.12,plate.y);
	vec3 base = COLOR.rgb*(.73+.47*large.g+.33*(small.r-.5));
	vec3 patina = base+vec3(.019,.015,.010)*wash+vec3(.034,.027,.018)*dust;
	patina *= 1.-.24*filmed;
	patina = mix(patina,vec3(.119,.042,.017),rust*(.23+.37*foot));
	ALBEDO = as_seen(patina);
	ROUGHNESS = .341+.14*wash+.19*dust+.096*small.b;
	METALLIC = .235-.127*rust;
	SPECULAR = .385+.062*large.g;
}
