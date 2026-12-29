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

// Godot allows sixteen of these for each figure, and with the arms, the legs and the face all are taken.
instance uniform vec4 look = vec4(0.0);  // The head: sideways and down, in radians. The shoulders: turn and lean.
instance uniform vec4 gait = vec4(0.0);  // Walking: how much, and where in the stride. A laugh. A stick (1 seated, 2 standing) or the opening of Mother's shawl (0 to -1).

varying float low;
varying vec3 dye;

vec3 turned(vec3 p, vec2 by) {
	p.xz = mat2(vec2(cos(by.x), -sin(by.x)), vec2(sin(by.x), cos(by.x))) * p.xz;
	p.yz = mat2(vec2(cos(by.y), sin(by.y)), vec2(-sin(by.y), cos(by.y))) * p.yz;
	return p;
}


// A frame fitted separately to each head, measured between the irises.
// The eye and lid are separate surfaces. Move the lid across the sphere,
// and keep the shape of the iris when a glance runs ahead of the head.
uniform mat3 face_basis = mat3(1.0);
uniform vec3 eye_mid;
uniform vec2 features;
uniform int anatomy = 0;
global uniform float daylight;
uniform int weave = 0;
uniform bool seam = false;
instance uniform vec4 thread = vec4(0.0,0.0,0.0,1.0);
instance uniform vec3 dye_body = vec3(1.0);
instance uniform vec3 dye_trim = vec3(1.0);
instance uniform vec4 proportions = vec4(0.0, 0.0, 1.0, 0.0);
instance uniform vec4 expression = vec4(0.0); // Blink, open, corners, brows.
instance uniform vec4 gesture = vec4(0.0); // Cant, inclination, glance.

uniform bool reading = false;
uniform int crossed_arms = 0; // 1 for the standing girl, 2 for Father.
uniform bool seated_child = false;
uniform int printer = 0;
instance uniform vec4 arm_l = vec4(0.,0.,0.,1.);
instance uniform vec4 arm_r = vec4(0.,0.,0.,1.);
instance uniform vec4 wrist_l = vec4(0.,0.,0.,1.);
instance uniform vec4 wrist_r = vec4(0.,0.,0.,1.);

vec3 swung(vec4 q, vec3 v) {
	return v + 2.0*cross(q.xyz,cross(q.xyz,v) + q.w*v);
}

// Only the seated girl's left arm moves. On her sleeve, alpha follows the
// bend of the elbow. Below the cuff it rolls the hand about the wrist.
void offered(inout vec3 p, inout vec3 n, inout vec3 t, vec2 weights) {
	vec3 shoulder = vec3(.121, .410, .062);
	vec3 elbow = vec3(.170, .229, .096);
	vec3 wrist = vec3(.077, .160, .175);
	vec3 joint = shoulder + swung(arm_r, elbow - shoulder);
	vec3 end = joint + swung(wrist_r, wrist - elbow);
	vec3 lower = joint + swung(wrist_r, p - elbow);
	vec3 rest = anatomy == 1 ? end + swung(wrist_l, p - wrist) : lower;
	vec3 start = anatomy == 1 ? lower : shoulder + swung(arm_r, p - shoulder);
	vec4 a = anatomy == 1 ? wrist_r : arm_r;
	vec4 b = anatomy == 1 ? wrist_l : wrist_r;
	p = mix(p, mix(start, rest, weights.y), weights.x);
	n = normalize(mix(n, mix(swung(a,n), swung(b,n), weights.y), weights.x));
	t = normalize(mix(t, mix(swung(a,t), swung(b,t), weights.y), weights.x));
}

