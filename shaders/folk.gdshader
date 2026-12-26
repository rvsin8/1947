shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// People: skin, hair and cloth. COLOR.r is a point's own tone, COLOR.g how open it lies to the sky,
// so folds stay soft and deep in any light. UV2.x tells how far a point follows the head, UV2.y the breath.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile = vec2(1.0);  // Metres covered by one repeat of a cloth.
uniform vec4 tint : source_color = vec4(1.0);
uniform float relief : hint_range(0.0, 2.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float shine : hint_range(0.0, 1.0) = 0.2;
uniform vec3 glow_through : source_color = vec3(0.0);  // Light that comes through thin cloth and skin.
uniform float dust : hint_range(0.0, 1.0) = 0.0;  // Courtyard dust in the lowest hems.
uniform vec3 neck = vec3(0.0, 1.4, 0.0);  // The point the head turns about.
uniform float pace = 1.0;  // Everyone breathes and shifts in their own time.
uniform float dyed = 0.0;  // 1 for the clothes of a crowd: INSTANCE_CUSTOM.rgb is what each one's dye adds, .a their time.

instance uniform vec2 look = vec2(0.0);  // Where the head is turned: sideways and down, in radians.
instance uniform vec2 gait = vec2(0.0);  // Walking: how much, and where in the stride.
// Shoulder turn, lean, side shift, stance (0 normal, 1 walking, -1/2 seated/walking with cane).
instance uniform vec4 posture = vec4(0.0);

varying float low;
varying vec3 dye;

vec3 turned(vec3 p, vec2 by) {
	p.xz = mat2(vec2(cos(by.x), -sin(by.x)), vec2(sin(by.x), cos(by.x))) * p.xz;
	p.yz = mat2(vec2(cos(by.y), sin(by.y)), vec2(-sin(by.y), cos(by.y))) * p.yz;
	return p;
}

// Legs swing from the hip and bend at the knee; whatever hangs over them goes along.
void walk(inout vec3 p, inout vec3 n) {
	float hip = neck.y * 0.62;
	float side = smoothstep(-0.07, 0.07, p.x) * 2.0 - 1.0;
	float below = max(hip - p.y, 0.0);
	float held = smoothstep(0.0, 0.18, below);
	float swing = 0.40 * gait.x * sin(gait.y) * side * held;
	float knee = max(hip * 0.50 - p.y, 0.0);
	float bend = 0.85 * gait.x * max(cos(gait.y) * side, 0.0) * smoothstep(0.0, 0.12, knee);
	if (posture.w > 0.0) {
		// A planted heel stays level while the other foot clears the ground.
		bend *= 0.54;
		swing *= 0.86;
	}
	// The lower leg first, about the knee, then the whole leg about the hip.
	p.z -= sin(bend) * knee;
	p.y += (1.0 - cos(bend)) * knee;
	below = max(hip - p.y, 0.0);
	p.z += sin(swing) * below;
	p.y += (1.0 - cos(swing)) * below;
	n = normalize(vec3(n.x, n.y * cos(swing) - n.z * sin(swing), n.y * sin(swing) + n.z * cos(swing)));
	// The body leans into the step, and shoulders turn against the hips.
	float over = smoothstep(hip * 0.9, neck.y, p.y);
	float sway = 0.07 * gait.x * sin(gait.y) * over;
	p.xz += vec2(-p.z, p.x) * sway * vec2(-1.0, -1.0);
	p.z += 0.045 * gait.x * over;
	p.y += 0.016 * gait.x * cos(2.0 * gait.y) - 0.012 * gait.x;
	if (posture.w > 0.0) {
		float sole = 1.0 - smoothstep(0.0, hip * 0.6, low);
		p.y -= sole * ((1.0 - cos(swing)) * below + gait.x * (0.016 * cos(2.0 * gait.y) - 0.012));
	}
}

void vertex() {
	low = VERTEX.y;
	dye = vec3(1.0) + INSTANCE_CUSTOM.rgb * dyed;
	float t = TIME * pace + INSTANCE_CUSTOM.a * 40.0;
	// Small slow turns of a listening head, never the same twice.
	vec2 by = vec2(sin(t * 0.31) + 0.6 * sin(t * 0.83 + 1.3), 0.7 * sin(t * 0.47 + 0.6) + 0.35 * sin(t * 1.7)) * vec2(0.030, 0.016) * UV2.x;
	by += look * UV2.x;
	VERTEX = neck + turned(VERTEX - neck, by);
	NORMAL = turned(NORMAL, by);
	TANGENT = turned(TANGENT, by);
	VERTEX += (NORMAL * 0.0030 + vec3(0.0, 0.0018, 0.0)) * (0.5 + 0.5 * sin(t * 1.55)) * UV2.y;
	vec3 rest = VERTEX;
	if (gait.x > 0.001) {
		walk(VERTEX, NORMAL);
	}
	// One rigid rotation above the collar. No new weights across the face.
	if (dot(posture.xyz, posture.xyz) > 0.0) {
		vec3 waist = vec3(0.0, neck.y * 0.58, 0.0);
		vec2 lean = posture.xy * smoothstep(waist.y, neck.y * 0.87, low);
		VERTEX = waist + turned(VERTEX - waist, lean);
		VERTEX.x += posture.z * smoothstep(0.0, waist.y, low);
		NORMAL = turned(NORMAL, lean);
		TANGENT = turned(TANGENT, lean);
		// The cane is a separate timber surface. Ease the reach away at the
		// wrists so the hand keeps hold as Grandfather leans or steps out.
		if (posture.w == -1.0 || posture.w == 2.0) {
			float wrist = smoothstep(0.28, 0.39, rest.z) * smoothstep(0.68, 0.79, low);
			// Keep the seated beard, which reaches 0.925 m, free of this weight.
			float end = posture.w == -1.0 ? 0.924 : 1.05;
			wrist *= 1.0 - smoothstep(end - 0.05, end, low);
			VERTEX = mix(VERTEX, rest, wrist);
		}
	}
}

void fragment() {
	vec3 c = texture(albedo_tex, UV / tile).rgb * tint.rgb * dye * COLOR.r;
	c = mix(c, vec3(0.45, 0.33, 0.21) * (0.5 + 0.5 * COLOR.r), dust * smoothstep(0.42, 0.02, low));
	// Deep folds are lit by the earth and walls around, so they turn warm rather than grey.
	ALBEDO = c * mix(vec3(0.62, 0.49, 0.38), vec3(1.0), smoothstep(0.0, 0.9, COLOR.g));
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = texture(normal_tex, UV / tile).xyz;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = roughness;
	SPECULAR = shine;
	BACKLIGHT = c * glow_through * COLOR.g;
}
