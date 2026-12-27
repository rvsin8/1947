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

uniform vec3 brow_a = vec3(0.0);
uniform vec3 brow_b = vec3(0.0);
uniform bool cane = false;
uniform float face = 0.0;
// Smile, inner brow lift, and brow contraction. Neutral on distant figures.
instance uniform vec3 expression = vec3(0.0);
instance uniform vec2 speech = vec2(0.0); // Jaw opening and lip rounding.
uniform bool is_eye = false;
uniform sampler2D lid_skin : source_color, hint_default_white;
instance uniform vec2 glance = vec2(0.0);
instance uniform float blink = 0.0;
instance uniform vec2 look = vec2(0.0);  // Where the head is turned: sideways and down, in radians.
instance uniform vec2 gait = vec2(0.0);  // Walking: how much, and where in the stride.
// Shoulder turn, lean, side shift, stance (0 normal, 1 walking, -1/2 seated/walking with cane).
instance uniform vec4 feet = vec4(0.0);
instance uniform vec2 lower_paper = vec2(0.0); // Left and right elbow angles for the register clerk.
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
	if (posture.w > 0.0 && low < hip) {
		// Narrow the blend near the ankles so both shoes keep their shape.
		float split = mix(0.022, 0.085, smoothstep(0.0, hip, low));
		vec2 foot = mix(feet.zw, feet.xy, smoothstep(-split, split, p.x));
		float height = clamp((low / hip - 0.14) / 0.86, 0.0, 1.0);
		float knee_weight = 4.0 * height * (1.0 - height);
		float bounce = gait.x * (0.016 * cos(2.0 * gait.y) - 0.012);
		// Flex the knee forward as the foot lifts. The hip carries the body bob.
		float flex = sqrt(hip * max(foot.y, 0.0)) * 0.50;
		vec2 leg = p.zy + vec2(foot.x * (1.0 - height) + flex * knee_weight,
				mix(foot.y, bounce, height));
		float slope = (foot.x - 4.0 * flex * (1.0 - 2.0 * height)) / (hip * 0.86);
		n.y += slope * n.z * smoothstep(0.0, 0.09, height) * (1.0 - smoothstep(0.86, 1.0, height));
		n = normalize(n);
		p.zy = leg;
	} else if (posture.w <= 0.0) {
		float side = smoothstep(-0.07, 0.07, p.x) * 2.0 - 1.0;
		float below = max(hip - p.y, 0.0);
		float held = smoothstep(0.0, 0.18, below);
		float swing = 0.40 * gait.x * sin(gait.y) * side * held;
		float knee = max(hip * 0.50 - p.y, 0.0);
		float bend = 0.85 * gait.x * max(cos(gait.y) * side, 0.0) * smoothstep(0.0, 0.12, knee);
		// The lower leg first, about the knee, then the whole leg about the hip.
		p.z -= sin(bend) * knee;
		p.y += (1.0 - cos(bend)) * knee;
		below = max(hip - p.y, 0.0);
		p.z += sin(swing) * below;
		p.y += (1.0 - cos(swing)) * below;
		n = normalize(vec3(n.x, n.y * cos(swing) - n.z * sin(swing), n.y * sin(swing) + n.z * cos(swing)));
	}
	// The body leans into the step, and shoulders turn against the hips.
	float over = smoothstep(hip * 0.9, neck.y, p.y);
	float sway = 0.07 * gait.x * sin(gait.y) * over;
	p.xz += vec2(-p.z, p.x) * sway * vec2(-1.0, -1.0);
	p.z += 0.045 * gait.x * over;
	if (posture.w <= 0.0 || low >= hip) p.y += 0.016 * gait.x * cos(2.0 * gait.y) - 0.012 * gait.x;

}

// The cane's tip and the opposite foot share their planted interval.
// Pivot the shaft at its tip. The wrist follows the same rigid transform.
vec3 cane_pose(vec3 point) {
	vec3 tip = vec3(-0.154, 0.0, 0.4675);
	float tilt = -0.82 * feet.x;
	return tip + turned(point - tip, vec2(0.0, tilt)) + vec3(0.0, 0.76 * feet.y, feet.x);
}

