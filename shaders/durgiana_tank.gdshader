shader_type spatial;
render_mode cull_back, specular_disabled;

// Work in the island frame so a rotated approach keeps the reflection aligned.
// Opaque water. No second camera, scene colour copy or refraction buffer.
varying vec3 eye;
varying vec3 surface;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform float dusk = 0.;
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
	// Directional patches travel across one another. Distant flecks
	// merge into the reflected sky before they shrink to one pixel.
	vec2 d = mat2(vec2(.88,.475),vec2(-.475,.88))*p;
	vec2 t = TIME*vec2(.0061,-.014);
	vec3 wide = texture(weather,d*vec2(.014,.028)+t*.22).rgb-.5;
	vec3 broken = texture(weather,d*vec2(.046,.205)-t+wide.rg*.028).rgb-.5;
	vec2 crosswind = mat2(vec2(.42,-.91),vec2(.91,.42))*d;
	vec3 speck = texture(weather,crosswind*vec2(.18,.52)+t*1.64+wide.bg*.12).rgb-.5;
	float gust = .47+.44*smoothstep(-.37,.32,wide.g+.5*wide.b);
	float stroke = sin(d.y*7.34+d.x*.684+wide.g*5.62-TIME*1.303);
	float wave = wide.r*.54 + gust*(broken.g*1.19+.62*speck.b+.128*stroke)*distance_fade;
	vec3 ray = vec3(incident.x + wave * 0.029, max(0.001, -incident.y + wave * 0.079), incident.z + (wide.g+broken.r) * 0.024 * distance_fade);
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
	vec3 air = mix(sky,mix(sky,plaster,.69),dusk);
	// A low, broken line of ochre roofs and trees along the bank.
	vec2 shore = vec2(89.,72.)*sign(ray.xz);
	vec2 edge = (shore-p)*inv_ray.xz;
	float h = min(edge.x,edge.y);
	vec2 bank = p+ray.xz*h;
	float beyond = edge.x<edge.y ? bank.y : bank.x;
	float roof = 5.95 + 1.93*sin(floor(beyond*.154)*19.) + 1.35*wide.r;
	float reaches = 1.-smoothstep(roof-.68,roof+.68,ray.y*h);
	vec3 far_side = mix(plaster*.69,deep*.92,smoothstep(-.19,.28,broken.b+wide.g));
	vec3 reflected = mix(mix(air,far_side,.64*reaches), plaster * 0.91, 1.0 - smoothstep(3.8, 4.1, length(closest)));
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
	float glint = smoothstep(.245,.552,wave+speck.r*.281)*distance_fade;
	ALBEDO = paint * (0.95 + 0.25 * wave) + air * glint * .36;
	EMISSION = paint*(.086+.043*distance_fade)+air*(.056*glint);
	ROUGHNESS = 1.0;
}
