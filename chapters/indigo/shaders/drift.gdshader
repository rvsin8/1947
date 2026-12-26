shader_type spatial;
render_mode world_vertex_coords, blend_add, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
// Dust in the air round whoever is looking: seen only where light falls on it. Each mote stays in a box
// that goes along with the eye; one that leaves on one side comes back in on the other.
// INSTANCE_CUSTOM is where a mote begins, and in .a what kind of one it is.

uniform float box = 7.0;
uniform float size = 0.0065;
uniform vec3 wind = vec3(0.05, -0.012, 0.03);
uniform float strength = 0.55;

varying float near;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.rgb;
	float kind = INSTANCE_CUSTOM.a;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 at = seed * box + wind * TIME * (0.6 + kind) + 0.16 * vec3(sin(TIME * 0.31 + kind * 40.0), sin(TIME * 0.23 + kind * 17.0) * 0.6, cos(TIME * 0.27 + kind * 29.0));
	at = eye + mod(at - eye + box * 0.5, box) - box * 0.5;
	vec3 off = abs(at - eye) / (box * 0.5);
	near = (1.0 - smoothstep(0.7, 1.0, max(off.x, max(off.y, off.z)))) * smoothstep(0.25, 0.8, distance(at, eye));
	near *= 0.55 + 0.45 * sin(TIME * (0.7 + kind) + kind * 60.0);
	vec2 corner = UV - 0.5;
	VERTEX = at + (INV_VIEW_MATRIX * vec4(corner * size * (0.6 + 1.3 * kind * kind), 0.0, 0.0)).xyz;
}

void fragment() {
	float soft = smoothstep(0.5, 0.05, length(UV - 0.5));
	ALBEDO = vec3(1.0, 0.90, 0.74);
	ALPHA = soft * near * strength;
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? 0.32 : 0.10);
}
