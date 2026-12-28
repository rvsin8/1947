extends Node3D
## Everything beyond the family's courtyard that the child can walk to: a dogleg lane about 3 m wide
## and 30 m long, the neighbour's room, the shelter, the corner shop, the dyers' lane behind it and
## the open ground where that comes out. North is -z.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const MeshKit := preload("res://scripts/core/mesh_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Door := preload("res://scripts/world/door.gd")
const Solid := preload("res://scripts/world/solid.gd")

const GROUND := -0.10
const WALL := 0.44
## Floor of the neighbour's room and of the shop, a step above the lane.
const ROOM_FLOOR := 0.02
const SHOP_FLOOR := 0.10

# Where things stand, for the story to use.
const HOME_DOOR := Vector3(-4.62, 0.0, 3.0)
const NEIGHBOUR_DOOR := Vector3(-8.24, 0.0, 4.4)
const DYERS_GATE := Vector3(-1.78, GROUND, -14.12)
const BAR_REST := Vector3(0, 1.10, 0.155)
const SOUTH_GATE := Vector3(-6.55, GROUND, 9.75)
const COUNTER := Vector3(7.62, 1.18, -12.2)
const SHELTER := Vector3(-9.55, GROUND, -1.5)

var home_door: Door
var neighbour_door: Door
var folded_paper: Node3D
var dyers_gate: Door
var gate_bar: Node3D
## The gate at the station end, and the bar across it.
var south_gate: Door
var south_bar: Node3D
## Somebody has nailed a board across it: from 17 August on.
var nailed: Node3D
var cart_road_edge: StaticBody3D
var field_edge: StaticBody3D
var shutter: Node3D
var shop_lamp: Node3D
var room_lamp: Node3D
## Things that are only there in one of the two months.
var july: Node3D
var august: Node3D


func build() -> void:
	july = _group("July")
	august = _group("August")
	_build_ground()
	_build_first_stretch()
	_build_neighbour()
	_build_second_stretch()
	_build_shop()
	_build_dyers_lane()
	_build_open_ground()
	set_month(false)


## Lights or puts out a lantern that has a glow.
func light(lamp: Node3D, on: bool) -> void:
	(lamp.get_node("Glow") as OmniLight3D).visible = on


## Shows July's or August's things.
func set_month(is_august: bool, solid := true) -> void:
	july.visible = not is_august
	august.visible = is_august
	gate_bar.position = DYERS_GATE + BAR_REST
	gate_bar.rotation = Vector3.ZERO
	nailed.visible = false
	south_gate.swing(false, 0.0)
	south_bar.visible = true
	if solid:
		harden([july, august])
	shutter.visible = is_august
	folded_paper.visible = false


## Only what can be seen can be bumped into.
static func harden(groups: Array[Node3D]) -> void:
	for group in groups:
		for body: StaticBody3D in group.find_children("*", "StaticBody3D", true, false):
			body.process_mode = Node.PROCESS_MODE_INHERIT if group.visible else Node.PROCESS_MODE_DISABLED


func _group(title: String) -> Node3D:
	var n := Node3D.new()
	n.name = title
	add_child(n)
	return n


func put(asset: String, at: Vector3, turn_deg := 0.0, params := {}, parent: Node3D = self) -> Node3D:
	var made := AssetFactory.create(asset, params)
	made.position = at
	made.rotation_degrees.y = turn_deg
	parent.add_child(made)
	return made


# ---------------------------------------------------------------- walls