// The kurta and both arms are a single mesh. The sleeve turns with
// the upper arm and the rolled cuff takes some of the forearm rotation.
void hold(inout vec3 p, inout vec3 n, inout vec3 t, vec2 sleeve) {
	float r = step(0.,p.x);
	vec3 shoulder = mix(vec3(-.184,1.352,.049),vec3(.168,1.352,.058),r);
	vec3 hinge = mix(vec3(-.253,1.118,.106),vec3(.234,1.119,.120),r);
	float w = anatomy==1 ? 1.0 : sleeve.x;
	float joint_plane = p.z - hinge.z - .71*(p.y-hinge.y);
	float take = anatomy==1 ? smoothstep(-.045,.078,joint_plane) : sleeve.y;
	if (crossed_arms != 0) {
		// Both hands cross the midline in the original resting pose.
		// The high bit identifies the sleeve attached to each hand.
		float data = round(255.*(1.-sleeve.y));
		r = step(128.,data);
		w = sleeve.x;
		take = (data - 128.*r)/127.;
		if (crossed_arms == 1) {
			shoulder = mix(vec3(-.114,.899,.019),vec3(.115,.898,.024),r);
			hinge = mix(vec3(-.106,.714,.070),vec3(.108,.716,.078),r);
		} else {
			shoulder = mix(vec3(-.177,1.396,.062),vec3(.166,1.379,.060),r);
			hinge = mix(vec3(-.175,1.139,.155),vec3(.172,1.112,.130),r);
			if (anatomy == 1) {
				// Tuck the cut end of the forearm inside the open cuff.
				vec3 axis = normalize(mix(vec3(.348,.046,.065),vec3(-.334,.026,.041),r));
				float along = dot(axis, p - hinge);
				p = mix(hinge + axis * along,p,smoothstep(.035,.133,along));
			}
		}
	}
	if (printer!=0) {
		// The taller woman can hold a bundle and reach for the
		// shawl at the same time. Keep the bangles on their wrist.
		r = 0.;
		w = sleeve.x;
		take = sleeve.y;
		shoulder = printer==1 ? vec3(-.169,1.293,.048) : vec3(-.167,1.236,.101);
		hinge = printer==1 ? vec3(-.209,1.049,.094) : vec3(-.213,.976,.135);
		if (printer==1) {
			float packed_arm = round(255.*sleeve.y);
			r = step(128.,packed_arm);
			take = (packed_arm-128.*r)/127.;
			if (r>.5) {
				if (abs(wrist_r.w)>.999999 && abs(arm_r.w)>.999999) { return; }
				shoulder = vec3(.169,1.296,.055);
				hinge = vec3(.162,1.037,.111);
			}
		}
		if (anatomy==1) {
			// The skin under the cuff stops inside its cut edge.
			vec3 arm = normalize(printer==1 ? mix(vec3(.239,.107,.136),vec3(-.251,-.076,.060),r) : vec3(.243,.084,.118));
			float along = dot(arm,p-hinge);
			p = mix(hinge+arm*along,p,smoothstep(.014,.104,along));
		}
	}
	vec4 a = mix(arm_l,arm_r,r);
	vec4 b = mix(wrist_l,wrist_r,r);
	vec3 joint = shoulder+swung(a,hinge-shoulder);
	vec3 tip = mix(shoulder+swung(a,p-shoulder),joint+swung(b,p-hinge),take);
	p = mix(p,tip,w);
	n = normalize(mix(n,mix(swung(a,n),swung(b,n),take),w));
	t = normalize(mix(t,mix(swung(a,t),swung(b,t),take),w));
}

varying vec3 local_face;

