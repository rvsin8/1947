extends Node3D
## Single sounds at a place: feet, knocks, doors, coins, and people talking too low to be understood.
## Both builds load the same original recipes before the first frame. Desktop
## keeps 16-bit PCM. The browser uses smaller streams from tools/web_copy.gd.
## The voices are wordless murmurs.

const RATE := 22050
const READY_MADE := "res://assets/sounds/%s.res"
const IDS: Array[String] = ["step_1", "step_2", "step_3", "step_4", "knock", "knock_low", "door", "gate", "bar", "shutter", "coins",
		"cup_tap", "cloth", "puff", "low", "high", "stroke", "handbell", "whistle", "chuff", "hiss", "chair", "cupboard", "spoon", "clock", "cabinet_tap"]
const VOICES := {
	"grandfather": ["low", 0.80], "father": ["low", 1.0], "keeper": ["low", 0.92], "lampman": ["low", 1.08],
	"carter": ["low", 0.96], "reader": ["low", 1.04], "mother": ["high", 1.0], "neighbour": ["high", 0.90], "sister": ["high", 1.45],
	"tailor": ["low", 0.94], "daughter": ["high", 1.34],
	"seller": ["high", 1.07], "woman": ["high", 0.94], "teaman": ["low", 1.14], "driver": ["low", 0.86], "porter": ["low", 1.02],
}

var _closing := false
var streams: Dictionary = {}
## For tests: what has been played, newest last.
var played: Array[String] = []

var _made: Dictionary = {}
var _mouths: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1947
	for id: String in IDS:
		var path := READY_MADE % id
		var stream: AudioStreamWAV
		if ResourceLoader.exists(path):
			stream = load(path) as AudioStreamWAV
		if stream == null or stream.get_length() <= 0:
			# Keep a partial source checkout playable without replacing good files.
			push_warning("Rebuilding missing effect " + id)
			if _made.is_empty():
				_make_all()
			stream = _stream(_made[id])
		streams[id] = stream
	_made.clear()


func is_ready() -> bool:
	return streams.size() == IDS.size()


## Plays a sound at a place, or in the child's own hands if no place is given. `far` is how far off
## it can still be heard, in metres.
func play(id: String, at: Variant = null, louder := 0.0, far := 32.0) -> void:
	played.append(id)
	if played.size() > 40:
		played.pop_front()
	if _closing or not streams.has(id):
		return
	var pitch := _rng.randf_range(0.94, 1.06)
	if at is Vector3:
		var p := AudioStreamPlayer3D.new()
		p.stream = streams[id]
		p.unit_size = 5.0 * far / 32.0
		p.max_distance = far
		p.volume_db = louder
		p.pitch_scale = pitch
		p.finished.connect(p.queue_free)
		add_child(p)
		p.global_position = at
		p.play()
	else:
		var p := AudioStreamPlayer.new()
		p.stream = streams[id]
		p.volume_db = louder - 5.0
		p.pitch_scale = pitch
		p.finished.connect(p.queue_free)
		add_child(p)
		p.play()


## Voices are parented to the people speaking, effects to this node.
func stop_for_exit() -> Array[WeakRef]:
	_closing = true
	var pending: Array[WeakRef] = []
	for player in get_children() + _mouths.values():
		if is_instance_valid(player) and player.has_stream_playback():
			pending.append(weakref(player.get_stream_playback()))
			player.stop()
			# A spatial sound can still hold its first playback until the next
			# physics tick. Release the one-shot node even when exiting paused.
			player.queue_free()
	_mouths.clear()
	return pending


func step(at: Vector3, hurrying: bool) -> void:
	play("step_%d" % _rng.randi_range(1, 4), at + Vector3(0, 0.05, 0), -9.0 if hurrying else -16.0)