## A wall from `a` to `b` on the plan (x, z). It faces the right-hand side of someone walking that way.
func wall(a: Vector2, b: Vector2, tall: float, params := {}) -> void:
	var way := (b - a).normalized()
	var turn := atan2(-way.y, way.x)
	var middle := (a + b) * 0.5
	var length := a.distance_to(b)
	# Each wall starts elsewhere in the plaster, so that neighbours do not share their cracks.
	var p := {"size": Vector3(length + 0.10, tall - GROUND, WALL), "shift": Vector2(fposmod(a.x * 0.83 + a.y * 0.37, 3.0), 0)}
	p.merge(params, true)
	put("wall", Vector3(middle.x, GROUND, middle.y), rad_to_deg(turn), p)
	var here := Transform3D(Basis(Vector3.UP, turn), Vector3(middle.x, 0, middle.y))
	var from := -length * 0.5
	for o: Array in p.get("openings", []):
		if o[0] == "way":
			_block(here, from, float(o[1]) - 0.55, 0.0, tall)
			_block(here, float(o[1]) - 0.55, float(o[1]) + 0.55, 2.0, tall)
			from = float(o[1]) + 0.55
		elif o[0] == "shop":
			_block(here, from, float(o[1]) - 1.2, 0.0, tall)
			_block(here, float(o[1]) - 1.2, float(o[1]) + 1.2, 0.0, AssetFactory.SHOP_COUNTER)
			_block(here, float(o[1]) - 1.2, float(o[1]) + 1.2, 2.3, tall)
			_block(here, float(o[1]) - 1.2, float(o[1]) + 1.2, AssetFactory.SHOP_COUNTER, 2.3, Solid.Layer.EDGE)
			from = float(o[1]) + 1.2
	_block(here, from, length * 0.5, 0.0, tall)


func _block(here: Transform3D, from: float, to: float, low: float, high: float, layer := Solid.Layer.WORLD) -> void:
	if to - from < 0.02:
		return
	var foot := low - (0.4 if low == 0.0 else 0.0)
	Solid.masonry(self, here * Vector3((from + to) * 0.5, (foot + high) * 0.5, 0), Vector3(to - from, high - foot, WALL), here.basis.get_euler().y, layer)


## A flat-roofed house whose body stops the child.
func house(at: Vector2, turn_deg: float, params: Dictionary) -> void:
	var size: Vector3 = params["size"]
	put("house", Vector3(at.x, GROUND - 0.02, at.y), turn_deg, params)
	Solid.masonry(self, Vector3(at.x, size.y * 0.5, at.y), size, deg_to_rad(turn_deg))


## Something solid to stand in the way: its look, and a box as big as `size`.
func thing(asset: String, at: Vector3, turn_deg: float, size: Vector3, params := {}, parent: Node3D = self) -> Node3D:
	var made := put(asset, at, turn_deg, params, parent)
	Solid.box(parent, at + Vector3(0, size.y * 0.5, 0), size, deg_to_rad(turn_deg))
	return made


## Flat roof over a room: beams, a mud slab, a low parapet.
func _roof(low: Vector2, high: Vector2, y: float) -> void:
	var size := high - low
	put("room_roof", Vector3((low.x + high.x) * 0.5, y, (low.y + high.y) * 0.5), 0.0, {"size": size})


# ---------------------------------------------------------------- the parts

func _build_ground() -> void:
	put("lane_floor", Vector3(-6.45, GROUND, -1.95), 0.0, {"size": Vector2(3.2, 23.7), "drain": 1.05})
	put("lane_floor", Vector3(0.0, GROUND, -12.1), 90.0, {"size": Vector2(4.1, 16.0), "drain": -1.55})
	put("lane_floor", Vector3(-9.6, GROUND, -1.5), 0.0, {"size": Vector2(3.3, 4.2)})
	put("lane_floor", Vector3(-1.78, GROUND, -17.6), 0.0, {"size": Vector2(2.7, 7.2)})
	put("lane_floor", Vector3(6.0, GROUND, -22.7), 90.0, {"size": Vector2(4.2, 21.4)})
	Solid.box(self, Vector3(0, GROUND - 0.5, 0), Vector3(120, 1.0, 120))