void act(inout vec3 p, vec3 q) {
	if (q.z <= -0.036 || abs(q.x) > 0.09 || q.y < -0.135 || q.y > 0.065) {
		return;
	}
	vec3 d = vec3(0.0);
	float x = abs(q.x);
	float e = x - features.x;
	float blink = expression.x;
	float smile = expression.z;
	if (anatomy == 2) {
		// Eye centres, accounting for the asymmetry of the two spheres.
		vec3 about = vec3(sign(q.x)*features.x, 0.0, -0.0063);
		d += turned(q - about, gesture.zw) - (q - about);
		d.z -= 0.0028 * smoothstep(0.4, 1.0, blink);
	} else {
		float soft = smoothstep(-0.036, -0.012, q.z);
		float jaw = smoothstep(0.008, 0.069, -q.y) * (1.0 - smoothstep(0.085, 0.135, -q.y));
		float cheek = 1.0 - smoothstep(0.0, 0.049, length(q.xy * vec2(sign(q.x),1.0) - vec2(0.038,-0.022)));
		float bridge = 1.0 - smoothstep(0.0, 0.023, length(vec2(x, (q.y + 0.019) * 0.55)));
		d.x += q.x * (proportions.x * jaw + proportions.y * cheek);
		d.z += 0.005 * proportions.w * bridge + 0.03 * proportions.y * cheek;
		float rim = (1.0 - smoothstep(0.0065, 0.0155, abs(q.y))) * (1.0 - smoothstep(0.010, 0.016, abs(e)));
		float close = mix(0.052 + max(smile,0.0) * 0.085, 1.0, blink);
		d.y -= (q.y + 0.0013 - e * e * 9.0) * close * rim;
		d.z += 0.0015 * close * rim;
		float brow = (1.0 - smoothstep(0.003, 0.017, abs(q.y - 0.018))) * (1.0 - smoothstep(0.016, 0.024, abs(e)));
		d.y += expression.w * (0.004 - 0.11 * e) * brow;
		float lip = q.y + features.y;
		float lower = 1.0 - smoothstep(-0.0011, 0.0011, lip);
		float edge = 1.0 - smoothstep(0.001,features.x * 0.89,x);
		float mouthing = (expression.y * 0.0046 - 0.0005) * edge * (1.0 - smoothstep(0.026,0.061,-lip));
		d.y -= mouthing * lower;
		float extent = x / features.x;
		float corner = min(1.0, extent * extent * 1.45) * (1.0 - smoothstep(0.78,1.55,extent)) * (1.0 - smoothstep(0.006,0.027,abs(lip)));
		d.y += smile * (0.0054 * corner + 0.0019 * cheek);
		d.x += sign(q.x) * (0.0037 * smile - 0.0008 * expression.y) * corner;
		d.z += 0.0018 * cheek * smile - 0.22 * mouthing * lower;
		d *= soft;
	}
	p += face_basis * d;
}

vec3 head(vec3 p, vec2 by, float angle) {
	p.xy = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * p.xy;
	return turned(p, by);
}


// Packed per figure by Stride. Each leg holds displacements of
// ankle and knee in (forward, up). Cloth shares the body motion.
uniform vec2 ankles;
uniform int drape = 0; // 1 wrap, 2 shawl, 3 cane, 4 loose tunic, 5 shoes
instance uniform vec4 plant_l = vec4(0.);
instance uniform vec4 plant_r = vec4(0.);
instance uniform vec4 pelvis = vec4(0.); // Up, lateral, two ankle angles
instance uniform vec2 staff = vec2(0.);

vec2 shin(vec4 joints, float lower, float upper) {
	vec2 d = mix(joints.xy, joints.zw, lower);
	return mix(d, vec2(0.0, pelvis.x), upper);
}

