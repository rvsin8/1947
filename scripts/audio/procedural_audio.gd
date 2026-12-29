extends Node
## Procedural ambience via AudioStreamGenerator: breeze, city hum, radio static, brush on paper,
## steam, heartbeat, crickets, birds, a far-off noise, plus a master low-pass ("muffle") for walls and closed eyelids.
## A stereo courtyard carries through the opening cut. Spoken lines are captions only.
##
## In a browser nothing can work on the sound beside the picture, and each picture that comes late would
## tear a gap into it. There every part of the air is a loop, made beforehand from the same recipe by
## tools/web_copy.gd, and the browser itself plays them.

const MIX_RATE := 22050.0
const LOOPS := "res://assets/sounds/air_%s.res"
## The parts of the air: the length of the loop and how long its end melts into its beginning, in
## seconds. Steam and heart go round in their own time.
const PARTS := {
	"breeze": [12.0, 2.0], "city_hum": [6.0, 1.0], "radio": [11.0, 1.0], "brush": [3.0, 0.3], "steam": [5.4, 0.4],
	"heartbeat": [1.66, 0.0], "crickets": [9.0, 0.3], "birds": [14.0, 0.1], "unrest": [14.0, 2.0],
}

# Targets are set by callers; levels glide toward them each frame.
var courtyard := 0.0
var _open_air := 0.0
var _court: AudioStreamPlayer
var breeze := 0.0
var city_hum := 0.0
var radio := 0.0
var brush := 0.0
var steam := 0.0
var heartbeat := 0.0
var crickets := 0.0
var birds := 0.0
var unrest := 0.0  # A crowd far away, or a storm: a noise and nothing more.
var duck := 0.0  # 1 while the child listens to someone: everything else steps back.
var muffle := 0.0  # 0 = open, 1 = heavily muffled
var master := 1.0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
## Only with ready-made loops: their players, and how loud each part still is behind closed lids.
var _loops: Dictionary = {}
var _dulled: Dictionary = {}
var _lvl := {"breeze": 0.0, "city_hum": 0.0, "radio": 0.0, "brush": 0.0, "steam": 0.0, "heartbeat": 0.0,
		"crickets": 0.0, "birds": 0.0, "unrest": 0.0, "duck": 0.0, "muffle": 0.0, "master": 0.0}

var _breeze_lp := 0.0
var _hum_lp := 0.0
var _static_lp := 0.0
var _static_prev := 0.0
var _brush_lp := 0.0
var _steam_lp := 0.0
var _steam_clock := 0.0
var _crackle_env := 0.0
var _out_lp := 0.0
var _phase_t := 0.0
var _tone_phase := 0.0
var _hum_phase := 0.0
var _beat_clock := 0.0
var _beat_phase := 0.0
var _unrest_lp := 0.0
var _unrest_lower := 0.0
var _cricket_phase := 0.0
var _bird_phase := 0.0
var _bird_clock := 0.0
var _bird_pitch := 2900.0
var _bird_wait := 1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_court = AudioStreamPlayer.new()
	_court.name = "Parapet"
	_court.stream = preload("res://assets/air/parapet.ogg")
	_court.volume_linear = 0.0
	add_child(_court)
	_rng.seed = 1947
	if ResourceLoader.exists(LOOPS % "breeze"):
		_start_loops()
		return
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.25
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	# The Web sample player cannot consume a live generator.
	if OS.has_feature("web"):
		_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_player.volume_db = -6.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	quiet()


func quiet() -> void:
	set_process(false)
	if is_instance_valid(_court):
		_court.stop()
	for layer in _loops.values():
		if is_instance_valid(layer):
			layer.stop()
	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null
	_playback = null


func _start_loops() -> void:
	for part: String in PARTS:
		var p := AudioStreamPlayer.new()
		p.name = part.capitalize().replace(" ", "")
		p.stream = load(LOOPS % part)
		p.volume_linear = 0.0
		add_child(p)
		_loops[part] = p
		_dulled[part] = p.stream.get_meta("dulled", 1.0)


## A loop runs only while it can be heard.
func _set_loops() -> void:
	var loud: float = _lvl["master"] * (1.0 - 0.62 * _lvl["duck"]) * db_to_linear(-6.0)
	for part: String in _loops:
		var p: AudioStreamPlayer = _loops[part]
		var v: float = _lvl[part] * loud * lerpf(1.0, _dulled[part], _lvl["muffle"])
		_play_at(p, v)


