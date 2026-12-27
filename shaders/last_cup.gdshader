shader_type canvas_item;
render_mode unshaded;
// Brass seen straight down. Turning, hammer marks, wet inner rim,
// bubbles gathering against one side and reflected light from the yard.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float lifted = 0.0;
uniform float motion = 1.0;

float band(float at, float r, float half_w) {
	return 1.0-smoothstep(half_w,half_w+0.009,abs(r-at));
}

void fragment() {
	vec2 p = (UV-vec2(0.50))*2.60;
	p.y *= 1.024;
	vec2 np = texture(noise_tex,p*0.69).gb - 0.5;
	float r = length(p)+0.002*np.y;
	float a = atan(p.y+0.0001,p.x);
	float light = cos(a+1.07);
	float glow = pow(abs(light),12.0);
	vec3 tarnish = texture(noise_tex,vec2(a*0.7,r*1.1)).rgb;
	vec3 rim = mix(vec3(0.225,0.105,0.042), vec3(0.96,0.72,0.39),0.46+0.38*light+0.12*glow);
	rim *= 0.87+0.24*tarnish.x+0.065*cos(435.0*r+np.x*3.0);
	rim += (0.86+light*0.42)*vec3(0.29,0.23,0.18)*band(0.986,r,0.005);
	rim *= 1.0-0.44*band(0.966,r,0.009);
	rim += vec3(0.37,0.27,0.14)*band(0.943,r,0.002)*glow;
	float little = length(p+vec2(0.019,-0.014));
	float t = TIME*motion;
	float wave = sin(41.0*little-t*2.7+np.y*1.91)*0.003+lifted*0.013*sin(t*9.0+a);
	little += wave;
	float wet = smoothstep(0.853,0.861,little);
	vec3 milk = mix(vec3(0.617,0.321,0.154),vec3(0.83,0.525,0.284),0.69+np.x*0.21-0.42*p.y);
	float arch = smoothstep(-0.02,0.02,p.x-0.18+np.y*0.11);
	float cloud = smoothstep(-0.09,0.09,0.34-p.y-p.x*0.69-wave*3.8);
	milk += arch*cloud*(0.28+np.x*0.21)*vec3(0.56,0.56,0.59);
	milk *= 0.98-0.2*smoothstep(0.73,0.872,little)*(0.5-light*0.47);
	milk += vec3(0.23,0.22,0.19)*band(0.84,little,0.002)*pow(max(0.0,light),3.0);
	milk *= 1.0-0.17*band(0.855,little,0.004);
	vec3 color = mix(milk,rim,wet);
	vec2 shift = vec2(-0.079,0.087)*(1.0+lifted*0.75);
	float shadow = length(p-shift);
	float thickness = 0.48*(1.0-smoothstep(0.87,1.11+lifted*0.3,shadow));
	float solid = 1.0-smoothstep(1.0,1.009,r);
	float alpha = max(solid,thickness*(1.0-lifted));
	COLOR = vec4(mix(vec3(0.17,0.07,0.01),color,solid),COLOR.a*alpha);
}