void walk(inout vec3 p, inout vec3 n) {
	float h = p.y / neck.y;
	float hip = 0.620;
	float calf = clamp((h-0.067)/0.2765, 0.0, 1.0);
	float thigh = clamp((h-0.3435)/0.2765, 0.0, 1.0);
	float s = smoothstep(-0.042,0.042,p.x);
	float f = mix(ankles.x,ankles.y,s);
	float rotate = mix(pelvis.z,pelvis.w,s);
	float up = smoothstep(hip-0.28,1.02,h);
	vec2 l = shin(plant_l,calf,thigh);
	vec2 r = shin(plant_r,calf,thigh);
	vec2 d = mix(l,r,s);
	// Contact through the whole sole during support. Articulate the
	// foot about the ankle when the heel rises and when the toes pass.
	float sole = 1.0-smoothstep(0.060,0.115,h);
	float a = rotate*sole;
	vec2 axis = vec2(f,0.067*neck.y);
	vec2 v = p.zy-axis;
	vec2 toe = mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*v-v;
	d += toe;
	if (anatomy==1 && h>0.231) {
		// On the clothed figures the exposed skin here is the hands.
		d = vec2(0.0,pelvis.x);
	}
	// A shawl falls from the shoulders. The front skims the nearer
	// knee and the back follows a moment later. Neither tail is
	// fastened to an ankle. Keep the loose corners clear of the floor.
	float hem = 1.0-smoothstep(0.12,0.42,h);
	float wind = sin(gait.y-0.8+4.0*h);
	if (drape==2 || drape==1 || drape==4) {
		float zone = smoothstep(-0.115,0.116,p.z-0.033);
		float ahead = max(l.x,r.x);
		float behind = min(l.x,r.x);
		float front = mix(behind,ahead,zone);
		float travel = mix(l.x,r.x,smoothstep(-0.21,0.21,p.x));
		float loose = drape==2 ? 0.73 : 0.4;
		d.x = mix(travel,front,loose);
		d.y = mix(pelvis.x,0.0,1.0-smoothstep(0.02,hip,h));
		d.y += (0.006+0.09*abs(plant_r.x-plant_l.x))*hem;
		if (drape==2) {
			float away = 1.0-smoothstep(0.22,0.68,h);
			float edge = smoothstep(-0.12,0.11,p.z);
			float float_at_front = max(0.0,ahead);
			float lift = 1.0-smoothstep(0.372,0.645,h);
			float back = (0.036*wind-0.061)*away + d.x*0.51;
			d.x = mix(back, float_at_front+(0.044+0.017*wind)*lift, edge);
			d.y += (0.038+0.012*wind)*away;
		} else if (drape==4) {
			d.x *= 0.68;
		}
	} else if (drape==3) {
		float hand = clamp(p.y/0.94,0.0,1.0);
		d = mix(staff,vec2(0.0,pelvis.x),hand);
		p.x -= (1.0-hand)*0.173*gait.x;
	}
	// Upper body counter-rotates, weight passes over the supporting foot.
	float yaw = -0.064*cos(gait.y-0.31)*up;
	vec3 shift = vec3(pelvis.y*smoothstep(0.075,hip,h)-p.z*yaw, d.y, d.x+0.033*up+p.x*yaw);
	p += shift*gait.x;
	vec4 limb = mix(plant_l,plant_r,s);
	float tilt = mix(limb.z-limb.x,-limb.z,smoothstep(0.301,0.394,h));
	tilt *= 3.0/neck.y*(1.0-smoothstep(0.55,hip,h))*(1.0-sole);
	if (drape!=0) { tilt *= 0.33; }
	tilt = (tilt-a)*gait.x;
	n = normalize(vec3(n.x,n.y+n.z*tilt,n.z-n.y*tilt));
}