## From the south gate up past the courtyard to the bend.
func _build_first_stretch() -> void:
	home_door = _door(HOME_DOOR, 90.0)
	_step(Vector3(-5.12, GROUND, 3.0), -90.0)
	# The west side, going north.
	wall(Vector2(-8.12, 9.9), Vector2(-8.12, 7.0), 2.7)
	wall(Vector2(-8.12, 2.2), Vector2(-8.12, 0.6), 2.35)
	wall(Vector2(-7.9, 0.6), Vector2(-11.2, 0.6), 2.2)
	wall(Vector2(-11.2, 0.8), Vector2(-11.2, -3.8), 2.0)
	wall(Vector2(-11.2, -3.6), Vector2(-7.9, -3.6), 2.2)
	wall(Vector2(-8.12, -3.6), Vector2(-8.12, -5.6), 2.5)
	house(Vector2(-11.15, -8.6), 0.0, {"near": true, "size": Vector3(6.2, 3.5, 6.4), "mumti": Vector2(-1.4, -1.2),
			"openings": {MeshKit.RIGHT: [["door", 0.9], ["window", -1.5]]}, "beams": [MeshKit.RIGHT]})
	wall(Vector2(-8.12, -11.6), Vector2(-8.12, -14.3), 2.9)

	# The gate at the station end, kept shut.
	put("gate_frame", SOUTH_GATE, 180.0, {"wide": 2.5})
	south_gate = Door.new()
	south_gate.position = SOUTH_GATE + Vector3(0, 0, 0.02)
	add_child(south_gate)
	south_gate.setup("gate_leaf", 1.22, 2.3, 98.0)
	south_bar = put("bar", SOUTH_GATE + Vector3(0, 1.10, -0.14), 180.0, {"long": 2.3})
	for s: float in [-1.0, 1.0]:
		Solid.box(self, SOUTH_GATE + Vector3(s * 1.36, 1.4, 0), Vector3(0.28, 3.0, 0.3))

	# Shade beside the lane, with a rope bed to sit on.
	put("shelter", SHELTER, 90.0, {"size": Vector2(3.2, 2.5)})
	for x: float in [-1.25, 1.25]:
		for z: float in [-1.6, 0.0, 1.6]:
			Solid.post(self, SHELTER + Vector3(x, 0, z), 0.07, 2.2)
	thing("manji", SHELTER + Vector3(-0.35, 0, 0.0), 90.0, Vector3(1.95, 0.45, 1.05), {"high": 0.40})
	for jar: Array in [[-7.55, -4.25, "jar", 1.08], [-7.62, -4.92, "round", 1.0], [-10.75, -3.0, "jar", 1.0], [-10.80, 0.12, "round", 1.0], [-5.55, -6.9, "jar", 1.12], [-5.52, -7.55, "wide", 1.0]]:
		_jar(Vector3(jar[0], GROUND, jar[1]), jar[2], jar[3])
	thing("plinth", Vector3(-5.46, GROUND, -5.6), 90.0, Vector3(1.9, 0.42, 0.5), {"size": Vector3(1.9, 0.42, 0.5)})
	put("stick_bundle", Vector3(-5.36, GROUND, 6.4), 270.0)
	put("ladder", Vector3(-5.62, GROUND, 8.6), 90.0, {"length": 3.3}).rotation_degrees.z = 11.0
	thing("loose_planks", Vector3(-7.86, GROUND, 8.4), 90.0, Vector3(0.7, 1.4, 0.35))
	var line := put("cloth_line", Vector3(-6.5, 0.55, -8.2), 0.0, {"long": 2.7, "high": 2.0, "cloths": [["turmeric", 0.75, 0.72, 0.55], ["quilt", 1.75, 0.9, 0.62]]}, july)
	line.name = "OverheadCloths"
	# August: the bed is tipped over, the papers are down, the jars are broken up for the road.
	put("newspaper", SHELTER + Vector3(1.35, 0.03, 0.9), 24.0, {"flat": true}, august)
	put("newspaper", Vector3(-6.4, GROUND + 0.02, -6.4), -50.0, {"flat": true, "wide": 0.55}, august)
	put("newspaper", Vector3(-3.1, GROUND + 0.02, -11.2), 110.0, {"flat": true, "wide": 0.58}, august)


