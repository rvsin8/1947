extends Node3D
## Local origin at the centre of the child's open palm, in metres.
const Craft := preload("res://scripts/world/detail/craft.gd")
var palm: Node3D
var sister: Node3D
var counted := 0
var _answer_motion: Tween

# Paired knuckle and tip angles for the four contacts, from index to little.
const CONTACTS := [
	[Vector3(0.789, -0.018, 1.213), Vector3(0.997, 0.020, -0.250)],
	[Vector3(0.830, 0.014, 1.364), Vector3(1.085, -0.238, -0.193)],
	[Vector3(0.859, 0.084, 1.403), Vector3(1.093, -0.486, -0.174)],
	[Vector3(0.843, 0.154, 1.316), Vector3(1.044, -0.798, -0.168)],
]


func _hand(side: float, skin: Color, cuff: Color) -> Node3D:
	var k := Craft.new()
	k.rod("cloth", Vector3(0, -0.41, 0), Vector3(0, -0.071, 0), 0.032, cuff, 16)
	k.ring("cloth", Vector3(0, -0.079, 0), Vector3.UP, 0.032, 0.002, Color("d9ab73"))
	k.rod("matt", Vector3(0, -0.074, 0), Vector3(0, -0.017, 0), 0.021, skin, 16)
	k.lump("matt", Vector3.ZERO, Vector3(0.075, 0.089, 0.034), skin, 20)
	k.lump("matt", Vector3(-0.017 * side, -0.01, 0.007), Vector3(0.038, 0.054, 0.029), skin, 16)
	var base := k.hang(self, "Palm" if side > 0 else "Sister", 0, false)
	for i in 5:
		var radius := 0.007 if i == 3 else (0.010 if i == 4 else 0.008)
		var length: float = [0.068, 0.074, 0.07, 0.055, 0.057][i]
		var start := Vector3(side * (i - 1.5) * 0.016, 0.027 if i != 3 else 0.021, 0)
		if i == 4:
			start = Vector3(-0.024 * side, -0.012, 0.009)
		var finger := _bone(base, "Digit%d" % i, length * 0.53, radius, skin)
		finger.position = start
		var tip := _bone(finger, "Tip", length * 0.47, radius * 0.90, skin)
		tip.position.y = length * 0.53
		tip.rotation.x = 0.12
	return base


func _bone(parent: Node3D, title: String, length: float, radius: float, skin: Color) -> Node3D:
	var k := Craft.new()
	k.rod("matt", Vector3.ZERO, Vector3.UP * length, radius, skin, 12)
	for y in [0.0, length]:
		k.lump("matt", Vector3(0, y, 0), Vector3.ONE * radius * 2.04, skin, 12)
	return k.hang(parent, title, 0, false)


func raise_hand(camera: Camera3D) -> void:
	name = "Counting"
	camera.add_child(self)
	palm = _hand(1, Color("b97651"), Color("466874"))
	position.z = -0.28 * tan(deg_to_rad(35)) / tan(deg_to_rad(camera.fov * 0.5))
	var light := OmniLight3D.new()
	light.position = Vector3(-0.14, 0.18, 0.115)
	light.omni_range = 0.42
	light.light_energy = 0.16
	light.light_color = Color("e1ecff")
	add_child(light)
	_spread(0.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_method(_spread, 0.0, 1.0, 0.85)


func _spread(t: float) -> void:
	position.y = lerpf(-0.34, -0.026, t)
	palm.rotation.z = lerpf(-0.38, -0.09, t)
	for i in 5:
		var digit := palm.get_node("Digit%d" % i) as Node3D
		digit.rotation.z = [0.21, 0.045, -0.12, -0.34, 0.96][i] * t
		digit.rotation.x = 0.44 * (1.0 - t)


func answer(choice: String) -> void:
	if choice == "little":
		sister = _hand(-1, Color("bf805d"), Color("ab5142"))
		sister.scale = Vector3.ONE * 0.8
	_hold(0.0)
	_answer_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_answer_motion.tween_method(_hold, 0.0, 1.0, 0.95)


func _hold(t: float) -> void:
	if sister == null:
		var thumb := palm.get_node("Digit4") as Node3D
		thumb.rotation.z = lerpf(0.96, -1.16, t)
		thumb.rotation.x = 0.49 * t + 0.46 * sin(PI * t)
		thumb.get_node("Tip").rotation.x = lerpf(0.12, -0.39, t)
		return
	palm.position.x = -0.04 * t
	sister.position = Vector3(lerpf(0.29, 0.042, t), lerpf(-0.19, 0.031, t), -0.005)
	sister.rotation.z = 0.46
	for i in 5:
		var digit := sister.get_node("Digit%d" % i) as Node3D
		digit.rotation.z = [-0.14, -0.04, 0.05, 0.27, -0.66][i]
		digit.rotation.x = [0.87, 0.91, 0.82, 0.04, 0.48][i]
		digit.get_node("Tip").rotation.x = [1.12, 1.12, 1.12, 1.55 * t, 0.47][i]
	palm.get_node("Digit3/Tip").rotation.x = 0.12 + 1.70 * t


func _bend(angles: Vector3, i: int) -> void:
	var digit := palm.get_node("Digit%d" % i) as Node3D
	digit.rotation = Vector3(angles.x, 0, angles.y)
	digit.get_node("Tip").rotation.x = angles.z


func goodnight() -> void:
	if _answer_motion.is_running():
		await _answer_motion.finished
	var sequence := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var previous := Vector3(0.49, -1.16, -0.39)
	for i in 4:
		var rest := Vector3(0, [0.21, 0.045, -0.12, -0.34][i], 0.12)
		var finger: Vector3 = CONTACTS[i][0]
		var thumb: Vector3 = CONTACTS[i][1]
		var duration := 0.48 if i == 0 else 0.28
		sequence.tween_method(_bend.bind(4), previous, thumb, duration)
		sequence.parallel().tween_method(_bend.bind(i), rest, finger, duration)
		sequence.tween_callback(func() -> void: counted += 1)
		sequence.tween_interval(0.16)
		sequence.tween_method(_bend.bind(i), finger, rest, 0.25)
		previous = thumb
	sequence.tween_method(_bend.bind(4), previous, Vector3(0, 0.96, 0.12), 0.42)
	await sequence.finished


func lower() -> void:
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "position:y", -0.36, 0.58).finished
	queue_free()


