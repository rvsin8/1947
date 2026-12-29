shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Low overdraw for mobile GPUs. Each opening has just two crossed ribbons.
// There is no screen or depth copy. The depth test hides the light behind people.
uniform sampler2D fibre : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_direction;
uniform vec3 beam_colour;
uniform float drift;
global uniform float daylight;
varying float wash;
varying vec3 thread;

void vertex() {
	// UV2 holds the horizontal normal of the opening. COLOR stores
	// the band weight, length and the offset within the painted grain.
	float side = dot(normalize(sun_direction.xz + vec2(.00001)), UV2);
	float falls = smoothstep(.12,.30,sun_direction.y) * (1.0 - smoothstep(.84,.98,sun_direction.y));
	wash = smoothstep(.38,.91,side) * falls * daylight * COLOR.r;
	vec3 across = vec3(-UV2.y, 0.0, UV2.x);
	vec3 normal = normalize(cross(sun_direction, across));
	wash *= smoothstep(.09, .48, abs(dot(normalize(CAMERA_POSITION_WORLD - VERTEX),normal)));
	vec3 start = VERTEX;
	VERTEX -= sun_direction * UV.y * COLOR.g * 10.0;
	thread = vec3(start.x + start.z + COLOR.b * 8.0, UV.y, start.y);
	if (wash < .003) { VERTEX = vec3(0.0); }
}

void fragment() {
	float width = smoothstep(0.0,.24,UV.x) * (1.0 - smoothstep(.67,1.0,UV.x));
	float fall = smoothstep(0.0,.18,UV.y) * (1.0 - smoothstep(.6,1.0,UV.y));
	float near_fade = smoothstep(.72,2.5,-VERTEX.z);
	float fleck = texture(fibre,thread.xy * vec2(.4,.11) + vec2(.008,-.018)*drift).r;
	float ripple = texture(fibre,thread.xy * vec2(1.8,.62) - vec2(.005,.014)*drift).r;
	float mist = (.24 + fleck * fleck * 1.8 + .36 * ripple) * .132;
	ALBEDO = beam_colour * wash * width * fall * near_fade * mist;
	ALPHA = 1.0;
}