func _jar(at: Vector3, shape: String, k: float, parent: Node3D = self) -> void:
	put("ghara", at, at.x * 40.0, {"shape": shape, "scale": k}, parent)
	var tall := {"jar": 0.73, "round": 0.45, "wide": 0.27}
	var fat := {"jar": 0.28, "round": 0.22, "wide": 0.18}
	Solid.post(parent, at, float(fat[shape]) * k, float(tall[shape]) * k)


## One room across the lane from the courtyard, behind a door that makes no sound.
func _build_neighbour() -> void:
	var tall := 3.0
	wall(Vector2(-8.12, 7.0), Vector2(-8.12, 2.2), tall, {"openings": [["way", 0.2]], "beams": true})
	wall(Vector2(-7.9, 2.2), Vector2(-12.9, 2.2), tall, {"openings": []})
	wall(Vector2(-12.68, 2.2), Vector2(-12.68, 7.0), tall)
	wall(Vector2(-12.9, 7.0), Vector2(-7.9, 7.0), tall)
	# Limewash inside.
	for side: Array in [[Vector2(-12.42, 6.74), Vector2(-12.42, 2.46)], [Vector2(-12.4, 2.46), Vector2(-8.36, 2.46)], [Vector2(-8.36, 6.74), Vector2(-12.4, 6.74)]]:
		_lining(side[0], side[1], 2.72)
	_roof(Vector2(-12.9, 2.0), Vector2(-7.9, 7.2), tall)
	put("courtyard_floor", Vector3(-10.4, ROOM_FLOOR, 4.6), 0.0, {"size": Vector2(4.3, 4.5), "crumbs": 26})
	Solid.box(self, Vector3(-10.35, ROOM_FLOOR - 0.25, 4.6), Vector3(4.6, 0.5, 4.5))
	_step(Vector3(-7.72, GROUND, 4.4), 90.0)
	neighbour_door = _door(NEIGHBOUR_DOOR, -90.0)
	# The loose rail on the outside of the right leaf holds the papers.
	folded_paper = AssetFactory.create("newspaper",{"wide":.46,"tall":.33,"held":true})
	neighbour_door.hang(folded_paper,1,Vector3(.328,1.02,.024))
	folded_paper.scale = Vector3(.5,.82,.13)
	folded_paper.rotation_degrees.z = -4.5
	thing("manji", Vector3(-11.35, ROOM_FLOOR, 5.98), 0.0, Vector3(1.95, 0.45, 1.05), {"high": 0.40, "spread": true})
	thing("manji", Vector3(-11.85, ROOM_FLOOR, 3.75), 90.0, Vector3(1.95, 0.45, 1.05), {"high": 0.40})
	_jar(Vector3(-8.85, ROOM_FLOOR, 6.35), "jar", 1.0)
	_jar(Vector3(-9.45, ROOM_FLOOR, 6.42), "round", 1.0)
	put("stool", Vector3(-9.35, ROOM_FLOOR, 2.95), 12.0)
	room_lamp = put("lantern", Vector3(-9.35, ROOM_FLOOR + 0.285, 2.95), 30.0, {"stand": true, "lit": true})
	glow(room_lamp, 1.15, 6.5, 0.22)


## The inside face of a room's wall, from `a` to `b`, facing the right-hand side.
func _lining(a: Vector2, b: Vector2, tall: float) -> void:
	var way := (b - a).normalized()
	var middle := (a + b) * 0.5
	put("lining", Vector3(middle.x, 0.0, middle.y), rad_to_deg(atan2(-way.y, way.x)), {"size": Vector2(a.distance_to(b), tall)})


func _door(at: Vector3, turn_deg: float) -> Door:
	var door := Door.new()
	door.position = at
	door.rotation_degrees.y = turn_deg
	add_child(door)
	door.setup("door_leaf", 0.535, 1.98)
	return door


