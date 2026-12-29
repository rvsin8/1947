extends Node3D
## Single sounds at a place: feet, knocks, doors, coins, and people talking too low to be understood.
## All of it is worked out when the game starts, on a thread of its own; there are no recordings, and
## the voices have no words in any language. Until a sound is ready it is simply not heard.
## A browser has no such thread: there they are ready-made, from the same recipe (tools/web_copy.gd).

const RATE := 22050
const READY_MADE := "res://assets/sounds/%s.res"
const IDS: Array[String] = ["step_1", "step_2", "step_3", "step_4", "knock", "knock_low", "door", "gate", "bar", "shutter", "coins",
		"cloth", "puff", "low", "high", "stroke", "handbell", "whistle", "chuff", "hiss", "cup", "pump", "pencil", "paper", "tea", "thread", "kara", "rung", "flex", "tin", "twang", "wire", "block_red", "block_blue", "step_span", "step_paving",
		"mill_push", "mill_pull", "mill_squeak", "little_squeak", "cup_nail", "cup_spoon", "cup_full"]
const VOICES := {
	"noor":["wire",1.12], "dyer":["low",0.953], "naseem":["high",0.86], "seller":["low",1.03],
	"devki":["high",.87], "bimla":["high",1.09],
	"shanti":["high",.895], "farida":["high",1.02],
	"leela":["high",0.92], "sakina":["high",1.08], "baldev":["low",0.89], "runner":["low",1.21], "aunty":["high",0.94],
	"grandfather": ["low", 0.80], "father": ["low", 1.0], "keeper": ["low", 0.92], "lampman": ["low", 1.08],
	"carter": ["low", 0.96], "reader": ["low", 1.04], "mother": ["high", 1.0], "neighbour": ["high", 0.90], "sister": ["high", 1.17],
	"woman": ["high", 0.94], "teaman": ["low", 1.14], "driver": ["low", 0.86], "porter": ["low", 1.02],
}

# Keep the short transients separate. The two parts of a knock, the
# whistle and the last train wheel can all be sounding at the same time.
const VOICE_LIMIT := {"step": 3, "train": 6, "signal": 5, "near": 8, "lane": 8}
var _live := {}
var streams: Dictionary = {}
## For tests: what has been played, newest last.
var played: Array[String] = []

# A thread of its own: the shared ones are needed for the physics.
var _maker: Thread
var _made: Dictionary = {}
var _mouths: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	if not OS.has_feature("web") and not OS.has_feature("movie"):
		get_tree().process_frame.connect(_sync_mixer)


func _ready() -> void:
	_rng.seed = 1947
	if ResourceLoader.exists(READY_MADE % "low"):
		for id in IDS:
			streams[id] = load(READY_MADE % id)
		set_process(false)
		return
	_maker = Thread.new()
	_maker.start(_make_all, Thread.PRIORITY_LOW)


## Godot 4.8 retires old spatial bus details after one more frame.
## Even a slow frame can overtake a preempted mixer. Let an in-flight
## mix finish before each cleanup, including while paused. Keep the
## lock empty and release it before doing any work on the scene tree.
func _sync_mixer() -> void:
	AudioServer.lock()
	AudioServer.unlock()


func _exit_tree() -> void:
	if get_tree().process_frame.is_connected(_sync_mixer):
		get_tree().process_frame.disconnect(_sync_mixer)
		# The child players have left the tree. No further frame is guaranteed.
		_sync_mixer()
	if _maker != null:
		_maker.wait_to_finish()
		_maker = null


func _process(_delta: float) -> void:
	if _maker != null and not _maker.is_alive():
		_maker.wait_to_finish()
		_maker = null
		for id: String in _made:
			streams[id] = _stream(_made[id])
		_made.clear()
		set_process(false)


func is_ready() -> bool:
	return not streams.is_empty()