void vertex() {
	if (drape==2) {
		// These models were dressed at rest, with a corner on the ground.
		VERTEX.y += 0.086*(1.0-smoothstep(-0.048,0.343,VERTEX.y));
	}
	low = VERTEX.y;
	dye = vec3(1.0) + INSTANCE_CUSTOM.rgb * dyed;
	if (weave == 1) {
		dye *= OUTPUT_IS_SRGB ? dye_body : pow(dye_body, vec3(2.2));
	} else if (weave == 2) {
		dye *= OUTPUT_IS_SRGB ? dye_trim : pow(dye_trim, vec3(2.2));
	}
	local_face = vec3(0.0, -1.0, 0.0);
	if (anatomy > 0 && VERTEX.y > neck.y - 0.08) {
		local_face = transpose(face_basis) * (VERTEX - eye_mid);
		act(VERTEX, local_face);
	}
	float t = TIME * pace + INSTANCE_CUSTOM.a * 40.0;
	// Small slow turns of a listening head, never the same twice.
	vec2 by = vec2(sin(t * 0.31) + 0.6 * sin(t * 0.83 + 1.3), 0.7 * sin(t * 0.47 + 0.6) + 0.35 * sin(t * 1.7)) * vec2(0.030, 0.016) * UV2.x;
	by += look.xy * UV2.x;
	// A suppressed laugh lifts the shoulders and tucks the chin.
	if (gait.z > 0.0) {
		float upper = smoothstep(neck.y * 0.58, neck.y, VERTEX.y);
		by.y += 0.115 * gait.z * UV2.x;
		VERTEX.z += 0.033 * gait.z * upper;
		VERTEX.y += 0.018 * gait.z * upper * (1.0 - UV2.x);
	}
	float angle = gesture.x * UV2.x;
	VERTEX = neck + head(VERTEX - neck, by, angle);
	float hip = neck.y * 0.62;
	float incline = gesture.y * smoothstep(hip - 0.08, hip + 0.15, VERTEX.y);
	VERTEX.y -= VERTEX.z * incline;
	VERTEX.z += (VERTEX.y - hip) * incline;
	by.y += incline;
	NORMAL = head(NORMAL, by, angle);
	TANGENT = head(TANGENT, by, angle);
	VERTEX += (NORMAL * 0.0030 + vec3(0.0, 0.0018, 0.0)) * (0.5 + 0.5 * sin(t * 1.55)) * UV2.y;
	bool helping = printer==1 && (abs(wrist_r.w)<.999999 || abs(arm_r.w)<.999999);
	bool working = printer!=0 && (abs(wrist_l.w)<.999999 || helping);
	if (working) {
		// The original occlusion was measured inside the shawl.
		// The arm and bangles see open sky as it slips back.
		float open = smoothstep(.014,.24,length(wrist_l.xyz));
		float lit_sleeve = (printer==1 && !helping && COLOR.a<.5) ? 0. : 1.-COLOR.b;
		float outwards = max(lit_sleeve,
				(1.-smoothstep(-.09,.093,VERTEX.x))*smoothstep(.00,.22,VERTEX.z)*.56);
		COLOR.g = mix(COLOR.g,max(.72,COLOR.g),outwards*open);
	}
	// Mother frees both forearms. The printers and Bimla can still move
	// either end separately, even though Bimla shares the same mesh.
	bool carrying = gait.w < 0.0;
	if ((working || carrying) && drape == 2) {
		float y = VERTEX.y + (printer == 1 ? 0.0 : 0.07);
		bool second = (helping || carrying) && UV.x > 0.0;
		float side = second ? 1.0 : -1.0;
		vec4 arm = second ? arm_r : arm_l;
		vec4 wrist = second ? wrist_r : wrist_l;
		vec3 shoulder_at = second ? vec3(.169,1.296,.055) : vec3(-.169,1.293,.048);
		vec3 bent = second ? vec3(.162,1.037,.111) : vec3(-.209,1.049,.094);
		vec3 elbow = shoulder_at + swung(arm,bent-shoulder_at);
		float raise = printer==1 ? smoothstep(1.063,1.284,elbow.y) : 0.;
		float at_head = smoothstep(1.128+.171*raise,1.371+.071*raise,y);
		float unpinned = (1.-at_head)*smoothstep(.093,.26,side*UV.x);
		float trim = 1.-smoothstep(.23,.536,UV.y);
		float ripple = .008*sin(133.*UV.y+9.*y)+.006*cos(72.*UV.y-4.*y);
		if (carrying) {
			// Follow the two elbows independently. Below the waist the
			// ends turn forwards again and the embroidered corners drop.
			float low_end = 1.-smoothstep(.66,.969,y);
			float hem = 1.-smoothstep(.325,.716,UV.y);
			float amount = unpinned * mix(trim,hem,low_end) * smoothstep(.074,.42,y);
			float outside = clamp(abs(elbow.x)+.107,.302,.435);
			float upper = smoothstep(elbow.y-.028,1.350,y);
			float radius = mix(.367,mix(outside,.332,upper),smoothstep(.52,elbow.y,y));
			float arc = mix(1.08+3.66*UV.y,(second ? .456 : .556)+1.62*UV.y,low_end);
			vec2 edge = vec2(side*sin(arc)*(radius+ripple),.076+cos(arc)*(.253+ripple));
			// Swing the cloth clear of the kurta on the way out and back.
			float opening = smoothstep(.0,.58,-gait.w);
			vec2 move = (edge-VERTEX.xz)*amount;
			VERTEX.xz += move*opening + side*vec2(-move.y,move.x)*1.76*opening*(1.-opening);
			VERTEX.y -= .176*opening*amount*smoothstep(.68,1.15,side*UV.x)*(1.-smoothstep(.0,.47,UV.y));
		} else {
			float slip = printer==1 ? smoothstep(.004,.09,max(length(arm.xyz),length(wrist.xyz))) : smoothstep(.01,.28,length(wrist.xyz));
			float a = 1.12+UV.y*3.84;
			float lift = 1.-smoothstep(.011,.27,abs(y-elbow.y));
			float room = printer==1 ? clamp(abs(elbow.x)-.208,0.,.1)*lift : 0.;
			vec2 around = vec2(side*sin(a)*(.364+ripple+room),.078+cos(a)*(.267+ripple));
			float shoulder = smoothstep(1.12,1.215,y)*(1.-smoothstep(1.251,1.366,y));
			around += vec2(side*.04,.021)*shoulder;
			VERTEX.xz = mix(VERTEX.xz,around,unpinned*slip*trim*smoothstep(.41,.887,y));
		}
	}
	if (seated_child && COLOR.b < .999 && length(arm_r.xyz) > .0001) {
		offered(VERTEX, NORMAL, TANGENT, 1. - COLOR.ba);
		COLOR.g = mix(COLOR.g, max(.74, COLOR.g), (1. - COLOR.b) * smoothstep(.0, .35, length(arm_r.xyz)));
	}
	bool lifting = crossed_arms == 2 && (abs(wrist_l.w) < .999999 || abs(wrist_r.w) < .999999);
	if (lifting && COLOR.b < .999) {
		float light = smoothstep(.01,.26,length(wrist_l.xyz));
		COLOR.g = mix(COLOR.g, max(.74, COLOR.g), (1. - COLOR.b) * light);
	}
	if ((reading && abs(VERTEX.x)>.117 && VERTEX.y>.95 && VERTEX.y<1.418) || ((crossed_arms == 1 || lifting || working) && COLOR.b<.999)) {
		hold(VERTEX,NORMAL,TANGENT,1.-COLOR.ba);
	}
	vec3 rest = VERTEX;
	if (gait.x > 0.001) {
		walk(VERTEX, NORMAL);
	}
	// One rigid rotation above the collar. No new weights across the face. The stick stays on the ground.
	if (drape != 3 && dot(look.zw, look.zw) > 0.0) {
		vec3 upright = VERTEX;
		vec3 waist = vec3(0.0, neck.y * 0.58, 0.0);
		vec2 lean = look.zw * smoothstep(waist.y, neck.y * 0.87, low);
		VERTEX = waist + turned(VERTEX - waist, lean);
		NORMAL = turned(NORMAL, lean);
		TANGENT = turned(TANGENT, lean);
		// Ease the reach away at the wrists, so that the hand keeps hold of it as Grandfather leans.
		if (gait.w > 0.5) {
			float wrist = smoothstep(0.28, 0.39, rest.z) * smoothstep(0.68, 0.79, low);
			// Keep the seated beard, which reaches 0.925 m, free of this weight.
			float end = gait.w < 1.5 ? 0.924 : 1.05;
			wrist *= 1.0 - smoothstep(end - 0.05, end, low);
			VERTEX = mix(VERTEX, upright, wrist);
		}
	}
}

