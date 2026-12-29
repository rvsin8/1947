extends RefCounted
## Fitted to the local coordinates of each sculpt, in metres. Centre
## between the eyes, right and forward unit vectors, half the eye
## separation and the line between the lips below them.
const LANDMARKS := {
	"aunt":[Vector3(-0.002750,1.371915,0.290019),Vector3(0.998630,0.048860,0.018756),Vector3(-0.004305,-0.280472,0.959853),0.028105,0.05760],
	"carter":[Vector3(0.012482,1.089369,0.419952),Vector3(0.987689,0.075839,-0.136820),Vector3(0.150295,-0.217458,0.964429),0.029763,0.06560],
	"elder":[Vector3(0.000000,1.116018,0.341099),Vector3(1.000000,0.000002,0.000000),Vector3(0.000001,-0.362579,0.931953),0.029260,0.06600],
	"elder_up":[Vector3(0.000000,1.463284,0.388934),Vector3(1.000000,-0.000002,0.000000),Vector3(-0.000001,-0.346259,0.938139),0.029260,0.06600],
	"father":[Vector3(0.002585,1.535466,0.223644),Vector3(0.995538,0.062089,-0.071056),Vector3(0.091284,-0.442982,0.891871),0.029762,0.06560],
	"girl":[Vector3(-0.003077,0.550710,0.176395),Vector3(0.997564,0.069661,0.003651),Vector3(-0.011919,0.118648,0.992865),0.025441,0.04990],
	"girl_up":[Vector3(-0.005993,1.037333,0.102824),Vector3(0.990128,-0.080087,0.115030),Vector3(-0.112759,0.032343,0.993096),0.025441,0.04990],
	"keeper":[Vector3(0.000000,1.533923,0.280782),Vector3(1.000000,0.000000,0.000000),Vector3(0.000000,-0.204090,0.978952),0.029400,0.06560],
	"lampman":[Vector3(0.033804,1.596205,0.165421),Vector3(0.994830,-0.039711,-0.093473),Vector3(0.081110,-0.243212,0.966576),0.029443,0.06560],
	"mother":[Vector3(0.007597,1.451230,0.173859),Vector3(0.988533,-0.097952,0.114928),Vector3(-0.140711,-0.321300,0.936465),0.027587,0.05840],
	"reader":[Vector3(-0.010000,1.488379,0.224945),Vector3(1.000000,0.000000,0.000000),Vector3(0.000000,-0.633326,0.773885),0.029204,0.06560],
}


## Each per-material frame is shared by a figure's instances. The live
## values (dye, glance, mouth, shoulders) belong to one person at a time.
static func fit(m: ShaderMaterial, asset: String, fabric: String, colour: Color) -> void:
	if not LANDMARKS.has(asset):
		return
	var marks: Array = LANDMARKS[asset]
	if fabric in ["skin","hair","eye"]:
		var right: Vector3 = marks[1]
		var front: Vector3 = marks[2]
		m.set_shader_parameter("face_basis",Basis(right,front.cross(right),front))
		m.set_shader_parameter("eye_mid",marks[0])
		m.set_shader_parameter("features",Vector2(marks[3],marks[4]))
		m.set_shader_parameter("anatomy",1 if fabric=="skin" else (2 if fabric=="eye" else 3))
	elif fabric in ["muslin","turban","cotton","check","dots","sprig"]:
		var trim := (fabric=="muslin" and colour.g<0.52) or fabric=="check"
		m.set_shader_parameter("weave",2 if trim else 1)
		m.set_shader_parameter("seam",fabric=="muslin")


static func resting(asset: String) -> Vector2:
	if not LANDMARKS.has(asset):
		return Vector2.ZERO
	var n: Vector3 = LANDMARKS[asset][2]
	return Vector2(atan2(n.x,n.z),-asin(n.y))


