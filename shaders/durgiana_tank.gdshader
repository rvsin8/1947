shader_type spatial;
render_mode cull_back, specular_disabled;

// Work in the island frame so a rotated approach keeps the reflection aligned.
// Opaque water. No second camera, scene colour copy or refraction buffer.
varying vec3 eye;
varying vec3 surface;
uniform vec3 deep : source_color = vec3(0.17, 0.32, 0.32);
uniform vec3 sky : source_color = vec3(0.62, 0.73, 0.69);
uniform vec3 plaster : source_color = vec3(0.81, 0.72, 0.55);

void vertex() {
	surface = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 incident = normalize(surface - eye);
	float distance_fade = 1.0 - smoothstep(18.0, 65.0, length(surface - eye));
	vec2 p = surface.xz;
	float swell = sin(dot(p, vec2(0.61, 2.8)) + TIME * 0.73);
	float ripple = sin(p.y * 13.0 + 1.9 * swell + p.x * 1.2 - TIME * 1.35);
	float stroke = sin(p.x * 3.32 + p.y * 22.0 + TIME + swell * 2.4);
	float wave = swell * 0.35 + distance_fade * (0.45 * ripple + 0.2 * stroke);
	vec3 ray = vec3(incident.x + wave * 0.022, max(0.001, -incident.y + wave * 0.042), incident.z + ripple * 0.009 * distance_fade);
	// Intersect the reflected sightline with the two-storey hall and a simplified dome.
	vec3 inv_ray = 1.0 / mix(ray, vec3(0.00001), lessThan(abs(ray), vec3(0.00001)));
	vec3 a = (vec3(-9.0, 0.68, -9.0) - surface) * inv_ray;
	vec3 b = (vec3(9.0, 11.88, 9.0) - surface) * inv_ray;
	vec3 entry = min(a,b);
	vec3 exit_t = max(a,b);
	float near_t = max(entry.x, max(entry.y, entry.z));
	float far_t = min(exit_t.x, min(exit_t.y, exit_t.z));
	vec3 offset = surface - vec3(0.0, 14.78, 0.0);
	vec3 closest = offset + ray * max(0.0, -dot(offset, ray) / dot(ray, ray));
	vec3 reflected = mix(sky, plaster * 0.84, 1.0 - smoothstep(3.8, 4.1, length(closest)));
	if (near_t < far_t && near_t > 0.0) {
		vec3 hit = surface + ray * near_t;
		float across = entry.x > entry.z ? hit.z : hit.x;
		float bay = abs(mod(across, 2.88) - 1.44);
		float opening = 1.0 - smoothstep(0.7, 1.1, bay);
		reflected = mix(plaster, deep, opening * (1.0 - smoothstep(3.0, 4.1, mod(hit.y - 0.68, 5.2))));
	}
	float grazing = 1.0 - abs(incident.y);
	float shade = smoothstep(0.0, 3.0, max(abs(p.x), abs(p.y)) - 15.0);
	if (p.y > 15.0) {
		shade *= smoothstep(3.0, 5.2, abs(p.x));
	}
	vec3 paint = mix(deep, reflected, grazing * grazing * 0.73 * shade);
	ALBEDO = paint * (0.94 + 0.14 * wave) + sky * smoothstep(0.64, 0.91, wave) * 0.45;
	ROUGHNESS = 1.0;
}