// The cloth is already mapped in metres. A pair of running stitches
// frames small stepped lozenges along its edge, folded with the scarf.
float stitches(vec2 cloth) {
	float width = max(fwidth(cloth.y), fwidth(cloth.x));
	float fine = 1.0 - smoothstep(0.0015,0.007,width);
	vec2 uv = vec2(cloth.x, min(cloth.y, 1.02 - cloth.y));
	vec2 p = vec2(fract(uv.x / 0.042 + 0.5) - 0.5, (uv.y - 0.026) / 0.042);
	float aa = clamp(width / 0.042,0.021,0.15);
	vec2 q = abs(p);
	float diamond = q.x + q.y;
	float border = 1.0 - smoothstep(0.036,0.036 + aa,abs(diamond - 0.265));
	float grain = 1.0 - smoothstep(0.052,0.052 + aa,max(q.x,q.y));
	float guard = (1.0 - smoothstep(0.019,0.019 + aa,abs(q.y - 0.398))) * step(0.16,fract(p.x * 6.0));
	float chain = 1.0 - smoothstep(0.064,0.064 + aa,abs(q.x - 0.5) + q.y);
	if (thread.a < 0.60) {
		// Alternating flower and seed on the narrow border.
		vec2 petal = abs(q - vec2(0.147));
		border = 1.0 - smoothstep(0.088,0.088 + aa,petal.x + petal.y);
		chain = 1.0 - smoothstep(0.021,0.021 + aa,abs(q.x - 0.5) + abs(q.y - 0.113));
	} else if (thread.b > 0.50) {
		// Two sets of open chevrons on the blue.
		border = 1.0 - smoothstep(0.033,0.033 + aa,abs(q.y - 0.14 - 0.12 * (2.0 * q.x - 0.5)));
		chain = 1.0 - smoothstep(0.066,0.066 + aa,abs(q.x - 0.5) + q.y);
	}
	return fine * max(max(border,guard),max(grain,chain));
}