## Palette, edge of the shawl or check, jaw and cheek proportions,
## warmth, nose bridge. The same woman wears the same colours all day.
const WARDROBE := {
	"Devki":[Vector3(.98,.56,.486),Vector3(.99,.56,1.318),Vector4(.042,.026,.942,-.43)],
	"Bimla":[Vector3(.642,.548,.88),Vector3(.982,.499,1.136),Vector4(.026,-.02,.98,-.37)],
	"Farida":[Vector3(.49,.52,.327),Vector3(.48,1.43,.27),Vector4(-.043,-.019,1.03,.55)],
	"Shanti":[Vector3(.78,.30,.26),Vector3(1.19,1.32,.69),Vector4(.06,.041,.86,-.44)],
	"Naseem":[Vector3(0.40,0.69,0.67),Vector3(1.26,1.08,0.84),Vector4(0.052,-0.03,0.99,-0.15)],
	"Leela":[Vector3(0.90,0.69,0.36),Vector3(2.28,0.53,0.37),Vector4(-0.052,0.046,1.07,0.91)],
	"Masi":[Vector3(0.44,0.56,0.71),Vector3(2.4,1.24,0.71),Vector4(0.022,0.08,0.88,-0.86)],
	"Sakina":[Vector3(0.41,0.62,0.92),Vector3(0.51,1.61,2.84),Vector4(0.058,0.068,0.94,-0.61)],
	"Baldev":[Vector3(0.63,0.52,0.33),Vector3(0.69,1.06,0.86),Vector4(-0.06,-0.03,0.87,0.85)],
	"Bashir":[Vector3(0.61,0.81,0.79),Vector3(0.89,1.47,1.42),Vector4(-0.038,0.042,1.02,0.74)],
	"Runner":[Vector3(0.68,0.80,0.92),Vector3(1.27,0.79,0.76),Vector4(-0.026,-0.049,1.08,-0.63)],
	"Neighbour":[Vector3(0.86,0.86,0.70),Vector3(0.58,1.1,0.63),Vector4(-0.036,0.058,0.92,0.35)],
	"Noor":[Vector3(1.61,.85,.55),Vector3(1.39,.75,.43),Vector4(-.041,-.068,.94,.66)],
	"Little sister":[Vector3(0.86,0.99,1.16),Vector3(1.1,0.95,1.0),Vector4(0.015,0.039,1.0,0.0)],
}


## Each scarf has a different sewn border. Pigments are given as seen
## in daylight. The last number modulates the silver of the hair.
const EDGES := {
	"Devki":Vector4(.823,.62,.163,.81),
	"Bimla":Vector4(.832,.665,.194,.56),
	"Farida":Vector4(.85,.71,.42,.41),
	"Shanti":Vector4(.60,.83,.88,.77),
	"Noor":Vector4(.88,.39,.145,.16),
	"Mother":Vector4(0.97,0.65,0.21,1.0),
	"Sakina":Vector4(0.79,0.89,0.80,0.87),
	"Naseem":Vector4(0.89,0.65,0.28,0.54),
	"Leela":Vector4(0.99,0.82,0.52,0.29),
	"Masi":Vector4(0.95,0.64,0.23,0.40),
	"Neighbour":Vector4(0.17,0.38,0.28,0.85),
}


## A change in the face usually precedes a word. Four axes are the
## corners of the mouth, lift at the brow, head cant and inclination.
const DIRECTION := {
	"play":Vector4(0.88,0.28,-0.111,0.021),
	"tease":Vector4(0.62,0.58,0.155,0.015),
	"ask":Vector4(0.03,0.71,-0.076,0.021),
	"insist":Vector4(-0.14,-0.72,0.048,0.049),
	"confide":Vector4(-0.28,0.23,-0.085,0.078),
	"remember":Vector4(0.23,0.12,0.067,-0.032),
	"ache":Vector4(-0.56,0.48,0.112,-0.012),
	"still":Vector4(0.0,-0.16,-0.016,0.012),
	"welcome":Vector4(0.81,0.39,0.1,0.045),
}
const NOTES := {
	"You've brought that awful shawl.":"tease",
	"Put it on then.":"play",
	"Next time you arrange it for us.":"tease",
	"Keep it a minute, then.":"welcome",
	"I went back to the pump. I thought you might be thirsty.":"ache",
	"What Leela wrote on this scrap. I kept looking at it all the way up the lane.":"confide",
	"It's under here. Feel.":"welcome",
	"You've got taller. You couldn't reach it before.":"remember",
	"You can let go of my sleeve. I'm taking my shoes off.":"remember",
	"Right. You hold this arm.":"welcome",
	"I got to your side of the bed.":"confide",
	"The side by the wall. I kept thinking you'd push me over.":"ache",
	"Didn't you hear me?":"ask",
	"See? I knew it was you.":"welcome",
	"That's not how we did it.":"insist",
	"Do it the new way, then. I'll learn.":"tease",
	"Is there a place where an old man can put his feet?":"tease",
	"Put them on my lap.":"welcome",
	"Your father asks every cart that comes in.":"ache",
	"Could you hold a hank for me? About so far apart.":"ask",
	"Good. You haven't told me either.":"tease",
	"For a week the sparrows had yellow feet.":"play",
	"There's a man in Lahore who knows my colours. I'll be asking him for work.":"remember",
	"I put mine round her.":"ache",
	"Then why ask me?":"insist",
	"Smaller.":"play",
	"Billo, come here!":"play",
	"That's where his bed is.":"play",
	"Once more, Billo.":"play",
	"You were supposed to watch the stone.":"play",
	"I did. I'm the shopkeeper. You're Billo. We've got three cups.":"tease",
	"Shh. The first customer pays for everybody.":"confide",
	"Put it in my account.":"tease",
	"You haven't got an account.":"insist",
	"Then I owe you a ride on my shoulders. All the way to the shop.":"play",
	"And back.":"tease",
	"I left my purse in my other shirt.":"play",
	"You've only got one shirt.":"tease",
	"Who put salt in mine?":"tease",
	"I know a better ending.":"play",
	"Now even if it's dark I'll know it's you.":"welcome",
	"She'll know.":"ache",
	"Thank you. I was beginning to think I could drink through my eyes.":"tease",
	"Lahore. Do you know it?":"remember",
	"Take our line off. My uncle's still in there.":"confide",
	"Who's this? Which community?":"insist",
	"My brother didn't come back. I've got his children inside.":"ache",
	"No. My name goes far enough as it is.":"still",
	"Behind the washing, quick. I'll speak to them.":"insist",
	"I can't.":"ache",
	"Billo! Have you forgotten how to get in?":"tease",
	"That's somebody else's knock. Ours goes like this.":"insist",
	"Only if you never forget mine again.":"play",
	"Even with my eyes shut.":"welcome",
	"Mother owes us the story of her plait.":"remember",
	"Your aunt cut it. I paid her a whole mango.":"play",
	"That's a much better ending.":"tease",
	"Till you tell me to let go.":"remember",
	"You don't get off that easily.":"tease",
	"What do I put down for Grandfather?":"still",
	"Do I cross it out?":"ache",
	"You left out Kaur.":"insist",
	"That was my idea.":"play",
	"I'll save you a whole page.":"welcome",
	"Is the shop open?":"confide",
}