## The same hand the sister counts in Amritsar. Point below the thread so the
## player can still distinguish all five stitches from either side of the line.
func point_at_mend(camera: Camera3D, lane_side: bool) -> void:
	name = "MiddleStitch"
	camera.add_child(self)
	palm = _hand(-1, Color("b97651"), Color("466874"))
	palm.name = "Palm"
	palm.rotation.y = PI
	rotation = Vector3(-0.18, 0.0, 0.32)
	for i in 5:
		var digit := palm.get_node("Digit%d" % i) as Node3D
		digit.rotation.x = [0.05, 0.55, 0.67, 0.74, 0.55][i]
		digit.rotation.z = [0.0, 0.02, 0.04, 0.08, -0.62][i]
		digit.get_node("Tip").rotation.x = [0.04, 1.38, 1.42, 1.44, 0.38][i]
	var target := Vector3(0, 0.025 if lane_side else 0.013, -0.50 if lane_side else -0.41)
	var tip := palm.get_node("Digit0/Tip") as Node3D
	var offset := to_local(tip.to_global(Vector3.UP * 0.032))
	var rest := target - basis * offset
	position = rest + Vector3(0.12, -0.31, 0.08)
	var reach := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reach.tween_property(self, "position", rest, 0.68)
	reach.tween_property(self, "position", rest + Vector3(0.002, 0.003, -0.005), 0.4)


## Her thumb and index finger meet on opposite sides of the middle fingertip.
func take_middle() -> void:
	sister = _hand(-1, Color("bf805d"), Color("ab5142"))
	sister.scale = Vector3.ONE * 0.8
	sister.rotation.x = PI
	sister.rotate_object_local(Vector3.BACK, 0.68)
	_middle(0.0)
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_method(_middle, 0.0, 1.0, 0.68).finished


func release_middle() -> void:
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_method(_middle, 1.0, 0.0, 0.52).finished
	sister.queue_free()
	sister = null


func _middle(t: float) -> void:
	var held := smoothstep(0.73, 1.0, t)
	var tip := palm.get_node("Digit1/Tip") as Node3D
	tip.rotation.x = 0.12 + held * 0.12
	var contact := to_local(tip.to_global(Vector3.UP * 0.033))
	var pinch := sister.basis * Vector3(0.024, 0.0425, 0.04125)
	sister.position = contact - pinch + Vector3(0.24, 0.26, 0.0) * (1.0 - t)
	for i in 5:
		var digit := sister.get_node("Digit%d" % i) as Node3D
		digit.rotation.x = [0.80, 1.21, 1.31, 1.4, 0.1 + held * 0.21][i]
		digit.get_node("Tip").rotation.x = [1.10, 1.55, 1.51, 1.46, 0.0][i]