void vertex() {
	low = VERTEX.y;
	dye = vec3(1.0) + INSTANCE_CUSTOM.rgb * dyed;
	float t = TIME * pace + INSTANCE_CUSTOM.a * 40.0;
	// Small slow turns of a listening head, never the same twice.
	vec2 by = vec2(sin(t * 0.31) + 0.6 * sin(t * 0.83 + 1.3), 0.7 * sin(t * 0.47 + 0.6) + 0.35 * sin(t * 1.7)) * vec2(0.030, 0.016) * UV2.x;
	by += look * UV2.x;
	// A suppressed laugh lifts the shoulders and tucks the chin.
	if (expression.x > 0.75) {
		float laugh = smoothstep(0.75, 0.93, expression.x);
		float upper = smoothstep(neck.y * 0.58, neck.y, VERTEX.y);
		by.y += 0.115 * laugh * UV2.x;
		VERTEX.z += 0.033 * laugh * upper;
		VERTEX.y += 0.018 * laugh * upper * (1.0 - UV2.x);
	}
	// The faces share a UV layout. Follow the lower lip down to the
	// chin, fading the displacement out along the sides of the jaw.
	if (face > 0.0 && speech.x > 0.0) {
		float side = UV.y - 0.5259;
		float jaw = smoothstep(0.378, 0.385, UV.x) * (1.0 - smoothstep(0.432, 0.49, UV.x));
		float spread = smoothstep(0.389, 0.43, UV.x);
		jaw *= 1.0 - smoothstep(0.007, 0.036 + 0.052 * spread, abs(side));
		float lip = (1.0 - smoothstep(0.009, 0.024, abs(UV.x - 0.38))) * (1.0 - smoothstep(0.015, 0.048, abs(side)));
		VERTEX.y -= face * 0.0055 * speech.x * jaw;
		VERTEX.z += face * (0.003 * speech.y * lip - 0.0015 * speech.x * jaw);
		VERTEX.x += face * 0.16 * side * lip * speech.y;
	}
	if (face > 0.0 && dot(expression, expression) > 0.0) {
		float side = UV.y - 0.5259;
		float across = abs(side);
		float smile = expression.x * face;
		float lip = 1.0 - smoothstep(0.005,0.043,abs(UV.x - 0.382));
		float corner = lip * smoothstep(0.006,0.034,across) * (1.0 - smoothstep(0.038,0.085,across));
		float cheek = (1.0 - smoothstep(0.005,0.040,abs(UV.x - 0.339))) * (1.0 - smoothstep(0.012,0.062,abs(across - 0.064)));
		VERTEX.y += smile * (0.0075 * corner + 0.003 * cheek);
		VERTEX.z += smile * (0.002 * cheek - 0.002 * corner);
		VERTEX.x -= sign(side) * smile * 0.003 * corner;
	}
	if (brow_a.x > brow_b.x && (expression.y != 0.0 || expression.z != 0.0)) {
		vec3 axis = brow_a - brow_b;
		vec3 delta = VERTEX - (brow_a + brow_b) * 0.5;
		float along = dot(delta,axis) / dot(axis,axis);
		vec3 off = delta - along * axis;
		float weight = (1.0 - smoothstep(0.006,0.024,abs(off.y))) * (1.0 - smoothstep(0.009,0.029,abs(off.z)));
		weight *= 1.0 - smoothstep(0.78,1.07,abs(along));
		float inner = 1.0 - smoothstep(0.09,0.79,abs(along));
		VERTEX.y += weight * (0.006 * expression.y * inner - 0.003 * expression.z * (1.0 - inner));
		VERTEX.x -= weight * along * 0.0035 * expression.z;
	}
	VERTEX = neck + turned(VERTEX - neck, by);
	NORMAL = turned(NORMAL, by);
	TANGENT = turned(TANGENT, by);
	VERTEX += (NORMAL * 0.0030 + vec3(0.0, 0.0018, 0.0)) * (0.5 + 0.5 * sin(t * 1.55)) * UV2.y;
	vec3 rest = VERTEX;
	if (lower_paper.x > 0.0 && low > 0.94 && low < 1.36) {
		// The cuffs overlap the kurta in front view. Weight them by depth too.
		float side = abs(rest.x + 0.01);
		float sleeve = smoothstep(0.11, 0.19, side) * smoothstep(0.055, 0.23, rest.z);
		float hand = smoothstep(0.20, 0.30, rest.z);
		float weight = max(hand, sleeve) * (1.0 - smoothstep(1.22, 1.34, low));
		vec3 pivot = vec3(rest.x, 1.115, 0.073);
		vec2 tilt = vec2(0.0, weight * (rest.x < 0.0 ? lower_paper.x : lower_paper.y));
		VERTEX = pivot + turned(rest - pivot, tilt);
		NORMAL = turned(NORMAL, tilt);
		TANGENT = turned(TANGENT, tilt);
	} else if (cane) {
		if (posture.w == 2.0) {
			VERTEX = cane_pose(rest);
			vec2 tilt = vec2(0.0, -0.82 * feet.x);
			NORMAL = turned(NORMAL, tilt);
			TANGENT = turned(TANGENT, tilt);
		}
	} else if (posture.w == 2.0 && face > 0.0 && rest.x > 0.0 && low > 0.40 && low < 1.12) {
		// The free hand hangs below hip height. Swing it from the elbow
		// instead of bending the fingertips with the moving thigh.
		vec3 elbow = vec3(0.245, 1.06, 0.10);
		float arm = 0.46 * feet.x * (1.0 - smoothstep(0.95, 1.06, low));
		VERTEX = elbow + turned(rest - elbow, vec2(0.0, arm));
		NORMAL = turned(NORMAL, vec2(0.0, arm));
		TANGENT = turned(TANGENT, vec2(0.0, arm));
	} else if (gait.x > 0.001) {
		walk(VERTEX, NORMAL);
	}
	// One rigid rotation above the collar. No new weights across the face.
	if (!cane && dot(posture.xyz, posture.xyz) > 0.0) {
		vec3 waist = vec3(0.0, neck.y * 0.58, 0.0);
		vec2 lean = posture.xy * smoothstep(waist.y, neck.y * 0.87, low);
		VERTEX = waist + turned(VERTEX - waist, lean);
		VERTEX.x += posture.z * smoothstep(0.0, waist.y, low);
		NORMAL = turned(NORMAL, lean);
		TANGENT = turned(TANGENT, lean);
	}
	if (posture.w == -1.0) {
		// Keep his hands still on the seated cane without moving his beard.
		float wrist = smoothstep(0.28, 0.39, rest.z) * smoothstep(0.68, 0.79, low);
		VERTEX = mix(VERTEX, rest, wrist * (1.0 - smoothstep(0.874, 0.924, low)));
	} else if (!cane && posture.w == 2.0 && rest.x < 0.0 && rest.z > 0.15) {
		float grip = smoothstep(0.15, 0.32, rest.z) * smoothstep(0.74, 0.86, low);
		grip *= 1.0 - smoothstep(1.0, 1.14, low);
		VERTEX = mix(VERTEX, cane_pose(rest), grip);
	}
}