#include "res://shaders/lane_light.gdshaderinc"

void fragment() {
	vec3 c = texture(albedo_tex, UV / tile).rgb * tint.rgb * dye * COLOR.r;
	if (drape == 5) {
		// Cord, lining and sole share a surface with the upper.
		c = OUTPUT_IS_SRGB ? COLOR.rgb : pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	} else if (seam && thread.r > 0.0) {
		vec3 floss = OUTPUT_IS_SRGB ? thread.rgb : pow(thread.rgb, vec3(2.2));
		c = mix(c, floss * COLOR.r, 0.85 * stitches(UV));
	} else if (anatomy == 3) {
		c *= OUTPUT_IS_SRGB ? thread.a : pow(thread.a,2.2);
	}
	c = mix(c, vec3(0.45, 0.33, 0.21) * (0.5 + 0.5 * COLOR.r), dust * smoothstep(0.42, 0.02, low));
	// Deep folds are lit by the earth and walls around, so they turn warm rather than grey.
	ALBEDO = drape == 5 ? c : c * mix(vec3(0.62, 0.49, 0.38), vec3(1.0), smoothstep(0.0, 0.9, COLOR.g));
	if (anatomy == 1) {
		float part = smoothstep(0.048,0.072,local_face.y) * (1.0 - smoothstep(0.004,0.014,abs(local_face.x)));
		ALBEDO *= mix(1.0, thread.a, part);
		float x = abs(local_face.x);
		float cheek = 1.0 - smoothstep(0.001,0.028,length(vec2(x - 0.041, local_face.y + 0.022)));
		float e = (x - features.x) / 0.019;
		float brow = (1.0 - smoothstep(0.6,1.12,abs(e))) * (1.0 - smoothstep(0.0004,0.0033,abs(local_face.y - 0.018 + 0.005 * e * e)));
		float light = smoothstep(-0.026,0.005,local_face.z) * (1.0 - smoothstep(0.07,0.12,abs(local_face.y)));
		ALBEDO *= proportions.z * mix(vec3(1.0),vec3(1.055,0.966,0.965),light * cheek) * (1.0 - light * brow * 0.55);
		float lash = (1.0 - smoothstep(0.49,0.79,abs(e))) * (1.0 - smoothstep(0.002,0.009,abs(local_face.y - 0.0045 + 0.0078 * e * e)));
		ALBEDO *= 1.0 - 0.62 * light * lash;
		// Soft, warm light from the ground reaches the lower planes of a face
		// in the shade. Keep the brows, hair and the moonlit scenes intact.
		vec3 world_normal = mat3(INV_VIEW_MATRIX) * NORMAL;
		float bounce = (0.72 - 0.27 * world_normal.y) * daylight * light;
		EMISSION = ALBEDO * (vec3(light * 0.10) + vec3(.15, .094, .057) * bounce);
	} else if (anatomy == 2) {
		vec2 s = local_face.xy - vec2(sign(local_face.x) * features.x,0.0);
		float catchlight = 1.0 - smoothstep(0.00052,0.00180 + 0.0009 * daylight,length(s - vec2(-0.0026,0.0023)));
		EMISSION = vec3(0.82,0.75,0.59) * catchlight * (1.0 - expression.x);
	}
	AO = drape == 5 ? 0.87 : COLOR.g;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = texture(normal_tex, UV / tile).xyz;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = roughness;
	SPECULAR = shine;
	BACKLIGHT = c * glow_through * COLOR.g;
	LANE_LIGHT_ON_RELIEF;
}
