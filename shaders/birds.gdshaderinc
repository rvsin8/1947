// Positions on the spread handkerchief. A negative coordinate is unprinted.
// The beak on Shanti's block points east. Farida cut hers facing west.
uniform sampler2D birds : filter_linear_mipmap, repeat_disable;
uniform vec2 places = vec2(-1.0);
uniform sampler2D flecks : filter_linear_mipmap, repeat_enable;
const vec2 print_size = vec2(0.272,0.347);
const vec3 east_dye = vec3(0.47,0.043,0.026);
const vec3 west_dye = vec3(0.026,0.102,0.199);

float relief(vec2 point, float block) {
	// Keep derivatives intact outside the plate. Clamping both axes here
	// produces undefined samples on some compatibility drivers.
	vec2 relief_uv = point;
	float density = texture(birds,vec2(0.5*(block+relief_uv.x),relief_uv.y)).r;
	return density * float(max(abs(point.x-0.5),abs(point.y-0.5))<0.5);
}

vec3 printed(vec3 base, vec2 p) {
	if(max(places.x,places.y)>=0.0) {
		vec3 stain = texture(flecks,p*1.76).rgb;
		float dry = texture(flecks,p*13.1).g;
		vec2 softened = p + (stain.rg-0.5)*0.005;
		float one = relief((softened-vec2(places.x,0.5))/print_size+0.5,0.0);
		float two = relief((softened-vec2(places.y,0.5))/print_size+0.5,1.0);
		float ink = 1.0-0.4*smoothstep(0.63,0.95,dry)-0.12*stain.b;
		base *= mix(vec3(1.0),east_dye,one*ink);
		base *= mix(vec3(1.0),west_dye,two*ink);
	}
	return base;
}