func _play_at(p: AudioStreamPlayer, level: float) -> void:
	p.volume_linear = level
	if level > 0.0005 and not p.playing:
		p.play()
	elif level < 0.0002 and p.playing:
		p.stop()


func is_ready() -> bool:
	return _playback != null or not _loops.is_empty()


func _process(delta: float) -> void:
	var k := clampf(delta * 3.0, 0.0, 1.0)
	_lvl["breeze"] = lerpf(_lvl["breeze"], breeze, k)
	_lvl["city_hum"] = lerpf(_lvl["city_hum"], city_hum, k)
	_lvl["radio"] = lerpf(_lvl["radio"], radio, k)
	_lvl["brush"] = lerpf(_lvl["brush"], brush, k)
	_lvl["steam"] = lerpf(_lvl["steam"], steam, k)
	_lvl["heartbeat"] = lerpf(_lvl["heartbeat"], heartbeat, k)
	_lvl["crickets"] = lerpf(_lvl["crickets"], crickets, k)
	_lvl["birds"] = lerpf(_lvl["birds"], birds, k)
	_lvl["unrest"] = lerpf(_lvl["unrest"], unrest, k)
	_lvl["duck"] = lerpf(_lvl["duck"], duck, k)
	_lvl["muffle"] = lerpf(_lvl["muffle"], muffle, k)
	_lvl["master"] = lerpf(_lvl["master"], master, k)
	_open_air = lerpf(_open_air, courtyard, k)
	var gain: float = _lvl.master * (1.0 - 0.62 * _lvl.duck) * (1.0 - 0.90 * _lvl.muffle)
	_play_at(_court, gain * _open_air * 0.28)
	if not _loops.is_empty():
		_set_loops()
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	# Fill all of it: a per-frame cap makes the audio clock fall behind, and drop out,
	# below about 21 fps.
	_playback.push_buffer(_fill(frames))


## One part of the air by itself, as loud as it can be, for a loop. `dull`: heard through closed lids.
func part_alone(part: String, seconds: float, dull := false) -> PackedFloat32Array:
	_rng.seed = 1947
	for id: String in _lvl:
		_lvl[id] = 1.0 if id == part or id == "master" else 0.0
	_lvl["muffle"] = 1.0 if dull else 0.0
	var out := PackedFloat32Array()
	for v in _fill(roundi(seconds * MIX_RATE)):
		out.append(v.x)
	return out


