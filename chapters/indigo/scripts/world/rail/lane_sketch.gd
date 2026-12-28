extends RefCounted
## A drawing on a scrap of wrapping paper. Camera-local metres, with the ink
## on the front face and the loose piece sliding over it.
const Craft := preload("res://scripts/world/detail/craft.gd")
const INK := Color(0.062, 0.044, 0.033)
const BLUE := Color(0.032, 0.12, 0.19)
const LEAF := Color(0.085, 0.19, 0.09)


static func _line(kit: Craft, path: Array, colour := INK) -> void:
	var stroke := []
	for point: Vector2 in path:
		stroke.append(Vector3(point.x, point.y, 2.0) * 0.001)
	kit.wire("matt", stroke, 0.00083, colour, 5)


static func lift(camera: Camera3D, coin: bool) -> Node3D:
	var kit := Craft.new(195)
	kit.steady = true
	kit.box("matt", Vector3.ZERO, Vector3(0.224, 0.138, 0.0016), Color(0.86, 0.65, 0.37))
	# Two doorways face each other across the lane. Leave gaps for the thresholds.
	for s in [-1, 1]:
		_line(kit, [Vector2(16*s,-10),Vector2(17*s,-41),Vector2(74*s,-40),Vector2(73*s,27),Vector2(15*s,29),Vector2(16*s,8)])
		_line(kit, [Vector2(16*s,8),Vector2(31*s,14)], BLUE)
		_line(kit, [Vector2(12*s,-62),Vector2(13*s,-35),Vector2(12*s,-14)])
		_line(kit, [Vector2(12*s,12),Vector2(10*s,57)])
	_line(kit, [Vector2(47,11),Vector2(46,-19),Vector2(65,-18),Vector2(66,11),Vector2(47,11)])
	for i in 5:
		_line(kit, [Vector2(48,8-i*5),Vector2(65,5-i*5)], BLUE)
	_line(kit, [Vector2(83,12),Vector2(86,32),Vector2(78,40)])
	_line(kit, [Vector2(85,26),Vector2(95,39)])
	for spot in [Vector2(77,42),Vector2(94,42),Vector2(86,50)]:
		kit.ring("matt", Vector3(spot.x, spot.y, 2.0)*0.001, Vector3.BACK, 0.010, 0.0012, LEAF, 13)
	var paper := kit.hang(camera, "TheLane", 0.0, false)
	var piece := Craft.new(47)
	piece.steady = true
	if coin:
		piece.rod("brassware", Vector3.ZERO, Vector3(0,0,0.002), 0.012, Color.WHITE, 48)
		piece.ring("brassware", Vector3(0,0,0.002), Vector3.BACK, 0.0106, 0.00075, Color.WHITE, 32)
	else:
		piece.lump("matt", Vector3.ZERO, Vector3(0.013,0.012,0.012), Color(0.53,0.22,0.055), 14, 0.12)
		piece.lump("matt", Vector3(0.004,0.004,0.002), Vector3(0.005,0.005,0.006), Color(0.72,0.41,0.13), 9)
	var token := piece.hang(paper, "Token", 0.0, false)
	token.position = Vector3(-0.052,-0.045,0.008)
	paper.position = Vector3(0,-0.25,-0.32)
	paper.rotation_degrees = Vector3(-8, 6, -5)
	paper.create_tween().set_trans(Tween.TRANS_SINE).tween_property(paper, "position:y", 0.003, 0.42)
	return paper


static func place(paper: Node3D, tree: bool) -> void:
	var piece := paper.get_node("Token")
	var move := paper.create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(piece, "position", Vector3(0.0,0.0,0.008), 0.36)
	move.tween_property(piece, "position", Vector3(0.023,0.0,0.008), 0.22)
	if tree:
		move.tween_property(piece, "position", Vector3(0.080,0.019,0.008), 0.42)