var expression := Vector4.ZERO
var gesture := Vector4.ZERO
## A reaction at the neck, and the glance that precedes it. Both rigs
## use the same score. Neither changes the story's direction of sight.
var inclination := Vector2.ZERO
var glance := Vector2.ZERO
var note := ""
var _look := Vector4.ZERO
var _breath := 0.0
var _next := 0.0
var _beat := 0.0
var _duration := 0.0
var _silent := false
var _time := 0.0
var _pause := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _side := 1.0
var _dart := Vector2.ZERO
var _hold := 0.0
var _attention := RandomNumberGenerator.new()
var _down_at := -1.0
var _shop := 0.0


func for_role(who: String) -> void:
	_rng.seed = hash(who)
	_breath = _rng.randf_range(0.0, TAU)
	_next = _rng.randf_range(1.2, 4.5)
	_attention.seed = hash("eyes/" + who)
	_side = -1.0 if _attention.randf() < 0.5 else 1.0
	_hold = 0.0


func dress(part: MeshInstance3D, who: String) -> void:
	if EDGES.has(who):
		part.set_instance_shader_parameter(&"thread", EDGES[who])
	if WARDROBE.has(who):
		var dress_for: Array = WARDROBE[who]
		part.set_instance_shader_parameter(&"dye_body", dress_for[0])
		part.set_instance_shader_parameter(&"dye_trim", dress_for[1])
		part.set_instance_shader_parameter(&"proportions", dress_for[2])


## Caption timing sets the length of a gesture, with short holds at
## punctuation. These motions do not claim to match a recorded voice.
func say(words: String, seconds: float, playing := false) -> void:
	_silent = false
	# Sister gives away the trick with her eyes. Grandfather waits
	# until the second sentence to admit he has seen their feet.
	_down_at = -1.0
	_shop = 0.0
	match words:
		"When I go down low, nobody sees me. Try it.":
			_down_at = 0.10
		"Look. When I go down low, nobody sees me.":
			_down_at = 0.23
		"I’ve no idea. Somebody’s left two pairs of feet here.":
			_down_at = 0.46
		"I did. I'm the shopkeeper. You're Billo. We've got three cups.":
			_shop = 1.0
		"Is the shop open?":
			_shop = 0.56
	note = NOTES.get(words, "")
	if note.is_empty():
		if words.ends_with("?"):
			note = "ask"
		elif playing:
			note = "play"
		elif words.ends_with("!"):
			note = "insist"
		elif words.contains("…") or words.contains("—"):
			note = "confide"
		else:
			note = "still"
	_duration = seconds
	_time = 0.0
	_pause.clear()
	for i in words.length() - 1:
		if words[i] in [".","?","!",",","…","—"]:
			_pause.append(0.17 + (seconds - 0.46) * (i + 1.0) / words.length())


