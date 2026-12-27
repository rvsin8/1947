shader_type canvas_item;
// A close look at the warp and weft. The thread count is constant as
// the display gets smaller. Contrast falls off before the twill aliases.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool reverse = false;

void fragment() {
	vec2 uv = UV;
	vec2 mm = uv * vec2(985.0,377.0);
	vec3 grain = texture(noise_tex, uv*vec2(3.6,1.28)).rgb;
	vec3 dye = texture(noise_tex, uv*vec2(0.98,0.39)+0.18).rgb;
	float weft = sin(mm.y*1.94+grain.x*2.1+1.1*sin(mm.x*0.091));
	float warp = cos(mm.x*1.85+grain.y*2.7+0.4*sin(mm.y*0.11));
	float pixels = max(length(dFdx(mm)),length(dFdy(mm)));
	float cloth = mix(weft,warp,0.5+0.5*weft*warp);
	float body = 0.935+0.27*(grain.b-0.5)+0.49*(dye.g-0.5);
	body += 0.118 * cloth * (1.0-smoothstep(1.08,3.6,pixels));
	body += 0.022 * sin(mm.x/4.5+grain.r);
	float fold = smoothstep(-0.35,0.85,sin(mm.x*0.034+0.01*mm.y+dye.g*5.0));
	body *= 1.0-0.048*fold;
	vec3 ground = reverse ? vec3(0.22,0.30,0.355) : vec3(0.107,0.225,0.289);
	float hem = min(min(mm.x,985.0-mm.x),min(mm.y,377.0-mm.y));
	float border = 1.0-smoothstep(-0.5,0.7,abs(hem-19.0+grain.g*2.0)-8.5);
	vec3 base = mix(ground,vec3(0.602,0.231,0.146),border);
	float edge = 1.0-smoothstep(1.1,2.4,abs(hem-30.0+grain.g*2.0));
	base = mix(base,vec3(0.8,0.53,0.211),edge);
	body *= (0.88+0.12*sin(uv.y*3.1416))*(1.0-0.094*length(uv-0.5));
	float clipped = smoothstep(1.1,2.7,hem-grain.b*5.6);
	COLOR *= vec4(body*base,clipped);
}
