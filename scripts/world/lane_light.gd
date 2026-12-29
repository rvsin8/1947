extends RefCounted
## Light in the shade of the lanes, by the hour and by where the child looks from. Season tells it the
## light it has chosen; it hands on to every shader (shaders/lane_light.gdshaderinc) what the walls make of it.
## The authored colours and their strength stay what they are: only where they fall is reckoned.
##
## Two places have walls that were followed: the family's quarter in Lahore and the square, lane and yard in Amritsar.
## The road between is open country, for which the light in the shade was chosen in the first place. The pictures of one
## place are let go when the other's are taken.

const Data := preload("res://scripts/world/lane_light_data.gd")
const Settings := preload("res://scripts/core/settings.gd")

const FILE := "res://assets/light/lahore.res"
const PLACES: Array[String] = ["lahore", "amritsar"]
## East of this the walls of Lahore are out of sight, and those of Amritsar not yet in it.
const EASTWARD := 262.0
## Which followed sun stands nearest to that of a look. The moon has none, nor have the looks of late July, of
## evening and of 14 August: so low a sun leaves less than two hundredths of the shade's light on the walls.
const SUN_OF := {"july": 0, "july_lane": 0, "sunday": 1, "first_sun": 2, "morning": 2, "departure": 3, "noon": 4, "dawn": 5}
const SUN_OF_AMRITSAR := {"katra": 0, "katra_forenoon": 1, "october": 2}
## How much each colour of the authored sky (above, level, level below, below) counts for a face whose normal
## rises by y: even + up * y + curve * y * y. Fitted to Godot's ProceduralSkyMaterial; off by 0.011 at worst.
const EVEN := [0.37359, 0.12641, 0.02038, 0.47962]
const UP := [0.46619, 0.03381, -0.00093, -0.49907]
const CURVE := [0.08173, -0.08173, -0.01541, 0.01541]
const GREY := Vector3(0.35, 0.45, 0.20)
const SHOULDER := 1.4  ## As in the shader.
const LEAST := 0.45  ## However much comes off the walls, the sky keeps this share of the authored level.
const WIDEST := 7.0  ## An eye opens no further.

static var _data: Data
static var _pictures := {}
static var _place := -1

## 0 for the game as it was: the same light in every shade. The pairs of pictures are taken with it.
var force := 1.0
var gain := Vector3.ONE
var _keys := Vector2i(-1, -1)
var _mix := 0.0
var _fill := Vector3.ONE
var _sun := Vector3.ZERO
var _from := Vector3.ZERO
var _last: Array = []


## WebGL cannot apply the full directional model. Carry just one channel
## from the first (sky mean) volume. The neutral green channel is a proxy
## for the strength of the sky, not an estimate of the colour of the sun.
static func sky_mean(data: Data) -> PackedByteArray:
	var n := data.size.x * data.size.y * data.size.z
	if data.pictures.size() == n:
		return data.pictures
	var mean := PackedByteArray()
	mean.resize(n)
	for i in n:
		mean[i] = data.pictures[4 * i + 1]
	return mean


## The two numbers a browser gets for every point: sky_mean, and how far the light there comes from above.
static func sky_and_height(data: Data) -> PackedByteArray:
	var n := data.size.x * data.size.y * data.size.z
	if data.pictures.size() == 2 * n:
		return data.pictures
	var both := PackedByteArray()
	both.resize(2 * n)
	for i in n:
		both[2 * i] = data.pictures[4 * i + 1]
		both[2 * i + 1] = data.pictures[4 * (n + i) + 1]
	return both


static func file(place: int) -> String:
	return "res://assets/light/%s.res" % PLACES[place]