## A doorstep and an unseen ramp, so that nobody trips over the sill.
func _step(at: Vector3, turn_deg: float) -> void:
	put("doorstep", at, turn_deg)
	var ramp := Solid.box(self, at + Vector3(0, -0.05, 0), Vector3(1.3, 0.20, 0.95), deg_to_rad(turn_deg))
	ramp.rotate_object_local(Vector3.RIGHT, 0.11)


## A warm light in a lantern; out until light() or its `visible` says otherwise.
func glow(at: Node3D, strength: float, reach: float, height := 0.16) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "Glow"
	light.position = Vector3(0, height, 0)
	light.light_color = Color(1.0, 0.70, 0.36)
	light.light_energy = strength
	light.omni_range = reach
	light.omni_attenuation = 1.3
	Settings.fit_shadows(light)
	light.shadow_bias = 0.06
	light.visible = false
	at.add_child(light)
	# The lantern's own bars and handle would throw huge shadows.
	for part: MeshInstance3D in at.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return light


## From the bend east to the shop.
func _build_second_stretch() -> void:
	house(Vector2(-5.58, -16.62), 90.0, {"near": true, "size": Vector3(5.2, 3.0, 5.05), "eave": true, "beams": [MeshKit.LEFT],
			"openings": {MeshKit.LEFT: [["window", -1.3], ["door", 0.6]], MeshKit.FRONT: []}})
	house(Vector2(2.6, -17.6), 0.0, {"near": true, "size": Vector3(6.2, 3.5, 6.4), "mumti": Vector2(-1.4, -1.2),
			"openings": {MeshKit.FRONT: [["door", 0.8], ["window", -1.4]]}, "beams": [MeshKit.FRONT]})
	wall(Vector2(5.6, -14.32), Vector2(12.2, -14.32), 3.3)
	wall(Vector2(12.2, -10.12), Vector2(5.0, -10.12), 3.3)
	thing("plinth", Vector3(-6.6, GROUND, -13.72), 0.0, Vector3(1.5, 0.42, 0.55), {"size": Vector3(1.5, 0.42, 0.55)})
	thing("plinth", Vector3(1.0, GROUND, -14.08), 0.0, Vector3(2.0, 0.42, 0.6), {"size": Vector3(2.0, 0.42, 0.6)})
	thing("plinth", Vector3(-1.5, GROUND, -10.36), 0.0, Vector3(2.6, 0.38, 0.5), {"size": Vector3(2.6, 0.38, 0.5)})
	for jar: Array in [[4.75, -14.02, "jar", 1.1], [5.32, -13.95, "round", 1.0], [6.25, -10.62, "jar", 1.12], [5.62, -10.55, "jar", 0.95]]:
		_jar(Vector3(jar[0], GROUND, jar[1]), jar[2], jar[3])
	for sack: Array in [[7.05, -10.72, 0.60, 0.24], [7.10, -13.78, 0.58, 0.25], [6.62, -13.92, 0.50, 0.21]]:
		put("sack", Vector3(sack[0], GROUND, sack[1]), 0.0, {"tall": sack[2], "fat": sack[3], "n": sack[0]}, july)
		Solid.post(july, Vector3(sack[0], GROUND, sack[1]), sack[3], sack[2])
	put("cloth_line", Vector3(2.6, 0.62, -12.2), 90.0, {"long": 3.9, "high": 2.1, "slack": 0.14, "cloths": [["indigo", 1.0, 0.95, 0.62], ["madder", 2.3, 1.0, 0.70]]}, july)

	# The dyers' gate. Everyone thinks its bar is fixed.
	put("gate_frame", DYERS_GATE, 0.0, {"wide": 2.28, "hooks": true})
	dyers_gate = Door.new()
	dyers_gate.position = DYERS_GATE + Vector3(0, 0, -0.02)
	add_child(dyers_gate)
	dyers_gate.setup("gate_leaf", 1.12, 2.3, 96.0)
	gate_bar = put("bar", DYERS_GATE + BAR_REST, 0.0, {"long": 2.2})
	nailed = put("nailed_board", DYERS_GATE + BAR_REST + Vector3(0.04, 0.02, 0.060))