void fragment() {
	// The two eye islands have mirrored horizontal axes. Keep the lids fixed.
	vec2 sample_at = UV / tile;
	if (is_eye) {
		sample_at -= glance * vec2(UV.x > UV.y ? 0.22 : -0.22, 0.20);
	}
	vec3 c = texture(albedo_tex, sample_at).rgb * tint.rgb * dye * COLOR.r;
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
	if (is_eye && blink > 0.0) {
		// Each iris has its own island in the eye atlas. The upper lid
		// travels farther than the lower one, meeting just below the pupil.
		vec2 local = UV - (UV.x > UV.y ? vec2(0.706, 0.296) : vec2(0.294, 0.706));
		float seam = 0.028 - 0.95 * local.x * local.x;
		float upper = seam - (1.0 - blink) * 0.128;
		float lower = seam + (1.0 - blink) * 0.083;
		float cover = smoothstep(-0.016, 0.0, max(upper - local.y, local.y - lower));
		vec3 skin = textureLod(lid_skin, vec2(0.33, 0.43), 2.0).rgb;
		float edge = 1.0 - smoothstep(0.004, 0.019, abs(local.y - upper));
		ALBEDO = mix(ALBEDO, skin * COLOR.g, cover);
		ALBEDO *= 1.0 - 0.65 * edge;
		ROUGHNESS = mix(ROUGHNESS, 0.6, cover);
		SPECULAR *= 1.0 - cover;
	}
}