static func save_sky(folder: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	for place in PLACES.size():
		var bake := load(file(place)) as Data
		if bake == null:
			return false
		var compact := Data.new()
		compact.low = bake.low
		compact.wide = bake.wide
		compact.size = bake.size
		compact.pictures = sky_and_height(bake)
		if ResourceSaver.save(compact, folder.path_join(PLACES[place] + ".res"), ResourceSaver.FLAG_COMPRESS) != OK:
			return false
	return true


## A single linear lookup for compatibility mode, at the original 50 cm
## spacing. Keep the texture alive while the scene changes.
static var _sky: ImageTexture3D


static func bind_sky(place := 0) -> void:
	if DisplayServer.get_name() == "headless" or not ResourceLoader.exists(file(place)):
		return
	if _sky == null or _place != place:
		var bake := load(file(place)) as Data
		if bake == null:
			return
		var extent := bake.size
		var values := sky_and_height(bake)
		var stride := extent.x * extent.y * 2
		var planes: Array[Image] = []
		for z in extent.z:
			planes.append(Image.create_from_data(extent.x, extent.y, false, Image.FORMAT_RG8, values.slice(z * stride, (z + 1) * stride)))
		var tex := ImageTexture3D.new()
		if tex.create(Image.FORMAT_RG8, extent.x, extent.y, extent.z, false, planes) != OK:
			return
		_sky = tex
		_place = place
		RenderingServer.global_shader_parameter_set("lane_low", bake.low)
		RenderingServer.global_shader_parameter_set("lane_wide", bake.wide)
	RenderingServer.global_shader_parameter_set("lane_sky_mean", _sky)
	RenderingServer.global_shader_parameter_set("lane_force", 1.0)


## Which of the two places somebody at `x` looks at.
static func place_at(x: float) -> int:
	return 1 if x > EASTWARD and ResourceLoader.exists(file(1)) else 0


## A browser has nothing to reckon for the eye. It only changes the picture when the story crosses over.
static func sky_from(x: float) -> void:
	if _place != place_at(x) and _sky != null:
		bind_sky(place_at(x))


static func wanted() -> bool:
	return not Settings.on_opengl() and DisplayServer.get_name() != "headless" and ResourceLoader.exists(FILE)


func _init() -> void:
	go_to(0)


## Takes the pictures of one of the PLACES. Its suns are asked for again by the next follow().
func go_to(place: int) -> void:
	if _data == null or _place != place:
		_pictures.clear()
		_data = load(file(place))
		_place = place
	RenderingServer.global_shader_parameter_set("lane_low", _data.low)
	RenderingServer.global_shader_parameter_set("lane_wide", _data.wide)
	RenderingServer.global_shader_parameter_set("lane_sky_mean", _picture(0, 0))
	RenderingServer.global_shader_parameter_set("lane_sky_way", _picture(0, 1))
	RenderingServer.global_shader_parameter_set("lane_force", force)
	_keys = Vector2i(-2, -2)


static func sun_of(look: String) -> int:
	return (SUN_OF_AMRITSAR if _place == 1 else SUN_OF).get(look, -1)


## One volume as a texture: 0 for the sky, 1 + n for a sun; its mean, or its direction.
static func _picture(volume: int, half: int) -> ImageTexture3D:
	var name := Vector2i(volume, half)
	if not _pictures.has(name):
		var many := _data.size
		var slice := many.x * many.y * 4
		var from := (volume * 2 + half) * slice * many.z
		var sheets: Array[Image] = []
		for z in many.z:
			sheets.append(Image.create_from_data(many.x, many.y, false, Image.FORMAT_RGBA8, _data.pictures.slice(from + z * slice, from + (z + 1) * slice)))
		var made := ImageTexture3D.new()
		made.create(Image.FORMAT_RGBA8, many.x, many.y, many.z, false, sheets)
		_pictures[name] = made
	return _pictures[name]


## The light Season shows now, on the way from one look to another.
func follow(now: Dictionary, a: String, b: String, u: float) -> void:
	_last = [now, a, b, u]
	var keys := Vector2i(sun_of(a), sun_of(b))
	if keys != _keys:
		_keys = keys
		for side in 2:
			if keys[side] >= 0:
				var name: String = ["lane_sun_a", "lane_sun_b"][side]
				RenderingServer.global_shader_parameter_set(name + "_mean", _picture(1 + keys[side], 0))
				RenderingServer.global_shader_parameter_set(name + "_way", _picture(1 + keys[side], 1))
		RenderingServer.global_shader_parameter_set("lane_tops", Vector3(_data.tops[0], _data.tops[1 + maxi(keys.x, 0)], _data.tops[1 + maxi(keys.y, 0)]))
	_mix = 1.0 if keys.x == keys.y else u
	var above := _light(now["above"])
	var level := _light(now["level"])
	var below := _light(now["below"])
	var level_below := _light((now["level"] as Color).lerp(now["below"], 0.4))
	var shade: float = now["shade"]
	var sums: Array[Vector3] = []
	for share: Array in [EVEN, UP, CURVE]:
		sums.append((above * share[0] + level * share[1] + level_below * share[2] + below * share[3]) * shade)
	_fill = sums[0]
	_sun = _light(now["light"]) * float(now["strength"])
	RenderingServer.global_shader_parameter_set("lane_fill_even", sums[0])
	RenderingServer.global_shader_parameter_set("lane_fill_up", sums[1])
	RenderingServer.global_shader_parameter_set("lane_fill_curve", sums[2])
	RenderingServer.global_shader_parameter_set("lane_sun_a", _sun * (1.0 - _mix) if keys.x >= 0 else Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("lane_sun_b", _sun * _mix if keys.y >= 0 else Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("lane_force", force)
	_open_the_eye()


## Where the child looks from. The eye gets used to a place by the place alone, so that a picture is the
## same however one came there, and nothing pumps when one turns round.
func look_from(place: Vector3) -> void:
	if place.distance_squared_to(_from) > 0.0025:
		_from = place
		if place_at(place.x) != _place:
			go_to(place_at(place.x))
			if not _last.is_empty():
				follow(_last[0], _last[1], _last[2], _last[3])
		_open_the_eye()


## So far that what is seen from here has, on the average, the light and the colour that were chosen for the
## shade: the bounce, and the sky behind the shader's shoulder, together make up _fill. The colours chosen
## by eye have the warmth of walls and earth in them already; without this it would be counted twice.
func _open_the_eye() -> void:
	var here := _seen_from(_from)
	var bounce := Vector3.ZERO
	for side in 2:
		if _keys[side] >= 0:
			var from := 3 * (1 + _keys[side])
			bounce += Vector3(here[from], here[from + 1], here[from + 2]) * (_mix if side == 1 else 1.0 - _mix)
	var left := (Vector3.ONE - bounce * _sun / _fill.max(Vector3.ONE * 0.0001)).clamp(Vector3.ONE * LEAST, Vector3.ONE)
	var share := left.dot(GREY)
	var open := Vector3(here[0], here[1], here[2]).max(Vector3.ONE * 0.01)
	gain = left / share / open * minf(share * SHOULDER / (1.0 + SHOULDER - share), WIDEST * open.dot(GREY))
	RenderingServer.global_shader_parameter_set("lane_gain", gain)


## Between the eight nearest places. Those inside a house do not count.
func _seen_from(place: Vector3) -> PackedFloat32Array:
	var wide := 3 * (1 + _data.suns.size())
	var many := _data.eyes_size
	var p := Vector3((place.x - _data.low.x) / 2.0 - 0.5, clampf((place.y - _data.low.y - 1.85) / 3.4, 0.0, 1.0), (place.z - _data.low.z) / 2.0 - 0.5)
	p = p.clamp(Vector3.ZERO, Vector3(many.x - 1.001, 1.0, many.z - 1.001))
	var sum := PackedFloat32Array()
	sum.resize(wide)
	var weight := 0.0
	for c in 8:
		var at := Vector3i(int(p.x) + (c & 1), mini(int(p.y) + (c >> 1 & 1), 1), int(p.z) + (c >> 2))
		var w := (1.0 - absf(p.x - at.x)) * maxf(1.0 - absf(p.y - at.y), 0.0) * (1.0 - absf(p.z - at.z))
		var from := (at.x + many.x * (at.z + many.z * at.y)) * wide
		if w <= 0.0 or _data.eyes[from] < 0.0:
			continue
		weight += w
		for k in wide:
			sum[k] += w * _data.eyes[from + k]
	if weight <= 0.0:
		sum[0] = 0.4
		sum[1] = 0.4
		sum[2] = 0.4
		return sum
	for k in wide:
		sum[k] /= weight
	return sum


static func _light(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)