func _build_shop() -> void:
	var tall := 3.3
	wall(Vector2(7.92, -14.32), Vector2(7.92, -10.12), tall, {"openings": [["shop", 0.02]], "beams": true})
	wall(Vector2(12.0, -14.32), Vector2(12.0, -10.12), tall)
	_roof(Vector2(7.7, -14.54), Vector2(12.22, -9.9), tall)
	put("courtyard_floor", Vector3(9.95, SHOP_FLOOR, -12.2), 0.0, {"size": Vector2(3.7, 3.8), "crumbs": 20})
	put("shop_inside", Vector3(11.74, SHOP_FLOOR, -12.2), -90.0, {"wide": 3.5, "scales": 0.95})
	for sack: Array in [[8.75, -13.75, 0.62, 0.25], [9.35, -13.80, 0.55, 0.23], [8.70, -10.62, 0.58, 0.24]]:
		put("sack", Vector3(sack[0], SHOP_FLOOR, sack[1]), 0.0, {"tall": sack[2], "fat": sack[3], "n": sack[0]})
	var size := Vector2(2.44, 1.18)
	shutter = put("shutter", Vector3(7.72, AssetFactory.SHOP_COUNTER + 0.02, -12.2), -90.0, {"size": size})
	shop_lamp = put("lantern", Vector3(8.9, 2.62, -11.35), 0.0, {"lit": true})
	glow(shop_lamp, 1.4, 4.6, -0.24)


## Behind the gate: dyers' cloth hung to dry across the way, and vats along the wall.
func _build_dyers_lane() -> void:
	wall(Vector2(-4.7, -19.0), Vector2(-4.7, -24.9), 2.9)
	house(Vector2(-1.2, -28.0), 270.0, {"near": true, "size": Vector3(6.6, 4.6, 6.8), "mumti": Vector2(0.9, 1.1),
			"openings": {MeshKit.RIGHT: [["door", 1.4], ["window", -1.5]]}, "beams": [MeshKit.RIGHT]})
	wall(Vector2(2.1, -24.75), Vector2(5.6, -24.75), 2.6)
	house(Vector2(8.05, -27.2), 0.0, {"near": true, "size": Vector3(5.2, 3.0, 5.0), "eave": true, "beams": [MeshKit.FRONT],
			"openings": {MeshKit.FRONT: [["window", -1.2], ["door", 0.9]]}})
	wall(Vector2(10.5, -24.75), Vector2(14.5, -24.75), 2.6)
	house(Vector2(17.4, -28.0), 0.0, {"near": true, "size": Vector3(6.2, 3.5, 6.4), "mumti": Vector2(-1.4, -1.2),
			"openings": {MeshKit.FRONT: [["window", 1.6], ["window", -1.4]]}, "beams": [MeshKit.FRONT]})
	wall(Vector2(7.9, -20.6), Vector2(5.5, -20.6), 2.7)
	house(Vector2(12.1, -18.0), 180.0, {"near": true, "size": Vector3(8.8, 3.3, 5.4), "mumti": Vector2(-2.7, -0.4),
			"openings": {MeshKit.FRONT: [["window", -2.8], ["door", 0.4], ["window", 2.6]]}, "beams": [MeshKit.FRONT]})
	# Lines strung from wall to wall across the alley, then across the lane beyond the corner.
	var hung: Array = [
		[Vector3(-1.78, 0, -16.4), 0.0, 2.5, 2.42, [["indigo", 0.62, 0.95, 1.55], ["quilt", 1.86, 0.80, 0.95]]],
		[Vector3(-1.78, 0, -18.7), 0.0, 2.5, 2.42, [["madder", 1.90, 0.95, 1.60], ["turmeric", 0.70, 0.80, 0.90]]],
		[Vector3(2.4, 0, -22.7), 90.0, 4.0, 2.45, [["indigo", 0.75, 1.15, 1.60], ["leaf", 2.10, 0.95, 0.85], ["indigo", 3.30, 0.95, 1.62]]],
		[Vector3(5.3, 0, -22.7), 90.0, 4.0, 2.45, [["madder", 0.70, 1.05, 1.62], ["quilt", 1.95, 0.90, 0.80], ["madder", 3.20, 1.05, 1.62]]],
		[Vector3(8.6, 0, -22.7), 90.0, 4.0, 2.45, [["turmeric", 1.0, 1.35, 1.58], ["indigo", 2.75, 1.0, 0.92]]],
		[Vector3(12.0, 0, -22.7), 90.0, 4.0, 2.45, [["quilt", 0.8, 1.10, 1.50], ["leaf", 3.0, 1.35, 1.50]]],
	]
	for h: Array in hung:
		put("cloth_line", h[0], h[1], {"long": h[2], "high": h[3], "slack": 0.12, "cloths": h[4]})
	for v: Array in [[-3.95, -23.6, Color(0.09, 0.13, 0.32)], [-3.95, -21.9, Color(0.36, 0.09, 0.07)], [0.3, -24.1, Color(0.09, 0.13, 0.32)], [3.6, -24.05, Color(0.62, 0.42, 0.10)], [6.6, -21.35, Color(0.36, 0.09, 0.07)], [11.6, -24.0, Color(0.10, 0.20, 0.13)]]:
		put("vat", Vector3(v[0], GROUND, v[1]), v[0] * 50.0, {"dye": v[2]})
		Solid.post(self, Vector3(v[0], GROUND, v[1]), 0.46, 0.55)
	put("stick_bundle", Vector3(9.8, GROUND, -24.3), 0.0)
	_jar(Vector3(14.6, GROUND, -21.1), "jar", 1.1)


