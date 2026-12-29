shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The cast as a browser, a telephone and a full platform see it: tools/cast/lighten.py has worked cloth, dust and the shade
// of folds into the corners of the mesh, so that one plain surface does for shirt, turban, hands and shoes.
// COLOR.rgb: what comes back, as on the screen, COLOR.a: how freely it hangs. UV2.x: metres to a woven border, UV2.y: cloth.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool pictured = false;  // a print, or the skin of a head
uniform bool head = false;  // COLOR.r: the mouth is dark inside, COLOR.g: openness
uniform bool eye = false;
uniform vec4 border = vec4(0.0);  // As on the screen, like the corners it is mixed with.
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough : hint_range(0.0, 1.0) = 0.92;
uniform float shine : hint_range(0.0, 1.0) = 0.10;
uniform float thin : hint_range(0.0, 1.0) = 0.22;
uniform bool crowd = false;  // INSTANCE_CUSTOM.rgb is what somebody's dye adds, .a their own time.
instance uniform vec4 breath = vec4(0.0);
instance uniform vec3 dyed = vec3(0.0);

varying vec3 dye;
varying vec3 seen_from;

#include "res://shaders/lane_light.gdshaderinc"
#include "res://shaders/cast/eyelight.gdshaderinc"

void vertex() {
	float own = crowd ? INSTANCE_CUSTOM.a * 6.28 : breath.z;
	float air = crowd ? 1.0 : breath.w;
	float t = TIME * 1.1 + own;
	float loose = head || eye ? 0.0 : COLOR.a;
	VERTEX.x += loose * (breath.x + 0.0045 * air * sin(t + VERTEX.y * 5.0 + VERTEX.x * 3.0));
	VERTEX.z += loose * (breath.y + 0.0060 * air * sin(t * 0.83 + VERTEX.y * 4.0 + VERTEX.x * 6.0));
	if (crowd) {
		// Nobody who waits stands like a post: the breath lifts the breast, and the weight goes over by a hand's breadth a minute.
		float up = smoothstep(0.55, 1.35, VERTEX.y);
		VERTEX.z += up * 0.0032 * sin(t * 1.45);
		VERTEX.x += smoothstep(0.05, 1.5, VERTEX.y) * 0.010 * sin(TIME * 0.21 + own * 2.0);
		dye = INSTANCE_CUSTOM.rgb;
	} else {
		dye = dyed;
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	float open = 1.0;
	if (head) {
		c = texture(albedo_tex, UV).rgb;
		if (!OUTPUT_IS_SRGB) {
			c = pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
		}
		c = mix(vec3(0.24, 0.12, 0.11), c, smoothstep(0.15, 0.75, COLOR.r));
		open = clamp(mix(COLOR.g, smoothstep(0.0, 0.62, COLOR.g), 0.75), 0.0, 1.0);
		c *= mix(vec3(0.80, 0.66, 0.60), vec3(1.0), smoothstep(0.0, 0.85, open));
	} else if (eye) {
		c = texture(albedo_tex, UV).rgb;
		if (!OUTPUT_IS_SRGB) {
			c = pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
		}
		c *= mix(0.62, 1.0, smoothstep(0.1, 0.75, COLOR.g));
	} else if (pictured) {
		vec3 p = texture(albedo_tex, UV).rgb;
		c *= OUTPUT_IS_SRGB ? p : pow(max(p, vec3(0.0)), vec3(1.0 / 2.2));
	}
	if (border.a > 0.5) {
		c = mix(c, border.rgb * (0.4 + 0.75 * c.g), 1.0 - smoothstep(0.022, 0.044, UV2.x));
	}
	if (head) {
		c *= 1.0 + 0.16 * from_the_child(VERTEX, NORMAL);
	} else if (eye) {
		c = c * (1.0 + 0.14 * from_the_child(VERTEX, NORMAL)) + vec3(0.62) * in_the_eye(VERTEX, NORMAL) * smoothstep(0.1, 0.75, COLOR.g);
	}
	c = clamp(c + dye * UV2.y * (0.35 + 0.65 * c), vec3(0.02), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = eye ? 0.14 : rough;
	SPECULAR = eye ? 0.5 : shine;
	BACKLIGHT = ALBEDO * thin;
	if (head) {
		ROUGHNESS = 0.58;
		SPECULAR = 0.32;
		BACKLIGHT = vec3(0.16, 0.05, 0.03) * open;
	}
	LANE_LIGHT;
}