## Listeners have an expression and a direction of attention of their
## own. A silent cue cannot move their lips or carry into the next line.
func listen(feeling: String, seconds: float) -> void:
	if not DIRECTION.has(feeling):
		return
	note = feeling
	_duration = seconds
	_time = 0.0
	_silent = true
	_pause.clear()


func release() -> void:
	_time = _duration


## Fit a single physical response inside a line, even on a short reply.
## The listener takes a moment to understand before moving. In a painful
## recognition the eyes drop first and find the other face again before
## the chin comes up. A welcome gets a small answering nod instead.
func _respond(delta: float, active: bool) -> void:
	var head := Vector2.ZERO
	var eyes := Vector2.ZERO
	if active:
		var t := _time / minf(_duration, 2.45) - (0.06 if _silent else 0.0)
		var first := smoothstep(0.055, 0.125, t) * (1.0 - smoothstep(0.38, 0.49, t))
		var follow := smoothstep(0.12, 0.32, t) * (1.0 - smoothstep(0.48, 0.78, t))
		match note:
			"ache", "confide":
				var depth := 1.0 if note == "ache" else 0.58
				eyes = Vector2(0.075 * _side, 0.16) * first * depth
				head = Vector2(0.063 * _side, 0.135) * follow * depth
			"remember":
				eyes = Vector2(0.16 * _side, -0.06) * first
				head = Vector2(0.094 * _side, -0.048) * follow
			"welcome", "play":
				var dip := smoothstep(0.1, 0.23, t) * (1.0 - smoothstep(0.23, 0.41, t))
				head.y = 0.086 * dip - 0.036 * follow
			"ask", "tease":
				head = Vector2(-0.047 * _side, -0.073) * follow
			"insist":
				head.y = 0.076 * follow
		if not _silent and _down_at >= 0.0:
			var beat := _time / _duration - _down_at
			eyes = Vector2.DOWN * 0.19 * smoothstep(0.0, 0.04, beat) * (1.0 - smoothstep(0.23, 0.3, beat))
			head = Vector2.DOWN * 0.165 * smoothstep(0.04, 0.15, beat) * (1.0 - smoothstep(0.30, 0.44, beat))
		elif not _silent and _shop > 0.0:
			# The same chin lift when she asks to play again, smaller now.
			head = Vector2(-0.072, -0.092) * _shop * follow
	inclination = inclination.lerp(head, 1.0 - exp(-delta * 12.0))
	glance = glance.lerp(eyes, 1.0 - exp(-delta * 26.0))


func advance(delta: float) -> void:
	_breath += delta
	_next -= delta
	# Two different rates distinguish the lid falling from the recovery.
	if _next < -0.21:
		_next = _rng.randf_range(2.3, 5.6)
	var lid := smoothstep(0.0,0.064,-_next) * (1.0 - smoothstep(0.09,0.205,-_next))
	_time += delta
	var active := _time < _duration
	_respond(delta, active)
	# The upper lid follows as the gaze falls. A real blink still closes it.
	lid = maxf(lid, 1.28 * glance.y)
	var speaking := active and not _silent
	var want: Vector4 = DIRECTION[note] if active else Vector4.ZERO
	_look = _look.lerp(want, 1.0 - exp(-delta * (7.2 if speaking else (3.6 if active else 2.2))))
	var lips := 0.0
	var nod := 0.0
	if speaking:
		var weight := smoothstep(0.1,0.26,_time) * smoothstep(0.23,0.52,_duration - _time)
		# An intake at a phrase break, with the head coming to rest on
		# the last words. Avoid a mechanical nod on every other syllable.
		for t in _pause:
			weight *= smoothstep(0.06,0.16,absf(t - _time))
			nod -= 0.013 * (1.0 - smoothstep(0.0, 0.21, absf(t - _time)))
		_beat += delta * (20.2 + 4.7 * sin(7.8 * _time + _breath))
		lips = (0.54 + 0.40 * sin(_beat)) * (0.81 + 0.19 * sin(_time * 10.5)) * weight
		nod += 0.016 * (1.0 - smoothstep(0.0, 0.33, absf(_duration - _time - 0.36)))
		nod = clampf(nod, -0.019, 0.016) * smoothstep(0.0, 0.18, _time)
	# Hold a fixation between small saccades. This clock is independent
	# of blinking, so looking away never reschedules the next blink.
	_hold -= delta
	if _hold <= 0.0:
		_hold = _attention.randf_range(0.55, 2.35)
		_dart = Vector2(_attention.randf_range(-0.047, 0.047), _attention.randf_range(-0.022, 0.022))
	expression = Vector4(lid, lips, _look.x, _look.y)
	gesture = Vector4(_look.z + 0.012 * sin(_breath), _look.w + nod, _dart.x, _dart.y)