## Preserve the most recent gesture within each group, even if
## wall-time playback falls far behind the action. In ordinary play
## a short sound finishes and frees itself before this limit is reached.
static func group_for(id: String, local: bool) -> String:
	if id.begins_with("step_"):
		return "step"
	if id in ["chuff", "hiss"]:
		return "train"
	if id in ["whistle","handbell","knock","knock_low","stroke"] or id.begins_with("cup_"):
		return "signal"
	return "near" if local else "lane"


func _admit(p: Node, id: String, local: bool) -> void:
	var key := group_for(id, local)
	var voices: Array = _live.get(key, [])
	for n in range(voices.size()-1, -1, -1):
		if not is_instance_valid(voices[n]) or (voices[n] as Node).is_queued_for_deletion():
			voices.remove_at(n)
	if voices.size() >= int(VOICE_LIMIT[key]):
		var old: Node = voices.pop_front()
		old.stop()
		old.queue_free()
	voices.append(p)
	_live[key] = voices
	p.finished.connect(p.queue_free)
	add_child(p)


## Plays a sound at a place, or in the child's own hands if no place is given. `far` is how far off
## it can still be heard, in metres.
func play(id: String, at: Variant = null, louder := 0.0, far := 32.0) -> void:
	played.append(id)
	if played.size() > 40:
		played.pop_front()
	if not streams.has(id):
		return
	var pitch := _rng.randf_range(0.94, 1.06)
	if id=="mill_squeak" or id.begins_with("cup_"):
		pitch = lerpf(1.,pitch,.16)
	if at is Vector3:
		var p := AudioStreamPlayer3D.new()
		p.stream = streams[id]
		p.unit_size = 5.0 * far / 32.0
		p.max_distance = far
		p.volume_db = louder
		p.pitch_scale = pitch
		_admit(p,id,false)
		p.global_position = at
		p.play()
	else:
		var p := AudioStreamPlayer.new()
		p.stream = streams[id]
		p.volume_db = louder - 5.0
		p.pitch_scale = pitch
		_admit(p,id,true)
		p.play()


func step(at: Vector3, hurrying: bool, surface := "") -> void:
	var sound := "step_%d" % _rng.randi_range(1, 4) if surface=="" else "step_"+surface
	play(sound, at + Vector3(0, 0.05, 0), -9.0 if hurrying else -16.0)


## A murmur from somebody's mouth for as long as their line lasts.
func speak(role: String, who: Node3D, seconds: float, clearness: float) -> void:
	if not VOICES.has(role) or not streams.has("low"):
		return
	hush(role)
	var voice: Array = VOICES[role]
	var p := AudioStreamPlayer3D.new()
	p.stream = streams[voice[0]]
	p.pitch_scale = float(voice[1]) * _rng.randf_range(0.97, 1.03)
	p.unit_size = 2.2
	p.max_distance = 16.0
	# Give a direction without competing with the captions or the taps.
	p.volume_db = lerpf(-24.0, -20.0, clearness)
	if who.has_meta("earpiece"):
		# Listen at the mouth of the tin, even while looking away.
		var receiver: Node3D = who.get_meta("earpiece")
		p.position = Vector3.UP*.10
		p.unit_size = .31
		p.max_distance = 2.1
		p.volume_db = -10.5
		receiver.add_child(p)
	else:
		p.position = Vector3(0, who.get("eye") - 0.10 if who.get("eye") != null else 1.4, 0.10)
		who.add_child(p)
	p.play(_rng.randf_range(0.0, minf(3.0,maxf(0.,5.96-seconds*p.pitch_scale))))
	_mouths[role] = p
	var fade := p.create_tween()
	fade.tween_interval(maxf(seconds - 0.35, 0.1))
	fade.tween_property(p, "volume_db", -60.0, 0.35)
	fade.tween_callback(p.queue_free)


func hush(role: String) -> void:
	if _mouths.has(role) and is_instance_valid(_mouths[role]):
		(_mouths[role] as Node).queue_free()
	_mouths.erase(role)


# ---------------------------------------------------------------- making the sounds