func _fill(frames: int) -> PackedVector2Array:
	var dt := 1.0 / MIX_RATE
	var gb: float = _lvl["breeze"]
	var gh: float = _lvl["city_hum"]
	var gr: float = _lvl["radio"]
	var gp: float = _lvl["brush"]
	var gs: float = _lvl["steam"]
	var gt: float = _lvl["heartbeat"]
	var gc: float = _lvl["crickets"]
	var gb2: float = _lvl["birds"]
	var gu: float = _lvl["unrest"]
	var out_a := 1.0 - exp(-TAU * lerpf(9000.0, 350.0, _lvl["muffle"]) / MIX_RATE)
	var master_gain: float = _lvl["master"] * (1.0 - 0.62 * _lvl["duck"])
	var buf := PackedVector2Array()
	buf.resize(frames)
	for i in frames:
		_phase_t += dt
		var n := _rng.randf() * 2.0 - 1.0
		var s := 0.0

		# Breeze: slowly gusting low-passed noise.
		_breeze_lp += (n - _breeze_lp) * 0.035
		var gust := 0.55 + 0.3 * sin(_phase_t * 0.8) + 0.15 * sin(_phase_t * 1.9 + 1.3)
		s += _breeze_lp * gust * gb * 2.4

		# City hum: low drone with a murmur of band-limited noise.
		_hum_lp += (n - _hum_lp) * 0.012
		_hum_phase += TAU * 55.0 * dt
		s += (sin(_hum_phase) * 0.05 + sin(_hum_phase * 1.5) * 0.03 + _hum_lp * 0.9) * gh

		# Radio: hiss, random crackle pops, and a faint wandering carrier whistle (no speech).
		_static_lp += (n - _static_lp) * 0.45
		var hiss := (_static_lp - _static_prev) * 0.5
		_static_prev = _static_lp
		# A worn contact, not a continuous rattle.
		if _rng.randf() < 0.00016:
			_crackle_env = _rng.randf_range(0.5, 1.0)
		_crackle_env *= 0.9985
		var crackle := _static_lp * _crackle_env * 0.49
		var wander := 520.0 + 260.0 * sin(_phase_t * 0.7) + 90.0 * sin(_phase_t * 3.1)
		_tone_phase += TAU * wander * dt
		var whistle := sin(_tone_phase) * 0.02 * maxf(0.0, sin(_phase_t * 0.45))
		s += (hiss * 0.20 + crackle * 0.26 + whistle) * gr

		# Brush on paper: soft high-passed scratch.
		_brush_lp += (n - _brush_lp) * 0.25
		s += (n - _brush_lp) * 0.16 * gp * (0.6 + 0.4 * sin(_phase_t * 23.0))

		# Steam: a waiting engine hisses and breathes out in slow puffs. Each puff has died away
		# before the clock wraps.
		_steam_lp += (n - _steam_lp) * 0.30
		_steam_clock += dt
		if _steam_clock >= 1.35:
			_steam_clock -= 1.35
		var puff := exp(-_steam_clock * 5.5) * minf(_steam_clock * 30.0, 1.0)
		s += (_steam_lp - _breeze_lp) * (0.07 + 0.34 * puff) * gs

		# Heartbeat: lub-dub at about 72 bpm. Both beats sit clear of the point where the clock
		# wraps, so the envelope is silent there and the wrap does not click.
		_beat_clock += dt
		var period := 0.83
		if _beat_clock >= period:
			_beat_clock -= period
		var lub_d := (_beat_clock - 0.14) * 22.0
		var dub_d := (_beat_clock - 0.42) * 26.0
		var lub := exp(-lub_d * lub_d)
		var dub := exp(-dub_d * dub_d) * 0.75
		_beat_phase += TAU * 52.0 * dt
		s += sin(_beat_phase) * (lub + dub) * 0.55 * gt

		# A crowd too far off to be made out: low, uneven, rising and falling.
		if gu > 0.001:
			_unrest_lp += (n - _unrest_lp) * 0.055
			_unrest_lower += (_unrest_lp - _unrest_lower) * 0.010
			var swell := 0.55 + 0.25 * sin(_phase_t * 0.53) + 0.20 * sin(_phase_t * 1.27 + 0.8) * sin(_phase_t * 0.31)
			s += (_unrest_lp - _unrest_lower) * swell * gu * 1.9 + sin(_phase_t * TAU * 41.0 + 3.0 * sin(_phase_t * 0.9)) * 0.05 * swell * gu

		# Crickets: two of them, never quite together.
		if gc > 0.001:
			_cricket_phase += TAU * 4150.0 * dt
			var one := maxf(0.0, sin(_phase_t * TAU * 15.0)) * (1.0 if fposmod(_phase_t, 1.10) < 0.52 else 0.0)
			var two := maxf(0.0, sin(_phase_t * TAU * 18.5)) * (1.0 if fposmod(_phase_t + 0.4, 1.73) < 0.60 else 0.0)
			s += (sin(_cricket_phase) * one * 0.030 + sin(_cricket_phase * 1.13) * two * 0.020) * gc

		# First birds: short falling and rising calls with long gaps.
		if gb2 > 0.001:
			_bird_clock += dt
			if _bird_clock >= _bird_wait:
				_bird_clock = 0.0
				_bird_wait = _rng.randf_range(0.13, 0.22) if _rng.randf() < 0.68 else _rng.randf_range(0.7, 2.2)
				_bird_pitch = _rng.randf_range(2300.0, 3900.0)
			var call := clampf(_bird_clock / 0.12, 0.0, 1.0)
			_bird_phase += TAU * _bird_pitch * (1.12 - 0.30 * call) * dt
			s += sin(_bird_phase) * sin(PI * call) * 0.055 * gb2

		_out_lp += (s - _out_lp) * out_a
		var v := clampf(_out_lp * master_gain, -1.0, 1.0)
		buf[i] = Vector2(v, v)
	return buf