## Past the last houses: a cart road under trees, where people are waiting for first light.
func _build_open_ground() -> void:
	put("tree", Vector3(24.6, GROUND, -24.4), 40.0, {"tall": 8.6, "spread": 3.5, "seed": 1})
	put("tree", Vector3(27.5, GROUND, -13.8), 200.0, {"tall": 6.8, "spread": 2.9, "seed": 2})
	Solid.post(self, Vector3(24.6, GROUND, -24.4), 0.3, 3.0)
	thing("cart", Vector3(22.4, GROUND, -21.6), 118.0, Vector3(1.8, 1.4, 2.8))
	thing("cart", Vector3(23.6, GROUND, -14.6), 62.0, Vector3(1.8, 1.4, 2.8))
	for b: Array in [[21.2, -19.9, 0.27, "madder"], [21.7, -19.5, 0.22, "khes"], [22.3, -15.9, 0.26, "indigo"], [18.9, -23.9, 0.24, "turmeric"]]:
		put("bundle", Vector3(b[0], GROUND + 0.02, b[1]), b[0] * 90.0, {"size": b[2], "cloth": b[3]})
	thing("trunk", Vector3(19.7, GROUND, -23.8), 8.0, Vector3(0.95, 0.75, 0.55))
	# Unseen edges. The last one lies across the cart road, which can be opened.
	for e: Array in [[Vector3(25.4, 1, -18.5), Vector3(0.4, 4, 16)], [Vector3(20.5, 1, -24.9), Vector3(12, 4, 0.4)],
			[Vector3(16.9, 1, -13.9), Vector3(0.4, 4, 3.4)], [Vector3(21.0, 1, -12.4), Vector3(10, 4, 0.4)]]:
		cart_road_edge = Solid.box(self, e[0], e[1], 0.0, Solid.Layer.EDGE)
		if field_edge == null:
			field_edge = cart_road_edge