## A murmur from somebody's mouth for as long as their line lasts.
func speak(role: String, who: Node3D, seconds: float, clearness: float) -> void:
	if _closing or not VOICES.has(role) or not streams.has("low"):
		return
	hush(role)
	var voice: Array = VOICES[role]
	var p := AudioStreamPlayer3D.new()
	p.stream = streams[voice[0]]
	p.pitch_scale = float(voice[1]) * _rng.randf_range(0.97, 1.03)
	p.unit_size = 2.2
	p.max_distance = 16.0
	p.volume_db = lerpf(-20.0, -11.0, clearness)
	p.position = Vector3(0, who.get("eye") - 0.10 if who.get("eye") != null else 1.4, 0.10)
	who.add_child(p)
	p.play(_rng.randf_range(0.0, 3.0))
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
	_made["cup_tap"] = _bell(rng, 0.38, [[826.0, 0.65, 15.0], [1803.0, 0.30, 22.0], [2980.0, 0.10, 36.0]], 0.62)
	_made["knock"] = _knock_on_wood(rng, 210.0, 0.75)
	_made["knock_low"] = _knock_on_wood(rng, 138.0, 0.42)
	_made["door"] = _creak(rng, 1.25, 170.0, 300.0, 0.30)
	_made["gate"] = _creak(rng, 2.0, 92.0, 150.0, 0.42)
	_made["bar"] = _join([_scrape(rng, 0.7, 0.30), _knock_on_wood(rng, 120.0, 0.6)])
	_made["shutter"] = _join([_knock_on_wood(rng, 170.0, 0.5), _scrape(rng, 0.35, 0.25), _knock_on_wood(rng, 150.0, 0.6), _knock_on_wood(rng, 185.0, 0.4)])
	_made["coins"] = _coins(rng)
	_made["cloth"] = _scrape(rng, 0.42, 0.10, 0.55)
	_made["puff"] = _scrape(rng, 0.26, 0.22, 0.35)
	_made["stroke"] = _bell(rng, 3.6, [[147.0, 0.30, 0.9], [294.0, 0.55, 1.1], [352.0, 0.34, 1.5], [441.0, 0.24, 2.0], [589.0, 0.26, 2.3], [884.0, 0.12, 3.6], [1250.0, 0.06, 6.0]], 0.62)
	_made["handbell"] = _handbell(rng)
	_made["whistle"] = _whistle(rng, 2.7)
	_made["chuff"] = _chuff(rng)
	_made["hiss"] = _hiss(rng, 1.9)
	_made["low"] = _murmur(rng, 6.0, 112.0, [480.0, 1050.0, 2300.0])
	_made["high"] = _murmur(rng, 6.0, 205.0, [560.0, 1350.0, 2700.0])

	# Brampton. Keep these at the end so they do not reseed the Lahore effects.
	_made["chair"] = _join([_thud(rng, 0.09, 122.0, 0.25, 0.18), _scrape(rng, 0.60, 0.43, 0.42), _thud(rng, 0.21, 107.0, 0.35, 0.25)])
	_made["cupboard"] = _join([_knock_on_wood(rng, 340.0, 0.26).slice(0, 2205), _creak(rng, 0.78, 370.0, 680.0, 0.49)])
	_made["spoon"] = _join([_scrape(rng, 0.42, 0.23, 0.64), _knock_on_wood(rng, 465.0, 0.42)])
	_made["clock"] = _bell(rng, 0.067, [[1380.0, 0.5, 150.0], [2850.0, 0.32, 105.0]], 0.44)
	_made["cabinet_tap"] = _knock_on_wood(rng, 236.0, 0.43)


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
	# The kitchen clock decays in less than a quarter of a second.
	var fade := minf(0.25 * RATE, n)
	for i in range(n - int(fade), n):
		out[i] *= float(n - i) / fade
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
			span = rng.randf_range(0.11, 0.27)
			left = span
			loud = 0.0 if rng.randf() < 0.16 else rng.randf_range(0.5, 1.0)
			bend = rng.randf_range(0.90, 1.14)
			shape = rng.randf_range(0.80, 1.22)
		var u := 1.0 - left / span
		var t := float(i) / RATE
		phase = fposmod(phase + pitch * bend * (1.0 - 0.05 * u) * (1.0 + 0.012 * sin(t * 34.0)) / RATE, 1.0)
		var throat := (1.0 - phase * 2.4) if phase < 0.42 else 0.0
		throat += (rng.randf() * 2.0 - 1.0) * 0.05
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