func _stream(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, roundi(clampf(data[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	return s


## Every sound by its name.
func make() -> Dictionary:
	_make_all()
	return _made


func _make_all() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4719
	for i in range(1, 5):
		_made["step_%d" % i] = _thud(rng, 0.16, 90.0 + i * 9.0, 0.35, 0.22)
	_made["knock"] = _knock_on_wood(rng, 210.0, 0.75)
	_made["knock_low"] = _knock_on_wood(rng, 138.0, 0.42)
	_made["door"] = _creak(rng, 1.25, 170.0, 300.0, 0.30)
	_made["gate"] = _creak(rng, 2.0, 92.0, 150.0, 0.42)
	_made["bar"] = _join([_scrape(rng, 0.7, 0.30), _knock_on_wood(rng, 120.0, 0.6)])
	_made["shutter"] = _join([_knock_on_wood(rng, 170.0, 0.5), _scrape(rng, 0.35, 0.25), _knock_on_wood(rng, 150.0, 0.6), _knock_on_wood(rng, 185.0, 0.4)])
	_made["coins"] = _coins(rng)
	_made["cup"] = _bell(rng, 0.74, [[781.0, 0.42, 8.4], [1683.0, 0.48, 6.7], [2781.0, 0.28, 10.8], [4103.0, 0.15, 15.1]], 0.35)
	_made["pump"] = _pour(rng)
	_made["cloth"] = _scrape(rng, 0.42, 0.10, 0.55)
	_made["puff"] = _scrape(rng, 0.26, 0.22, 0.35)
	_made["stroke"] = _bell(rng, 3.6, [[147.0, 0.30, 0.9], [294.0, 0.55, 1.1], [352.0, 0.34, 1.5], [441.0, 0.24, 2.0], [589.0, 0.26, 2.3], [884.0, 0.12, 3.6], [1250.0, 0.06, 6.0]], 0.62)
	_made["handbell"] = _handbell(rng)
	_made["whistle"] = _whistle(rng, 2.7)
	_made["chuff"] = _chuff(rng)
	_made["hiss"] = _hiss(rng, 1.9)
	_made["low"] = _murmur(rng, 6.0, 112.0, [480.0, 1050.0, 2300.0])
	_made["high"] = _murmur(rng, 6.0, 205.0, [560.0, 1350.0, 2700.0])
	_made["pencil"] = _graphite(rng)
	_made["paper"] = _join([_scrape(rng,0.21,0.20,0.69),_scrape(rng,0.17,0.12,0.57),_thud(rng,0.19,157.0,0.12,0.05)])
	_made["tea"] = _tea(rng)
	_made["thread"] = _join([_thud(rng,0.047,580.0,0.14,0.075),_scrape(rng,0.253,0.13,0.62),_thud(rng,0.10,174.0,0.082,0.032)])
	# The flat edge of Mother's kara just brushes a brass rim. The
	# second contact is lighter, damped by the child's wrist.
	_made["kara"] = _join([
		_bell(rng,0.084,[[1327.0,0.34,33.0],[2933.0,0.39,38.0],[5209.0,0.12,58.0]],0.33),
		_bell(rng,0.29,[[781.0,0.14,17.0],[1359.0,0.42,25.0],[3070.0,0.26,39.0]],0.26)])
	# Dry tap under the ball of a bare foot and the occasional flex of the rail.
	_made["rung"] = _join([_thud(rng,.049,121.,.22,.087),_knock_on_wood(rng,256.,.12)])
	_made["flex"] = _creak(rng,.32,343.,216.,.16)
	_made["tin"] = _bell(rng,.37,[[614.,.48,16.],[977.,.25,21.],[1703.,.30,18.],[3321.,.09,32.]],.43)
	_made["twang"] = _bell(rng,.216,[[173.,.38,21.],[592.,.38,29.],[1282.,.26,24.]],.238)
	# No recorded words. The murmur is transmitted through both
	# diaphragms and takes on the boxy resonance of the small tin.
	var wire := _murmur(rng,6.,232.,[620.,1720.,2460.])
	var low := .0
	var high := .0
	for i in wire.size():
		low += .078*(wire[i]-low)
		high += .42*(wire[i]-high)
		wire[i] = 1.27*(high-low)+(.23*wire[i-35] if i>=35 else .0)
	_made["wire"] = wire
	_made["block_red"] = _print_block(rng,171.,.044)
	_made["block_blue"] = _print_block(rng,213.,.056)
	_made["step_span"] = _sole(rng,true)
	_made["step_paving"] = _sole(rng,false)
	_made["mill_push"] = _grind(rng,true)
	_made["mill_pull"] = _grind(rng,false)
	_made["mill_squeak"] = _squeak(rng,false)
	_made["little_squeak"] = _squeak(rng,true)
	# Same rim as "cup". A nail is soft, the edge of the spoon draws out
	# the upper partials. A grip and the weight of the tea damp the reply.
	_made["cup_nail"] = _bell(rng, 0.35, [
			[781.0, 0.62, 12.9], [1683.0, 0.33, 17.1], [2781.0, 0.17, 27.5], [4103.0, 0.05, 55.0]], 0.48)
	_made["cup_spoon"] = _bell(rng, 0.72, [
			[781.0, 0.32, 10.1], [1683.0, 0.55, 7.3], [2781.0, 0.33, 13.2], [4103.0, 0.24, 21.0],
			[5347.0, 0.25, 36.0]], 0.36)
	_made["cup_full"] = _bell(rng, 0.32, [
			[683.0, 0.71, 16.3], [1546.0, 0.34, 22.3], [2670.0, 0.13, 30.7], [4080.0, 0.055, 47.0]], 0.52)
	_contact(rng, _made["cup_nail"], 0.15, 0.16, 0.80)
	_contact(rng, _made["cup_spoon"], 0.035, 0.32, 0.95, 0.013)
	_contact(rng, _made["cup_full"], 0.22, 0.12, 0.79)


## Separate the short, dull contact of a fingertip or spoon from the
## ringing of the vessel. The spoon bounces once against the rolled edge.
func _contact(rng: RandomNumberGenerator, sound: PackedFloat32Array, finger: float, metal: float,
		ring: float, bounce := 0.0) -> void:
	var pressure := 0.0
	var grain := 0.0
	var delay := int(RATE * bounce)
	for i in sound.size():
		var time := i / float(RATE)
		sound[i] *= ring
		if time >= 0.15:
			continue
		var noise := rng.randf_range(-1.0, 1.0)
		pressure += 0.092 * (noise - pressure)
		grain += 0.71 * (noise - grain)
		var hide := sin(TAU * time * (312.0 - 103.0 * smoothstep(0.0, 0.045, time)))
		sound[i] += finger * (hide + pressure * 2.0) * exp(-time * 52.0)
		sound[i] += metal * (grain - pressure) * exp(-time * 204.0)
		if delay > 0 and i >= delay:
			sound[i] += 0.36 * sound[i - delay] * exp(-75.0 * (time - bounce))


## One eighth of a turn. The rasp follows the pressure on the stone.
## Individual grains split on top of a much lower, irregular rumble.
func _grind(rng: RandomNumberGenerator, push: bool) -> PackedFloat32Array:
	var n := int(.288*RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var dust := .0
	var lower := .0
	var pressure := .0
	var p := .0
	var q := .0
	var ring := .0
	var last := .0
	for i in n:
		var t := float(i)/RATE
		var x := rng.randf_range(-1.,1.)
		dust += (x-dust)*(.183 if push else .126)
		lower += (dust-lower)*.031
		pressure += (x-pressure)*.004
		var rumble := lower+1.948*p-.951*q
		q = p
		p = rumble
		var grit := rng.randf_range(.16,1.) if rng.randf()<.012 else .0
		var click := grit+1.64*ring-.867*last
		last = ring
		ring = click
		var sound := .0019*rumble+.34*(dust-lower)+.087*click+.018*x
		var envelope := smoothstep(.0,.076,t)*(1.-smoothstep(.163,.287,t))
		out[i] = clampf(sound*(1.+2.8*pressure),-.7,.7)*envelope
	return out


## A bind in the spindle. The answer from the other side of the yard
## has a softer attack, breath in the gap and a second, longer catch.
func _squeak(rng: RandomNumberGenerator, answer: bool) -> PackedFloat32Array:
	var length := .384 if answer else .295
	var out := PackedFloat32Array()
	out.resize(int(length*RATE))
	var phi := .0
	var wind := .0
	var wobble := .0
	for i in out.size():
		var u := float(i)/(out.size()-1)
		var x := rng.randf_range(-1.,1.)
		wind += (x-wind)*.28
		wobble += (x-wobble)*.023
		var edge := .55 if answer else .64
		var rise := smoothstep(.026,.26,u)
		var fall := smoothstep(.26,edge,u)
		var end := smoothstep(edge,.8,u)
		var hz := 823.+362.*rise-226.*fall+321.*end-281.*smoothstep(.81,1.,u)
		hz *= .943+(.041*sin(u*TAU*2.)) if answer else 1.+.027*sin(u*TAU*18.)
		phi += TAU*hz*(1.+wobble*(.039 if answer else .139))/RATE
		var catch := .19+.81*smoothstep(.006,.092,absf(edge-u))
		var air := smoothstep(.0,.11 if answer else .044,u)*(1.-smoothstep(.79,1.,u))
		var buzz := .122*sin(phi)+(.022 if answer else .059)*sin(2.04*phi)
		if not answer:
			buzz += .025*sin(phi*3.18)+.013*sin(phi*.482)
		out[i] = (buzz*catch+wind*(.048 if answer else .071))*air
	return out


## One impact. The timber flexes against the bolt. On the paving only
## the edge of the shoe and the short return from the wall carry.
func _sole(rng: RandomNumberGenerator, timber: bool) -> PackedFloat32Array:
	var heel := _thud(rng,.42,112. if timber else 146.,.285,.09)
	var wood := _knock_on_wood(rng,188.,.31)
	var low := .0
	var last := .0
	for i in heel.size():
		var t := i/float(RATE)
		var toe := maxf(t-.049,.0)
		var noise := rng.randf_range(-1.,1.)
		low += .38*(noise-low)
		var grain := (noise-low)*.26+low*.65
		var slip := grain*exp(-toe*37.)*smoothstep(.0,.006,toe)
		heel[i] += slip*(.091 if timber else .211)
		if timber:
			if i<wood.size():
				heel[i] += wood[i]
			heel[i] += (.072*sin(TAU*357.*t)+.028*sin(TAU*1195.*t))*exp(-t*14.)*minf(t*217.,1.)
		else:
			heel[i] += .187*(low-last)*exp(-t*84.)*minf(t*675.,1.)
			if i>=531:
				heel[i] += heel[i-531]*.135
		last = low
	return heel


## The plate on the pad, the heavier palm settling it, a short
## reflection from the plaster wall behind the bench.
func _print_block(rng: RandomNumberGenerator, tone: float, hit: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(roundi(RATE*.371))
	var soft := .0
	var grain := .0
	for i in out.size():
		var t := i/float(RATE)
		var u := maxf(.0,t-hit)
		var noise := rng.randf_range(-1.,1.)
		soft += .14*(noise-soft)
		grain += .65*(noise-grain)
		var plate := (.42*sin(TAU*tone*t)+.22*sin(TAU*tone*2.71*t)+.47*grain)*exp(-79.*t)
		var wood := (.35*sin(TAU*89.*u)+.148*sin(TAU*268.*u))*exp(-23.*u)
		var palm := .52*soft*exp(-62.*u)*smoothstep(hit-.002,hit+.002,t)
		var echo := out[i-1567]*.13 if i>=1567 else .0
		out[i] = (plate+wood+palm+echo)*minf(t*3000.,1.)
	return out


## The point travels, lifts for a letter and returns with a harder edge.
func _graphite(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(roundi(1.26 * RATE))
	for gesture: Array in [[0.04,0.08],[0.14,0.09],[0.25,0.18],[0.46,0.12],[0.65,0.08],[0.76,0.11],[0.92,0.29]]:
		var start := roundi(gesture[0]*RATE)
		var size := roundi(gesture[1]*RATE)
		var low := 0.0
		var mid := 0.0
		var level := rng.randf_range(0.14,0.26)
		for i in size:
			var u := float(i)/size
			var grit := rng.randf_range(-1.0,1.0)
			low += 0.23*(grit-low)
			mid += 0.75*(grit-mid)
			out[start+i] = (mid-low)*level*(0.76+0.24*sin(u*7.0))*minf(u*24.0,1.0)*minf((1.0-u)*12.0,1.0)
	return out


## A narrower stream and the rising, hollow resonance of a brass cup.
func _tea(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var pour := _pour(rng)
	var phase := 0.0
	var wobble := 0.0
	for i in pour.size():
		var t := float(i)/RATE
		wobble += (rng.randf_range(-1.0,1.0)-wobble)*0.015
		var fill := smoothstep(0.03,1.13,t)
		phase += TAU*(350.0+441.0*fill+118.0*wobble)/RATE
		var breath := sin(phase)*0.008 + sin(phase*2.08)*0.003
		pour[i] = pour[i]*0.38 + breath*(0.35+1.8*wobble)*sin(t*PI/1.28)
	# The glass makes contact only once, when tea.set_down() lands.
	return pour


func _join(pieces: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p: PackedFloat32Array in pieces:
		out.append_array(p)
	return out


## A dull footfall on trodden earth.
func _thud(rng: RandomNumberGenerator, seconds: float, pitch: float, body: float, dust: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(seconds * RATE)
	out.resize(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		low += ((rng.randf() * 2.0 - 1.0) - low) * 0.22
		var fall := exp(-t * 34.0) * minf(t * 600.0, 1.0)
		out[i] = sin(TAU * pitch * t * (1.0 - t)) * body * fall + low * dust * exp(-t * 22.0) * minf(t * 300.0, 1.0)
	return out


func _knock_on_wood(rng: RandomNumberGenerator, pitch: float, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(0.34 * RATE)
	out.resize(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		low += ((rng.randf() * 2.0 - 1.0) - low) * 0.35
		var v := sin(TAU * pitch * t) * exp(-t * 26.0) + 0.55 * sin(TAU * pitch * 2.37 * t) * exp(-t * 44.0) + 0.3 * sin(TAU * pitch * 4.1 * t) * exp(-t * 80.0)
		out[i] = (v * 0.55 + low * exp(-t * 170.0)) * loud * minf(t * 900.0, 1.0)
	return out


## Dry wood on iron: little catches that come faster and slower, ringing in the boards.
func _creak(rng: RandomNumberGenerator, seconds: float, from: float, to: float, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(seconds * RATE)
	out.resize(n)
	var phase := 0.0
	var a := 0.0
	var b := 0.0
	var a2 := 0.0
	var b2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / seconds
		var pitch := lerpf(from, to, sin(u * PI)) * (1.0 + 0.10 * sin(t * 13.0) + 0.05 * sin(t * 31.0))
		phase += pitch * 0.24 / RATE
		var push := 0.0
		if phase >= 1.0:
			phase -= 1.0 + rng.randf_range(-0.22, 0.22)
			push = rng.randf_range(0.5, 1.0)
		# Two ringing boards.
		var na := push + 1.962 * a - 0.975 * a2
		a2 = a
		a = na
		var nb := push + 1.80 * b - 0.955 * b2
		b2 = b
		b = nb
		out[i] = (a * 0.045 + b * 0.10) * loud * sin(PI * clampf(u * 1.04, 0.0, 1.0))
	return out


func _scrape(rng: RandomNumberGenerator, seconds: float, loud: float, dark := 0.22) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(seconds * RATE)
	out.resize(n)
	var low := 0.0
	var lower := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / seconds
		var noise := rng.randf() * 2.0 - 1.0
		low += (noise - low) * dark
		lower += (low - lower) * 0.04
		out[i] = (low - lower) * loud * sin(PI * u) * (0.6 + 0.4 * sin(t * 47.0 + 3.0 * sin(t * 11.0))) * 2.4
	return out


func _coins(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(0.9 * RATE)
	out.resize(n)
	for c in 6:
		var start := rng.randf_range(0.0, 0.42)
		var pitch := rng.randf_range(2300.0, 4300.0)
		var loud := rng.randf_range(0.05, 0.12)
		for i in range(int(start * RATE), n):
			var t := float(i) / RATE - start
			out[i] += (sin(TAU * pitch * t) + 0.6 * sin(TAU * pitch * 1.52 * t) + 0.35 * sin(TAU * pitch * 2.31 * t)) * exp(-t * 21.0) * loud
	return out


## A bell that is struck once. Each of its tones: how high, how loud, how fast it dies away.
func _bell(rng: RandomNumberGenerator, seconds: float, tones: Array, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(seconds * RATE)
	out.resize(n)
	for tone: Array in tones:
		var phase := rng.randf() * TAU
		for i in n:
			var t := float(i) / RATE
			# A cast bell is never quite round: every tone beats slowly against itself.
			out[i] += (sin(TAU * tone[0] * t + phase) + 0.5 * sin(TAU * (tone[0] * 1.0035) * t)) * float(tone[1]) * exp(-t * float(tone[2])) * loud * 0.6
	var low := 0.0
	for i in mini(n, int(0.05 * RATE)):
		var t := float(i) / RATE
		low += ((rng.randf() * 2.0 - 1.0) - low) * 0.5
		out[i] = out[i] * minf(t * 900.0, 1.0) + low * exp(-t * 90.0) * 0.18
	var tail := mini(int(0.25 * RATE),n)
	for i in range(n-tail,n):
		out[i] *= float(n-i)/tail
	return out


## A small bell shaken by hand.
func _handbell(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(2.6 * RATE)
	out.resize(n)
	for k in 13:
		var start := k * 0.155 + rng.randf_range(-0.012, 0.012)
		var loud := rng.randf_range(0.13, 0.22)
		for i in range(maxi(int(start * RATE), 0), n):
			var t := float(i) / RATE - start
			out[i] += (sin(TAU * 1320.0 * t) + 0.7 * sin(TAU * 1335.0 * t) + 0.5 * sin(TAU * 2890.0 * t) * exp(-t * 6.0) + 0.3 * sin(TAU * 4420.0 * t) * exp(-t * 14.0)) * exp(-t * 5.5) * loud * minf(t * 2000.0, 1.0)
	for i in range(n - int(0.3 * RATE), n):
		out[i] *= float(n - i) / (0.3 * RATE)
	return out


## The engine's whistle: three pipes and a good deal of steam.
func _whistle(rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(seconds * RATE)
	out.resize(n)
	var phases := [0.0, 0.0, 0.0]
	var low := 0.0
	var lower := 0.0
	for i in n:
		var t := float(i) / RATE
		var rise := 0.90 + 0.10 * smoothstep(0.0, 0.22, t) - 0.07 * smoothstep(seconds - 0.45, seconds, t)
		var loud := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(seconds - 0.50, seconds, t))
		var noise := rng.randf() * 2.0 - 1.0
		low += (noise - low) * 0.45
		lower += (low - lower) * 0.10
		var v := 0.0
		for k in 3:
			phases[k] = fposmod(phases[k] + [392.0, 494.0, 659.0][k] * rise * (1.0 + 0.003 * sin(t * 31.0 + k)) / RATE, 1.0)
			var a: float = phases[k] * TAU
			v += (sin(a) + 0.28 * sin(a * 2.0) + 0.10 * sin(a * 3.0)) * [0.15, 0.13, 0.09][k]
		out[i] = (v * (1.0 + 0.10 * lower) + (low - lower) * 0.13) * loud
	return out


## One beat of the engine up its chimney.
func _chuff(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(0.42 * RATE)
	out.resize(n)
	var low := 0.0
	var lower := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf() * 2.0 - 1.0
		low += (noise - low) * lerpf(0.42, 0.12, clampf(t / 0.3, 0.0, 1.0))
		lower += (low - lower) * 0.02
		out[i] = (low - lower) * 1.5 * minf(t * 90.0, 1.0) * exp(-t * 11.0) + 0.28 * sin(TAU * 58.0 * t) * exp(-t * 16.0) * minf(t * 200.0, 1.0)
	return out


## Steam that is let go.
func _hiss(rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(seconds * RATE)
	out.resize(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf() * 2.0 - 1.0
		low += (noise - low) * 0.35
		out[i] = (noise * 0.35 + (noise - low) * 0.5) * 0.30 * smoothstep(0.0, 0.10, t) * pow(1.0 - t / seconds, 1.6) * (1.0 + 0.2 * sin(t * 57.0))
	return out


## The tune of talk without any of its words: a voice's pitch and rhythm behind closed lips.
func _murmur(rng: RandomNumberGenerator, seconds: float, pitch: float, tones: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(seconds * RATE)
	out.resize(n)
	var phase := 0.0
	var state := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var left := 0.0
	var span := 0.2
	var loud := 0.0
	var bend := 1.0
	var shape := 1.0
	var low := 0.0
	for i in n:
		left -= 1.0 / RATE
		if left <= 0.0:
			span = rng.randf_range(0.14, 0.31)
			left = span
			loud = 0.0 if rng.randf() < 0.16 else rng.randf_range(0.5, 1.0)
			bend = rng.randf_range(0.90, 1.14)
			shape = rng.randf_range(0.80, 1.22)
		var u := 1.0 - left / span
		var t := float(i) / RATE
		phase = fposmod(phase + pitch * bend * (1.0 - 0.05 * u) * (1.0 + 0.012 * sin(t * 34.0)) / RATE, 1.0)
		# More air than pitch, especially when a line runs to several seconds.
		var throat := (0.066 - phase * 0.157) if phase < 0.42 else 0.0
		throat += (rng.randf() * 2.0 - 1.0) * 0.14
		var v := 0.0
		for k in 3:
			var w := TAU * float(tones[k]) * shape / RATE
			var r := exp(-PI * (90.0 + k * 40.0) / RATE)
			var y: float = throat * (1.0 - r) + 2.0 * r * cos(w) * float(state[k * 2]) - r * r * float(state[k * 2 + 1])
			state[k * 2 + 1] = state[k * 2]
			state[k * 2] = y
			v += y * [1.0, 0.45, 0.16][k]
		low += (v - low) * 0.20
		# Fades at both ends, so that a repeat does not click.
		out[i] = low * loud * sin(PI * clampf(u, 0.0, 1.0)) * minf(t * 6.0, 1.0) * minf((seconds - t) * 6.0, 1.0) * 2.6
	return out


## Falling drops, then the higher resonance of the cup as it fills.
func _pour(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var duration := 1.28
	out.resize(int(RATE*duration))
	var low := 0.0
	for i in out.size():
		var t := float(i)/RATE
		low += (rng.randf_range(-1.0,1.0)-low)*0.23
		out[i] = low*0.37*smoothstep(0.0,0.23,t)*(1.0-smoothstep(0.91,1.18,t))
	for drop in 140:
		var when := rng.randf_range(0.05,1.12)
		var base := int(when*RATE)
		var pitch := rng.randf_range(530.0,1490.0)*(0.68+0.64*when)
		var pressure := rng.randf_range(0.015,0.070)
		for i in int(RATE*0.092):
			var t := float(i)/RATE
			out[base+i] += sin(TAU*pitch*t*(1.0+1.04*t))*pressure*exp(-t*52.0)*smoothstep(0.0,0.001,t)
	return out
