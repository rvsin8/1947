extends Node3D
## The family's quarter as a part of old Lahore: tall brick houses close over a narrow lane, timber bays
## leaning out of the upper rooms, a bazaar with shops let into the ground floors, lanes paved with brick.
##
## It changes what the quarter looks like and nothing else. Every new storey stands on a house or behind a
## wall that was already in the way; below 2.1 m nothing stands out further than a hand from where a
## child is stopped anyway (tests/map_slice). Heights were reckoned so that the July sun still falls into
## the courtyard as before: west of it no roof is higher than its own wall's shade allows (WEST_LIMIT), and
## nothing to the east was raised, because there the sun of 13 August comes up.
##
## LahoreStage adds tasks() after detail/dress.gd and before its last step. See docs/map-dec28.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Mason := preload("res://scripts/world/old_city/mason.gd")
const Fabric := preload("res://scripts/world/old_city/fabric.gd")
const Skins := preload("res://scripts/world/old_city/skins.gd")
const Katra := preload("res://scripts/world/old_city/katra.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Settings := preload("res://scripts/core/settings.gd")
const LaneAir := preload("res://scripts/world/old_city/lane_air.gd")
const Gather := preload("res://scripts/world/gather.gd")

const GROUND := -0.10
## The top of the courtyard's west wall is 2.7 m high at x -4.5. In July the sun stands 36 degrees high in
## the west-south-west; over the face of the houses across the lane this is as high as a roof may be
## before it takes light from the yard.
const WEST_LIMIT := 5.80

# How each wall of lane.gd is finished: middle on the plan, towards the lane, behind.
const WALLS: Array = [
	[Vector2(-8.12, 8.45), ["lahori_lime", Fabric.ROSE]], [Vector2(-8.12, 1.40), ["lahori", Fabric.BARE]],
	[Vector2(-9.55, 0.60), ["lahori_lime", Fabric.LIME]], [Vector2(-11.20, -1.50), ["lahori_lime", Fabric.OCHRE]], [Vector2(-9.55, -3.60), ["lahori_lime", Fabric.LIME]],
	[Vector2(-8.12, -4.60), ["lahori", Fabric.BARE]], [Vector2(-8.12, -12.95), ["lahori_lime", Fabric.ROSE]],
	[Vector2(-8.12, 4.60), ["lahori_lime", Fabric.CREAM]],
	[Vector2(8.90, -14.32), ["lahori", Fabric.BARE]], [Vector2(8.60, -10.12), ["lahori_lime", Fabric.CREAM]], [Vector2(7.92, -12.22), ["lahori_lime", Fabric.OCHRE]],
	[Vector2(-4.70, -21.95), ["lahori_lime", Fabric.ROSE]], [Vector2(3.85, -24.75), ["lahori_lime", Fabric.OCHRE]], [Vector2(12.50, -24.75), ["lahori", Fabric.BARE]], [Vector2(6.70, -20.60), ["lahori", Fabric.BARE]],
]
# Of the streets behind (STREETS in lahore_stage.gd): how many storeys are put on a house, by its number.
# Nothing between north-east and south-east of the yard: the morning comes from there.
const RAISED := {1: 1, 2: 1, 3: 1, 5: 1, 6: 1, 7: 2, 8: 1, 11: 1, 12: 1, 13: 2, 14: 1, 20: 1, 21: 0, 22: 2, 23: 1, 24: 1, 25: 0, 26: 2}

## In a browser, fewer triangles than this in a part of the town join another part.
const LITTLE := 6000

var stage: Node3D
## The streets behind and those beyond them share their pieces.
var _streets: Mason


func tasks(world: Node3D) -> Array[Callable]:
	stage = world
	name = "OldCity"
	world.add_child(self)
	return [_skin_lane, _skin_home, _west_side, _bazaar_north, _bazaar_south, _bazaar_end, _dyers, _quarter, _beyond, _wires, _kept, _lanes]


## The bottom middle of one of the fronts listed in fronts.gd.
static func _foot(f: Array) -> Transform3D:
	return Fronts.front(f) * Transform3D(Basis.IDENTITY, Vector3(0, -float(f[2].y) * 0.5, 0))


# ---------------------------------------------------------------- what already stands there

func _skin_lane() -> void:
	var kit := Mason.new(5101)
	for piece: Node3D in stage.lane.get_children():
		var made: Array = piece.get_meta("made_of", [])
		if made.is_empty() or not made[0] in ["wall", "house"]:
			continue
		var spot := Vector2(piece.position.x, piece.position.z)
		if made[0] == "wall":
			var skin: Array = ["lahori", Fabric.BARE]
			for w: Array in WALLS:
				if spot.distance_to(w[0]) < 0.7:
					skin = w[1]
			Skins.wall(kit, piece, piece.transform, skin, ["lahori_kept", Fabric.LIME * 0.9])
		elif spot.distance_to(Fronts.WEST_HOUSE[0]) < 0.3:
			Skins.house(kit, piece, piece.transform, {-1: ["lahori", Fabric.BARE]}, {"top": "none", "seen": [Mason.FRONT, Mason.BACK]})
		elif spot.distance_to(Fronts.BEND_HOUSE[0]) < 0.3:
			Skins.house(kit, piece, piece.transform, {-1: ["lahori_lime", Fabric.SKY]}, {"top": "none", "seen": []})
		elif spot.distance_to(Fronts.LANE_HOUSE[0]) < 0.3:
			Skins.house(kit, piece, piece.transform, {-1: ["lahori_lime", Fabric.CREAM]}, {"top": "none", "seen": []})
		else:
			var low := spot.distance_to(Fronts.DYERS_LOW[0]) < 0.3 or spot.distance_to(Fronts.DYERS_EAST[0]) < 0.3
			var skin: Array = ["lahori_lime", Fabric.SAGE] if spot.distance_to(Fronts.DYERS_WEST[0]) < 0.3 else (["lahori_lime", Fabric.CREAM] if low else ["lahori", Fabric.BARE])
			Skins.house(kit, piece, piece.transform, {-1: skin}, {"top": "none" if low else "grilles", "seen": [Mason.FRONT, Mason.RIGHT, Mason.LEFT]})
	kit.hang(self, "LaneWalls")


## The family's own house. Inside, limewash over a red band, mended every year; outside, brick.
func _skin_home() -> void:
	var kit := Mason.new(5102)
	var court: Node3D = stage.get_node("Courtyard")
	# A shade below the white of their clothes: in this yard people are the brightest thing.
	var inside: Array = ["lahori_home", Fabric.LIME * 0.74]
	for piece: Node3D in court.get_children():
		var made: Array = piece.get_meta("made_of", [])
		if made.is_empty() or not made[0] in ["wall", "house"]:
			continue
		if made[0] == "house" and piece.position.z < 0.0:
			# The two north rooms turn their back on the bazaar, and have shops let into it.
			Skins.house(kit, piece, piece.transform, {Mason.FRONT: inside, Mason.BACK: ["lahori", Fabric.BARE], Mason.LEFT: ["lahori", Fabric.BARE], -1: ["lahori", Fabric.BARE]},
					{"top": "solid", "thick": 0.32, "mumti": true, "seen": [Mason.LEFT, Mason.FRONT], "holes": {Mason.BACK: SHOPS.map(func(s: Array) -> Rect2: return s[0])}})
		elif made[0] == "house":
			Skins.house(kit, piece, piece.transform, {Mason.FRONT: inside, -1: ["lahori_lime", Fabric.LIME]}, {"top": "solid", "thick": 0.32, "seen": [Mason.FRONT, Mason.RIGHT, Mason.LEFT]})
		elif piece.position.x < 0.0:
			Skins.wall(kit, piece, piece.transform, inside, ["lahori_lime", Fabric.LIME], true, true)
		else:
			# court_finish.gd still limes this one by its niche: it keeps its own piece.
			var own := Mason.new(5103)
			var p: Dictionary = made[1].duplicate()
			p["size"] = (p["size"] as Vector3) - Vector3(0, 0.07, 0)
			var holes: Array = p["openings"].map(func(o: Array) -> Rect2: return AssetFactory._opening_rect(o, p["size"].y))
			Skins._wall_box(own, Transform3D.IDENTITY, p["size"], p, holes, inside, inside)
			Skins.strip(piece, ["parapet", "beam", "twig", "band"])
			var plaster := piece.get_node("wall") as MeshInstance3D
			plaster.mesh = own.meshes()["lahori_home"]
			plaster.material_override = Fabric.of("lahori_home")
			kit.set_at(piece.transform, func() -> void:
				kit.coping(-4.76, 4.76, 3.560, 0.32, -0.02)
				# The course stops where the washing hangs over the wall.
				for run: Array in [[-4.6, 0.62], [1.92, 4.6]]:
					kit.set_at(Mason.place((run[0] + run[1]) * 0.5, 0, 0.25), func() -> void: kit.cornice(float(run[1]) - float(run[0]), 2.94))
				for x: float in [-3.35, -2.35]:
					_ventilator(kit, Vector3(x, 2.30, 0.25), Vector2(0.52, 0.40)))
	_home_fronts(kit)
	kit.hang(self, "Home")


## A clay grille high up in a wall, to let the heat out.
static func _ventilator(kit: Mason, at: Vector3, size: Vector2) -> void:
	kit.set_at(Transform3D(Basis.IDENTITY, at), func() -> void:
		kit.quad("dark", Transform3D.IDENTITY, [Vector3(-size.x * 0.5, 0, 0.004), Vector3(size.x * 0.5, 0, 0.004), Vector3(size.x * 0.5, size.y, 0.004), Vector3(-size.x * 0.5, size.y, 0.004)])
		kit.quad("lattice", Transform3D.IDENTITY, [Vector3(-size.x * 0.5, 0, 0.022), Vector3(size.x * 0.5, 0, 0.022), Vector3(size.x * 0.5, size.y, 0.022), Vector3(-size.x * 0.5, size.y, 0.022)], Color(0.42, 0.20, 0.12))
		for s: float in [-1.0, 1.0]:
			kit.soft_box("band", Mason.place(s * (size.x * 0.5 + 0.02), size.y * 0.5, 0.016), Vector3(0.05, size.y + 0.09, 0.045), {"edge": 0.0, "color": Mason.CLAY})
			kit.soft_box("band", Mason.place(0, size.y * 0.5 + s * (size.y * 0.5 + 0.02), 0.016), Vector3(size.x + 0.09, 0.05, 0.05), {"edge": 0.0, "color": Mason.CLAY}))


## Boards that shade the doors and windows of the yard, and a row of little arches along the roof.
func _home_fronts(kit: Mason) -> void:
	kit.set_at(Mason.face(Vector3(0, 0, -4.5), 0.0), func() -> void:
		# The ladder leans on the wall between the two hoods.
		for h: Array in [[2.0, 2.35, 2.98], [-1.42, 1.50, 2.78]]:
			kit.set_at(Mason.place(h[0], 0, 0), func() -> void:
				kit.brackets(float(h[1]) - 0.35, float(h[2]) - 0.12, 0.50, Mason.TEAK, 2)
				kit.hood(h[1], h[2], 0.66, Mason.TEAL * 0.82))
		for i in 11:
			var x := -4.5 + i * 0.90
			if absf(x - 1.05) > 0.75 and absf(x + 0.15) > 0.42:
				kit.arch_panel(x, 3.52, Vector2(0.62, 0.38), Mason.CLAY, Fabric.LIME * 0.80)
		_ventilator(kit, Vector3(-3.55, 2.42, 0.0), Vector2(0.60, 0.42)))
	kit.set_at(Mason.face(Vector3(0, 0, 4.5), 180.0), func() -> void:
		for h: Array in [[1.7, 2.25, 2.80], [-1.9, 1.40, 2.74]]:
			kit.set_at(Mason.place(h[0], 0, 0), func() -> void:
				kit.brackets(float(h[1]) - 0.35, float(h[2]) - 0.12, 0.44, Mason.TEAK, 2)
				kit.hood(h[1], h[2], 0.58, Mason.TEAK * 1.5)))
	# The door to the lane, seen from the lane: brick piers, a cusped arch in lime, a shelf for the lamp.
	kit.set_at(Mason.face(Vector3(-4.94, 0, 3.0), -90.0), func() -> void:
		for s: float in [-1.0, 1.0]:
			kit.pilaster(s * 0.80, GROUND, 2.36, 0.24, "lahori", Fabric.BARE, 0.045)
		kit.soft_box("band", Mason.place(0, 2.40, 0.035), Vector3(1.98, 0.075, 0.13), {"edge": 0.0, "color": Mason.CLAY})
		kit.relieving_arch(0, 2.10, 1.30, 0.20, 0.13)
		# Limewash rubbed on by hand round the doorway, as before a feast.
		for s: float in [-1.0, 1.0]:
			kit.arch_panel(s * 1.32, 1.32, Vector2(0.40, 0.62), Mason.CLAY, Fabric.LIME * 1.1))


# ---------------------------------------------------------------- the lane

func _west_side() -> void:
	var kit := Mason.new(5201)
	# By the south gate: a narrow house with one little domed bay.
	kit.set_at(Mason.face(Vector3(-7.92, 0, 8.45), 90.0), func() -> void:
		kit.cornice(2.95, 2.58)
		var up := kit.storey(Mason.place(0, 2.62, 0), Vector3(2.92, 2.50, 3.0), "lahori_lime", Fabric.ROSE, [Rect2(0.62, 0.70, 0.56, 1.0)])
		_windows(kit, up, Mason.OXBLOOD, [[Vector2(158, 34), "bars"]])
		kit.set_at(Mason.place(-0.48, 3.22, 0), func() -> void: kit.jharokha(1.12, 1.42, Mason.OXBLOOD, Fabric.ROSE.lerp(Fabric.LIME, 0.5)))
		kit.cornice(2.95, 4.98)
		kit.parapet(2.92, 5.10, 0.60, "lahori_lime", Fabric.ROSE))
	# The neighbour's: a long bay of shutters over her door.
	kit.set_at(Mason.face(Vector3(-7.92, 0, 4.60), 90.0), func() -> void:
		var wide := 4.76
		kit.cornice(wide, 2.90)
		var up := kit.storey(Mason.place(0, 2.96, 0), Vector3(wide, 2.16, 4.7), "lahori_lime", Fabric.CREAM, [Rect2(-2.08, 0.52, 0.54, 0.96), Rect2(1.66, 0.52, 0.54, 0.96)])
		_windows(kit, up, Mason.TEAL, [[Vector2(166, 150), "blind"], [Vector2(20, 160), "bars"]])
		kit.set_at(Mason.place(0.02, 3.16, 0), func() -> void: kit.bukharcha(Vector2(2.72, 1.60), 4, Mason.TEAL, [Vector2(0, 0), Vector2(150, 24), Vector2(0, 0), Vector2(62, 138)]))
		kit.cornice(wide, 5.02, false)
		kit.parapet(wide, 5.10, 0.60, "lahori_lime", Fabric.CREAM)
		# Her door: carved boards over it, against the sun and the rain.
		kit.set_at(Mason.place(0.2, 0, 0.02), func() -> void:
			for s: float in [-1.0, 1.0]:
				kit.pilaster(s * 0.86, GROUND, 2.34, 0.22, "lahori", Fabric.BARE, 0.040)
			kit.brackets(1.62, 2.66, 0.44, Mason.OCHRE_WOOD, 2)
			kit.hood(1.95, 2.80, 0.56, Mason.OCHRE_WOOD)
			kit.arch_panel(1.62, 0.92, Vector2(0.72, 1.16), Mason.CLAY, Fabric.SKY, "lahori_lime")
			kit.painted_vase(Vector3(1.62, 1.00, 0.018), 0.62, Color(0.250, 0.060, 0.040), Color(0.420, 0.115, 0.060))
			_ventilator(kit, Vector3(-1.62, 2.18, 0.0), Vector2(0.50, 0.34))))
	# The tall brick house where the lane bends: a balcony of cast iron over the red door.
	kit.set_at(_foot(Fronts.WEST_HOUSE), func() -> void:
		var wide := 6.40
		for x: float in [-3.06, -0.32, 3.06]:
			kit.pilaster(x, 0.02, 3.34, 0.26, "lahori_kept", Fabric.LIME)
		kit.cornice(wide, 3.40, true, 0.06)
		kit.set_at(Mason.place(0.90, 3.64, 0), func() -> void: kit.balcony(2.10, Color(0.050, 0.075, 0.066)))
		kit.blind(Vector2(1.9, 0.72), Vector3(0.90, 5.98, 0.70), Color(0.98, 0.84, 0.60), 0.06)
		for s: float in [-1.0, 1.0]:
			kit.rod("painted", Vector3(0.90 + s * 0.96, 4.44, 0.58), Vector3(0.90 + s * 0.96, 6.02, 0.66), 0.018, Mason.TEAK)
		kit.cornices(Mason.place(0, 0, 0), Vector3(wide, 0, 6.1), 3.40, [Mason.LEFT], true, 0.03))
	# Its upper floors throw no shadow. They would put the whole bazaar in the shade for the walk home, when
	# the sun stands fifteen degrees high, and that strip of light on the green door is older than this house.
	var tall := Mason.new(5204)
	tall.set_at(_foot(Fronts.WEST_HOUSE), func() -> void:
		var wide := 6.40
		var body := Vector3(wide, 0, 6.1)
		var up := tall.storey(Mason.place(0, 3.36, 0), Vector3(wide, 2.70, 6.1), "lahori", Fabric.BARE, [Rect2(0.42, 0.30, 0.96, 1.92), Rect2(-2.76, 0.80, 0.66, 1.18), Rect2(-1.56, 0.80, 0.66, 1.18), Rect2(2.06, 0.80, 0.60, 1.18)])
		_windows(tall, up, Mason.OXBLOOD, [[Vector2(152, 118), "cloth"], [Vector2(162, 154), "bars"], [Vector2(8, 160), "bars"], [Vector2(150, 150), "blind"]])
		tall.cornices(Mason.place(0, 0, 0), body, 6.04, [Mason.FRONT, Mason.RIGHT, Mason.LEFT], true, 0.03)
		var top := tall.storey(Mason.place(0, 6.04, -0.02), Vector3(wide, 2.20, 6.06), "lahori", Fabric.BURNT, [Rect2(-2.42, 0.60, 0.72, 1.06), Rect2(-0.36, 0.60, 0.72, 1.06), Rect2(1.70, 0.60, 0.72, 1.06)])
		_windows(tall, top, Mason.OXBLOOD, [[Vector2(0, 0), "bars"], [Vector2(160, 150), "bars"], [Vector2(150, 0), "blind"]])
		for x: float in [-3.06, -1.03, 1.03, 3.06]:
			tall.pilaster(x, 6.20, 8.16, 0.22, "lahori_kept", Fabric.LIME, 0.04)
		tall.cornices(Mason.place(0, 0, 0), body, 8.14, [Mason.FRONT, Mason.LEFT])
		tall.parapet(wide, 8.24, 0.78, "lahori", Fabric.BURNT)
		# The side that everybody sees who comes up the lane.
		tall.set_at(Mason.place(-wide * 0.5, 0, -3.05) * Mason.face(Vector3.ZERO, -90.0), func() -> void:
			for x: float in [-2.86, 0.0, 2.86]:
				tall.pilaster(x, 3.56, 8.10, 0.24, "lahori_kept", Fabric.LIME, 0.045)
			for w: Array in [[-1.44, 4.86, Vector2(156, 148)], [1.44, 4.86, Vector2(0, 160)], [-1.44, 7.16, Vector2(0, 0)], [1.44, 7.16, Vector2(150, 158)]]:
				tall.flat_window(Vector2(w[0], w[1]), Vector2(0.66, 1.10), Mason.OXBLOOD, w[2])
			tall.parapet(5.7, 8.24, 0.78, "lahori", Fabric.BURNT)))
	if tall.coarse:
		# In a browser its curtains and blinds are drawn with its shutters.
		tall._fewer_kinds()
		tall.instead([["cloth", "painted", Color.WHITE], ["cane", "painted", Color(0.55, 0.42, 0.26)], ["matt", "painted", Color.WHITE]])
	tall.hang(self, "TallHouse", 0.0, false)
	# Behind the shelter, where the men sit: three niches somebody's grandfather had painted.
	kit.set_at(Mason.face(Vector3(-10.98, 0, -1.5), 90.0), func() -> void:
		for i in 3:
			kit.arch_panel((i - 1) * 1.28, 0.52, Vector2(0.98, 1.14), Mason.CLAY, [Fabric.ROSE, Fabric.SKY, Fabric.ROSE][i], "lahori_lime")
			kit.painted_vase(Vector3((i - 1) * 1.28, 0.62, 0.018), 0.72, [Color(0.055, 0.120, 0.130), Color(0.250, 0.060, 0.040), Color(0.055, 0.120, 0.130)][i], [Color(0.620, 0.470, 0.200), Color(0.420, 0.115, 0.060), Color(0.620, 0.470, 0.200)][i]))
	# The side of the family's north rooms, towards the lane.
	kit.set_at(Mason.face(Vector3(-5.20, 0, -7.30), -90.0), func() -> void:
		for x: float in [-2.66, 0.0, 2.66]:
			kit.pilaster(x, GROUND, 3.22, 0.26, "lahori_kept", Fabric.LIME, 0.045)
		for s: float in [-1.0, 1.0]:
			kit.arch_panel(s * 1.33, 0.86, Vector2(1.34, 1.42), Mason.CLAY, Fabric.LIME, "lahori_lime")
			_ventilator(kit, Vector3(s * 1.33, 2.52, 0.0), Vector2(0.62, 0.38)))
	# Behind the shelter and over the low walls: the backs of other people's houses.
	for h: Array in [[Vector3(-14.6, 0, -2.6), 90.0, Vector3(5.6, 5.6, 5.0), "lahori_lime", Fabric.SKY, Mason.BLUE], [Vector3(-12.9, 0, -13.6), 90.0, Vector3(4.6, 6.8, 5.0), "lahori", Fabric.BARE, Mason.GREEN]]:
		kit.set_at(Mason.face(h[0], h[1]), func() -> void: _plain_front(kit, h[2], h[3], h[4], h[5]))
	kit.hang(self, "WestSide")


## Fills the openings of a storey: [how its leaves stand, what is behind the bars].
static func _windows(kit: Mason, made: Dictionary, paint: Color, list: Array, arched := true) -> void:
	for i in list.size():
		kit.opening(made, i)
	kit.set_at(made["front"], func() -> void:
		for i in list.size():
			kit.window(made["holes"][i], paint, list[i][0], list[i][1], arched))


## A house seen over other roofs: storeys, shutters and a parapet, without what only a neighbour would see.
static func _plain_front(kit: Mason, size: Vector3, kind: String, tint: Color, paint: Color) -> void:
	kit.storey(Transform3D.IDENTITY, size, kind, tint)
	var floors := maxi(1, roundi(size.y / 2.6))
	var across := maxi(2, roundi(size.x / 1.5))
	for f in floors:
		var y := size.y * (f + 0.34) / floors
		if f > 0:
			kit.cornice(size.x, size.y * f / floors, false)
		for i in across:
			var x := (i + 0.5) / across * size.x - size.x * 0.5
			if f == 0 and i == 0:
				continue
			kit.soft_box("dark", Mason.place(x, y + 0.5, 0.0), Vector3(0.62, 1.0, 0.03), {"edge": 0.0, "skip": [Mason.BACK]})
			kit.set_at(Mason.place(x, y + 0.5, 0.0), func() -> void:
				kit.leaves(Vector2(0.64, 1.0), paint, Vector2([0.0, 156.0, 22.0][(i + f) % 3], [164.0, 0.0, 150.0][(i * 2 + f) % 3]), false, 0.03)
				kit.soft_box("band", Mason.place(0, -0.54, 0.04), Vector3(0.84, 0.06, 0.13), {"edge": 0.0, "color": Mason.CLAY})
				kit.soft_box("band", Mason.place(0, 0.55, 0.03), Vector3(0.80, 0.09, 0.10), {"edge": 0.0, "color": Mason.CLAY}))
	kit.cornice(size.x, size.y - 0.10, not kit.coarse)
	kit.parapet(size.x, size.y, 0.66, kind, tint)


# ---------------------------------------------------------------- the bazaar

const CLOTHS: Array = [Color(0.300, 0.050, 0.032), Color(0.052, 0.080, 0.205), Color(0.500, 0.270, 0.050), Color(0.110, 0.180, 0.070), Color(0.520, 0.430, 0.300), Color(0.350, 0.090, 0.150), Color(0.060, 0.170, 0.180), Color(0.560, 0.500, 0.400)]
## Openings in the back of the family's north rooms, measured from the middle of that wall (x runs west):
## [opening, its paint].
const SHOPS: Array = [[Rect2(0.36, 0.42, 2.28, 1.98), Mason.GREEN], [Rect2(-2.46, 0.42, 1.80, 1.98), Mason.OXBLOOD], [Rect2(-4.52, 0.0, 1.04, 2.02), Mason.BLUE]]


## Where the lane turns, the eye meets the blue house. Then the dyers' gate with a room built over it, and
## the long cream house with Noor's window, which stays just where it was.
func _bazaar_north() -> void:
	var kit := Mason.new(5301)
	kit.set_at(_foot(Fronts.BEND_HOUSE), func() -> void:
		var wide := 5.05
		for x: float in [-2.40, 2.40]:
			kit.pilaster(x, 0.02, 2.86, 0.24, "lahori", Fabric.BARE)
		kit.cornice(wide, 2.92, true, 0.05)
		var up := kit.storey(Mason.place(0, 2.86, 0), Vector3(wide, 2.78, 4.9), "lahori_lime", Fabric.SKY, [Rect2(1.42, 0.78, 0.68, 1.20)])
		_windows(kit, up, Mason.BLUE, [[Vector2(164, 140), "blind"]])
		kit.set_at(Mason.place(-0.74, 3.32, 0), func() -> void: kit.bukharcha(Vector2(3.20, 1.86), 5, Mason.BLUE, [Vector2(0, 0), Vector2(148, 30), Vector2(74, 132), Vector2(0, 0), Vector2(0, 150)], 0.64))
		kit.cornice(wide, 5.62, true, 0.03)
		var top := kit.storey(Mason.place(0, 5.62, -0.02), Vector3(wide, 2.32, 4.88), "lahori_lime", Fabric.SKY * 1.12, [Rect2(-1.98, 0.52, 0.74, 1.20), Rect2(-0.37, 0.52, 0.74, 1.20), Rect2(1.24, 0.52, 0.74, 1.20)])
		_windows(kit, top, Mason.BLUE, [[Vector2(0, 156), "bars"], [Vector2(150, 160), "cloth"], [Vector2(0, 0), "bars"]])
		kit.cornice(wide, 7.84)
		kit.parapet(wide, 7.94, 0.76, "lahori_lime", Fabric.SKY * 1.12)
		# A room on the roof for the hot months.
		kit.set_at(Mason.place(1.1, 7.92, -1.9), func() -> void: _plain_front(kit, Vector3(2.4, 2.2, 2.4), "lahori_lime", Fabric.LIME, Mason.BLUE)))
	# The room over the gate: joists, a floor, and one window that sees both ways.
	kit.set_at(Mason.face(Vector3(-1.78, 0, -13.98), 0.0), func() -> void:
		var wide := 2.55
		for i in 7:
			kit.soft_box("beam", Mason.place((i - 3) * 0.38, 2.92, -0.98), Vector3(0.10, 0.13, 1.94), {"edge": 0.0, "grain": Vector3.BACK, "color": kit.vary(0.16, Color(1.05, 0.95, 0.86))})
		kit.soft_box("timber", Mason.place(0, 3.00, -0.98), Vector3(wide, 0.05, 1.96), {"edge": 0.0, "color": Color(0.8, 0.74, 0.68)})
		var up := kit.storey(Mason.place(0, 3.02, 0.02), Vector3(wide, 2.30, 1.96), "lahori", Fabric.BARE, [Rect2(-0.44, 0.62, 0.88, 1.08)], [Mason.TOP])
		_windows(kit, up, Mason.GREEN, [[Vector2(156, 132), "cloth"]])
		kit.cornice(wide, 3.02, true)
		for s: float in [-1.0, 1.0]:
			kit.arch_panel(s * 0.90, 3.62, Vector2(0.44, 1.05), Mason.CLAY, Fabric.LIME)
		kit.cornice(wide, 5.24)
		kit.parapet(wide, 5.34, 0.62, "lahori", Fabric.BARE))
	kit.set_at(_foot(Fronts.LANE_HOUSE), func() -> void:
		for x: float in [-2.96, -0.55, 2.96]:
			kit.pilaster(x, 0.02, 3.34, 0.24, "lahori", Fabric.BARE)
		kit.cornice(6.2, 3.40, true, 0.05)
		var side := Mason.place(-1.935, 3.36, -0.10)
		var up := kit.storey(side, Vector3(2.33, 2.70, 3.4), "lahori_lime", Fabric.CREAM, [Rect2(-0.48, 0.26, 0.96, 1.92)])
		_windows(kit, up, Mason.GREEN, [[Vector2(140, 156), "cloth"]])
		kit.set_at(side * Mason.place(0, 0.28, 0), func() -> void: kit.balcony(1.62, Color(0.048, 0.085, 0.058), 0.56))
		kit.set_at(side, func() -> void: kit.cornice(2.36, 2.60, false))
		# The second floor stands a step back over both.
		var top := kit.storey(Mason.place(0, 6.02, -0.42), Vector3(6.18, 2.14, 4.0), "lahori", Fabric.BARE, [Rect2(-2.60, 0.46, 0.70, 1.12), Rect2(-1.08, 0.46, 0.70, 1.12), Rect2(0.42, 0.46, 0.70, 1.12), Rect2(1.92, 0.46, 0.70, 1.12)])
		_windows(kit, top, Mason.GREEN, [[Vector2(0, 0), "bars"], [Vector2(154, 160), "bars"], [Vector2(0, 148), "blind"], [Vector2(160, 0), "bars"]])
		kit.set_at(Mason.place(0, 0, -0.42), func() -> void:
			kit.cornice(6.18, 8.06)
			kit.parapet(6.18, 8.16, 0.76, "lahori", Fabric.BARE)))
	# Between that house and the corner shop: a shop that is shut for the day.
	kit.set_at(Mason.face(Vector3(6.70, 0, -14.10), 0.0), func() -> void:
		var r := Rect2(-0.62, 0.30, 1.30, 1.92)
		kit.soft_box("dark", Mason.place(r.get_center().x, r.get_center().y, 0.006), Vector3(r.size.x, r.size.y, 0.02), {"edge": 0.0})
		kit.planks(r.size, Vector3(r.get_center().x, r.position.y, 0.036), Mason.TEAL)
		for s: float in [-1.0, 1.0]:
			kit.soft_box("painted", Mason.place(r.get_center().x + s * 0.68, r.get_center().y, 0.040), Vector3(0.10, r.size.y + 0.05, 0.085), {"edge": 0.0, "grain": Vector3.UP, "color": Mason.TEAK})
		kit.soft_box("painted", Mason.place(r.get_center().x, r.end.y + 0.09, 0.050), Vector3(1.62, 0.17, 0.11), {"edge": 0.0, "grain": Vector3.RIGHT, "color": Mason.TEAK})
		kit.set_at(Mason.place(0.02, 0, 0), func() -> void: kit.awning(1.70, 2.86, 0.86, 0.36, Color(0.430, 0.330, 0.190), false)))
	kit.hang(self, "BazaarNorth")
	# Noor's room with its bay, exactly as fronts.gd puts it: the string between the two tins ends there.
	stage.get_node("Detail/UpperRooms").free()
	var noor := Mason.new(1850)
	noor.as_before = true
	noor.set_at(Fronts.front(Fronts.LANE_HOUSE) * Transform3D(Basis.IDENTITY, Vector3(1.05, Fronts.LANE_HOUSE[2].y * 0.5, -1.95)), func() -> void:
		Fronts._storey(noor, Vector3(3.6, 2.55, 3.3), Fronts.GREEN, true))
	var room := noor.hang(self, "NoorsRoom")
	for part: MeshInstance3D in room.get_children():
		if String(part.name) in ["wall", "parapet"]:
			part.mesh = Mason.washed(part.mesh, Fabric.CREAM)
			part.material_override = Fabric.of("lahori_lime")
			part.remove_from_group(Mason.SMALL)
			part.layers = 1


## The back of the family's rooms: a cloth shop, one that is half shut, and a side door.
func _bazaar_south() -> void:
	var kit := Mason.new(5302)
	kit.set_at(Mason.face(Vector3(0, 0, -10.10), 180.0), func() -> void:
		var wide := 10.4
		for x: float in [4.92, 2.98, 0.02, -0.38, -2.76, -4.92]:
			kit.pilaster(x, GROUND, 3.22, 0.20 if absf(x) < 1.0 else 0.26, "lahori_kept", Fabric.LIME, 0.045)
		kit.cornice(wide, 3.26, true, 0.04)
		for i in SHOPS.size():
			var r: Rect2 = SHOPS[i][0]
			var paint: Color = SHOPS[i][1]
			if i == 2:
				kit.set_at(Mason.place(r.get_center().x, 0, 0), func() -> void:
					kit.soft_box("dark", Mason.place(0, r.size.y * 0.5, -0.14), Vector3(r.size.x, r.size.y, 0.02), {"edge": 0.0})
					Fronts._panel_door(kit, r.size, paint, "arch")
					kit.soft_box("stone", Mason.place(0, -0.03, 0.05), Vector3(1.34, 0.10, 0.26), {"edge": 0.0, "color": Color(0.74, 0.66, 0.58)})
					kit.relieving_arch(0, 2.42, 1.36, 0.26, 0.14))
				continue
			kit.shop_room(r, 1.35, Fabric.SKY if i == 0 else Fabric.LIME)
			kit.shop_frame(r, paint)
		var cloth: Rect2 = SHOPS[0][0]
		kit.set_at(Mason.place(cloth.get_center().x, 0, 0.02), func() -> void: kit.awning(2.62, 2.98, 1.00, 0.42, Color(0.155, 0.200, 0.215)))
		# The next has put up most of his planks.
		var shut: Rect2 = SHOPS[1][0]
		kit.planks(shut.size - Vector2(0.14, 0.0), Vector3(shut.get_center().x, shut.position.y, -0.02), Mason.OXBLOOD, 0.50)
		# Through the gap: the chair he sits on when there are customers.
		kit.set_at(Mason.place(shut.end.x - 0.46, shut.position.y + 0.01, -0.62, Vector3(0, -24, 0)), func() -> void: kit.chair())
		kit.set_at(Mason.place(shut.get_center().x, 0, 0.02), func() -> void: kit.hood(2.10, 2.92, 0.74, Mason.OXBLOOD * 1.1, 0.24))
		# Over the shops: blind arches, whitened long ago.
		for x: float in [3.92, -3.02 - 1.0]:
			_ventilator(kit, Vector3(x, 2.66, 0.0), Vector2(0.56, 0.36))
		kit.arch_panel(3.94, 0.72, Vector2(1.22, 1.56), Mason.CLAY, Fabric.LIME, "lahori_lime"))
	# The wall beside the corner shop.
	kit.set_at(Mason.face(Vector3(6.45, 0, -10.34), 180.0), func() -> void:
		kit.cornice(2.5, 2.62, true)
		kit.arch_panel(0.10, 0.84, Vector2(1.30, 1.44), Mason.CLAY, Fabric.OCHRE, "lahori_lime"))
	# Sailcloth over the street, where the sun comes in longest. Clear of the string between the windows.
	kit.over_street(Vector3(-4.35, 4.02, -10.30), Vector3(-4.15, 4.62, -13.86), 1.70, 0.30, Color(0.400, 0.345, 0.260))
	kit.over_street(Vector3(5.75, 3.92, -10.36), Vector3(5.95, 4.50, -14.30), 1.45, 0.26, Color(0.250, 0.105, 0.080), true)
	kit.hang(self, "BazaarSouth")


## The corner shop closes the street: a bay in the sun over its awning, and a painted board without a word on it.
func _bazaar_end() -> void:
	var kit := Mason.new(5303)
	kit.set_at(Mason.face(Vector3(7.70, 0, -12.22), -90.0), func() -> void:
		var wide := 4.20
		for x: float in [-1.96, 1.96]:
			kit.pilaster(x, GROUND, 3.10, 0.24, "lahori", Fabric.BARE)
		kit.soft_box("painted", Mason.place(0.02, 2.98, 0.040), Vector3(2.72, 0.32, 0.045), {"edge": 0.0, "color": Mason.BLUE * 0.9, "grain": Vector3.RIGHT})
		for s: float in [-1.0, 1.0]:
			kit.soft_box("painted", Mason.place(0.02, 2.98 + s * 0.165, 0.060), Vector3(2.80, 0.040, 0.050), {"edge": 0.0, "color": Color(0.46, 0.27, 0.06), "grain": Vector3.RIGHT})
		for i in 7:
			kit.flower(Vector3(0.02 + (i - 3) * 0.37, 2.98, 0.070), 0.085 if i % 2 == 0 else 0.055, Color(0.62, 0.47, 0.20) if i % 2 == 0 else Color(0.42, 0.09, 0.05))
		kit.cornice(wide, 3.24, true, 0.05)
		var up := kit.storey(Mason.place(0, 3.18, 0), Vector3(wide, 2.80, 4.2), "lahori_lime", Fabric.OCHRE, [Rect2(-1.78, 0.82, 0.60, 1.16), Rect2(1.18, 0.82, 0.60, 1.16)])
		_windows(kit, up, Mason.TEAL, [[Vector2(160, 150), "bars"], [Vector2(0, 156), "blind"]])
		kit.set_at(Mason.place(0, 4.02, 0), func() -> void: kit.jharokha(1.50, 1.62, Mason.TEAL, Fabric.OCHRE.lerp(Fabric.LIME, 0.35), 0.62))
		kit.cornice(wide, 5.88)
		kit.parapet(wide, 5.98, 0.76, "lahori_lime", Fabric.OCHRE)
		kit.set_at(Mason.place(0.9, 5.96, -2.0), func() -> void: _plain_front(kit, Vector3(2.2, 2.2, 2.2), "lahori", Fabric.BARE, Mason.TEAL)))
	kit.hang(self, "BazaarEnd")


## What belongs to a season or to somebody: goods and washing in July; in August the planks are up and the
## lines are bare. The chairs stay.
func _kept() -> void:
	var july := Mason.new(5701)
	var back := Mason.face(Vector3(0, 0, -10.10), 180.0)
	var cloth: Rect2 = SHOPS[0][0]
	july.set_at(back, func() -> void:
		# The cloth merchant: bolts on the shelves, lengths hung out to be seen, a pad to sit on.
		for i in 3:
			july.bolts(cloth.position.x - 0.12, cloth.end.x + 0.12, lerpf(0.88, cloth.end.y - 0.22, i * 0.5) + 0.014, -1.18, CLOTHS)
		july.rod("reed", Vector3(cloth.position.x, 2.26, -0.10), Vector3(cloth.end.x, 2.26, -0.10), 0.014, Color(0.6, 0.52, 0.42), 5)
		for l: Array in [[0.60, 0.40, 1.30, 0], [1.02, 0.34, 0.95, 2], [2.12, 0.36, 1.10, 6], [2.46, 0.26, 1.36, 5]]:
			july.length_of_cloth(Vector3(l[0], 2.255, -0.10), l[1], l[2], CLOTHS[l[3]])
		july.soft_box("cloth", Mason.place(1.55, 0.475, -0.62), Vector3(1.50, 0.08, 0.72), {"edge": 0.0 if july.coarse else 0.03, "color": Color(0.56, 0.50, 0.40)})
		july.lump("cloth", Vector3(1.05, 0.60, -0.86), Vector3(0.50, 0.24, 0.26), Color(0.30, 0.06, 0.04), 10))
	# Children's things on a line between two upper windows, over everybody's heads.
	for line: Array in [[Vector3(-7.86, 4.46, 6.92), Vector3(-5.10, 3.96, 6.30), [[0.24, 0.98, Color(0.560, 0.500, 0.400)], [0.46, 0.80, Color(0.330, 0.090, 0.060)], [0.68, 0.92, Color(0.300, 0.340, 0.330)]]],
			[Vector3(-7.98, 5.10, -8.4), Vector3(-5.10, 4.30, -9.2), [[0.22, 1.00, Color(0.520, 0.360, 0.160)], [0.44, 0.74, Color(0.600, 0.540, 0.440)], [0.62, 0.70, Color(0.110, 0.180, 0.230)], [0.80, 0.86, Color(0.560, 0.500, 0.400)]]]]:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		july.slack("rope", a, b, 0.10, 0.006, Color.WHITE, 12)
		var along := (b - a).normalized()
		var turn := Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)).orthonormalized(), Vector3.ZERO)
		for s: Array in line[2]:
			var at := a.lerp(b, s[0]) - Vector3(0, 0.40 * float(s[0]) * (1.0 - float(s[0])), 0)
			july.set_at(Transform3D(turn.basis, at), func() -> void: july.shirt(s[1], s[2], 0.05))
	if july.coarse:
		july.instead([["timber", "matt", Color(0.220, 0.123, 0.063)], ["reed", "matt", Color(0.30, 0.22, 0.12)], ["sailcloth", "cloth", Color.WHITE], ["rope", "matt", Color(0.40, 0.31, 0.20)]])
	july.hang(stage.lane.july, "GoodsAndWashing")
	var august := Mason.new(5702)
	august.set_at(back, func() -> void: august.planks(cloth.size - Vector2(0.14, 0.0), Vector3(cloth.get_center().x, cloth.position.y, -0.02), Mason.GREEN))
	august.hang(stage.lane.august, "PlanksUp")
	var chairs := Mason.new(5703)
	# On the iron balcony at the bend; on the bench before the blue house; behind the dyers' window.
	chairs.set_at(_foot(Fronts.WEST_HOUSE) * Mason.place(0.36, 3.66, 0.30, Vector3(0, 38, 0)), func() -> void:
		chairs.chair()
		chairs.length_of_cloth(Vector3(0.0, 0.93, -0.30), 0.34, 0.46, Color(0.420, 0.330, 0.210)))
	chairs.set_at(Mason.place(-6.56, 0.322, -13.76, Vector3(0, 12, 0), 0.62), func() -> void: chairs.chair())
	chairs.hang(self, "EmptyChairs", 40.0)


# ---------------------------------------------------------------- the way out to the carts

func _dyers() -> void:
	var kit := Mason.new(5401)
	kit.set_at(_foot(Fronts.DYERS_WEST), func() -> void:
		kit.set_at(Mason.place(-0.1, 2.72, 0), func() -> void: kit.bukharcha(Vector2(1.90, 1.52), 3, Mason.OCHRE_WOOD, [Vector2(0, 0), Vector2(150, 140), Vector2(0, 28)], 0.52)))
	kit.set_at(_foot(Fronts.DYERS_LOW), func() -> void:
		var wide := 5.2
		kit.cornice(wide, 2.92, true)
		var up := kit.storey(Mason.place(0, 2.90, 0), Vector3(wide, 2.56, 4.8), "lahori_lime", Fabric.CREAM, [Rect2(-1.90, 0.56, 0.66, 1.14), Rect2(-0.33, 0.56, 0.66, 1.14), Rect2(1.24, 0.56, 0.66, 1.14)])
		_windows(kit, up, Mason.TEAL, [[Vector2(158, 162), "bars"], [Vector2(0, 0), "bars"], [Vector2(150, 24), "blind"]])
		kit.cornice(wide, 5.36)
		kit.parapet(wide, 5.46, 0.70, "lahori_lime", Fabric.CREAM))
	kit.set_at(_foot(Fronts.DYERS_EAST), func() -> void:
		var wide := 6.2
		kit.cornice(wide, 3.42, true)
		var up := kit.storey(Mason.place(0, 3.38, 0), Vector3(wide, 2.62, 6.2), "lahori_lime", Fabric.CREAM, [Rect2(-2.56, 0.58, 0.66, 1.14), Rect2(1.90, 0.58, 0.66, 1.14)])
		_windows(kit, up, Mason.GREEN, [[Vector2(0, 156), "bars"], [Vector2(160, 150), "bars"]])
		kit.set_at(Mason.place(0, 4.14, 0), func() -> void: kit.jharokha(1.34, 1.50, Mason.GREEN, Fabric.LIME))
		kit.cornice(wide, 5.90)
		kit.parapet(wide, 6.00, 0.72, "lahori_lime", Fabric.CREAM))
	# The backs of the bazaar's houses, towards the vats.
	kit.set_at(Mason.face(Vector3(2.60, 0, -20.80), 180.0), func() -> void:
		var wide := 6.2
		kit.cornice(wide, 3.32, true, 0.02)
		kit.parapet(wide, 3.42, 0.66, "lahori", Fabric.BARE)
		for x: float in [-2.94, 2.94]:
			kit.pilaster(x, GROUND, 3.28, 0.26, "lahori", Fabric.BARE, 0.045)
		kit.flat_window(Vector2(1.55, 2.08), Vector2(0.62, 0.92), Mason.GREEN, Vector2(160, 148))
		kit.flat_window(Vector2(-1.30, 2.08), Vector2(0.62, 0.92), Mason.GREEN, Vector2(0, 156))
		_ventilator(kit, Vector3(0.12, 2.42, 0.0), Vector2(0.54, 0.36)))
	kit.set_at(Mason.face(Vector3(-5.58, 0, -19.20), 180.0), func() -> void: kit.cornice(5.0, 2.72, true))
	kit.hang(self, "Dyers", 70.0)


## The streets behind: brick and lime there too, and more storeys, so that the family's sky is a city's.
func _quarter() -> void:
	_streets = Mason.new(5501)
	_streets.coarse = true
	var kit := _streets
	var town: Node3D = stage.get_node("Town")
	var paints: Array = [Mason.BLUE, Mason.GREEN, Mason.TEAL, Mason.OXBLOOD, Mason.TEAK]
	var number := 0
	for piece: Node in town.get_children():
		if piece is MultiMeshInstance3D and (piece as MultiMeshInstance3D).material_override == AssetFactory.material("wall"):
			(piece as MultiMeshInstance3D).material_override = Fabric.of("lahori_far")
		elif piece is MultiMeshInstance3D and (piece as MultiMeshInstance3D).material_override == AssetFactory.material("parapet"):
			(piece as MultiMeshInstance3D).material_override = Fabric.of("lahori_far")
		var made: Array = piece.get_meta("made_of", [])
		if made.is_empty() or made[0] != "house":
			continue
		var at: Transform3D = (piece as Node3D).transform
		var size: Vector3 = made[1]["size"]
		var skin: Array = [["lahori", Fabric.BARE], ["lahori_lime", Fabric.CREAM], ["lahori", Fabric.BURNT], ["lahori_lime", Fabric.LIME], ["lahori_lime", Fabric.ROSE], ["lahori_lime", Fabric.SKY]][number * 5 % 6]
		var more: int = RAISED.get(number, 0)
		Skins.house(kit, piece, at, {-1: skin}, {"top": "none" if more > 0 else "solid", "rich": false, "mumti": more == 0})
		for f in more:
			var lift := size.y + 2.5 * f
			for side in 4:
				var wide := size.x if side < 2 else size.z
				kit.set_at(Skins.front(at, size, side) * Mason.place(0, lift, 0), func() -> void:
					kit.storey(Transform3D.IDENTITY, Vector3(wide, 2.5, 0.3), skin[0], skin[1], [], [Mason.TOP, Mason.BOTTOM, Mason.BACK])
					var across := maxi(2, roundi(wide / 1.9))
					for i in across:
						kit.set_at(Mason.place((i + 0.5) / across * wide - wide * 0.5, 1.22, 0), func() -> void:
							kit.soft_box("dark", Mason.place(0, 0, 0), Vector3(0.62, 1.06, 0.03), {"edge": 0.0, "skip": [Mason.BACK]})
							kit.leaves(Vector2(0.64, 1.06), paints[number % 5], Vector2([0, 158, 30][(i + side) % 3], [150, 0, 162][(i + f) % 3]), false, 0.03))
					kit.cornice(wide, 2.40, false)
					if f == more - 1:
						kit.parapet(wide - (0.0 if side < 2 else 0.4), 2.50, 0.70, skin[0], skin[1], 0.22, false)
						)
			if f == more - 1:
				kit.soft_box("earth", at * Mason.place(0, lift + 2.46, 0), Vector3(size.x - 0.4, 0.1, size.z - 0.4), {"edge": 0.0, "skip": [Mason.BOTTOM]})
		number += 1


## Between the streets of the quarter and the far town the plan has a wide empty ring. From the roofs, and
## when the story first comes down over them, there are more roofs there.
func _beyond() -> void:
	var kit := _streets
	var rng := RandomNumberGenerator.new()
	rng.seed = 1857
	for i in range(-7, 3):
		for j in range(-8, 2):
			var at := Vector3(i * 8.4 + rng.randf_range(-1.1, 1.1), -0.12, j * 8.2 + rng.randf_range(-1.1, 1.1))
			var inner := Rect2(-29.0, -45.0, 63.0, 62.0).has_point(Vector2(at.x, at.z))
			if inner or at.x > 16.0 or at.z > 9.0 or rng.randf() < 0.10:
				continue
			var size := Vector3(rng.randf_range(5.6, 7.4), 3.1 * rng.randi_range(1, 3) + rng.randf_range(-0.3, 0.3), rng.randf_range(5.4, 6.8))
			var skin: Array = [["lahori", Fabric.BARE], ["lahori_lime", Fabric.LIME], ["lahori", Fabric.BURNT], ["lahori_lime", Fabric.CREAM], ["lahori_lime", Fabric.ROSE], ["lahori_lime", Fabric.SKY]][rng.randi() % 6]
			var spot := Mason.face(at, rng.randf_range(-5, 5))
			if not Gather.wanted():
				# Storeys, bays and whatever people keep on a roof: from the family's own these are the horizon.
				var floors: Array = []
				for f in maxi(1, roundi(size.y / 3.1)):
					floors.append(3.2 if f == 0 else 2.62 + 0.1 * (f % 2))
				var turned := spot * Transform3D(Basis(Vector3.UP, [0.0, PI * 0.5][rng.randi() % 2]), Vector3.ZERO)
				Katra._far_house(kit, turned * Mason.place(0, 0, size.z * 0.5), size.x, size.z, floors, skin, [Mason.BLUE, Mason.GREEN, Mason.TEAL, Mason.OXBLOOD, Mason.TEAK][rng.randi() % 5], rng, {"sides": true, "wood": Mason.TEAK})
				continue
			kit.soft_box(skin[0], spot * Mason.place(0, size.y * 0.5, 0), size, {"edge": 0.0, "color": skin[1], "skip": [Mason.TOP, Mason.BOTTOM]})
			kit.soft_box("earth", spot * Mason.place(0, size.y - 0.05, 0), Vector3(size.x - 0.3, 0.1, size.z - 0.3), {"edge": 0.0, "skip": [Mason.BOTTOM]})
			for side in 4:
				var wide := size.x if side < 2 else size.z
				kit.set_at(Skins.front(spot, size, side), func() -> void:
					kit.soft_box(skin[0], Mason.place(0, size.y + 0.32, -0.12), Vector3(wide, 0.66, 0.22), {"edge": 0.0, "color": skin[1], "skip": [Mason.BOTTOM]})
					for floor_y in range(0, int(size.y / 3.0)):
						kit.soft_box("band", Mason.place(0, (floor_y + 1) * 3.0 + 0.02, 0.03), Vector3(wide + 0.1, 0.11, 0.14), {"edge": 0.0, "color": Mason.CLAY, "skip": [Mason.BACK]})
						for x: float in [-0.28, 0.02, 0.30]:
							if rng.randf() < 0.8:
								kit.soft_box("dark", Mason.place(x * wide, floor_y * 3.0 + 1.75, 0.0), Vector3(0.66, 1.10, 0.04), {"edge": 0.0, "skip": [Mason.BACK]}))
			if rng.randf() < 0.6:
				kit.soft_box(skin[0], spot * Mason.place(rng.randf_range(-1.4, 1.4), size.y + 1.0, rng.randf_range(-1.2, 1.2)), Vector3(1.9, 2.0, 1.9), {"edge": 0.0, "color": skin[1], "skip": [Mason.BOTTOM]})
	for part: MeshInstance3D in kit.hang(self, "Quarter").get_children():
		if not String(part.name).begins_with("lahori"):
			part.remove_from_group(Mason.SMALL)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streets = null


# ---------------------------------------------------------------- wires

# The posts stand where they stood (fronts.gd put something solid there). [foot, height, way of the arms].
const POLES: Array = [[Vector3(-7.66, GROUND, 7.30), 7.0, Vector3(1, 0, 0)], [Vector3(-7.60, GROUND, -11.70), 7.4, Vector3(0.72, 0, 0.69)], [Vector3(6.02, GROUND, -13.86), 7.2, Vector3(0, 0, 1)], [Vector3(-3.95, GROUND, -20.20), 5.6, Vector3(0.7, 0, -0.7)], [Vector3(13.4, GROUND, -20.95), 5.6, Vector3(0, 0, 1)]]


## Taller posts, so that the wires go over the new roofs' eaves and not through the new rooms.
func _wires() -> void:
	stage.get_node("Detail/Wires").free()
	var kit := Mason.new(1851)
	var heads: Array = []
	for i in POLES.size():
		var foot: Vector3 = POLES[i][0]
		var tall: float = POLES[i][1]
		var across: Vector3 = POLES[i][2]
		# Beside a house the arms reach out over the lane only.
		var out := 0.30 if i in [0, 1] else 0.0
		var top := foot + Vector3(0.02, tall - 0.28, 0.02)
		kit.pole("beam", [foot - Vector3(0, 0.2, 0), foot + Vector3(0.03, tall * 0.5, 0.02), foot + Vector3(0.02, tall, 0.02)], [0.090, 0.076, 0.058], 9, Color(0.86, 0.84, 0.84))
		var ends := []
		for level in 2:
			var arm := top - Vector3(0, level * 0.40, 0)
			kit.rod("rust", arm + across * (out - 0.42), arm + across * (out + 0.42), 0.018, Color(0.8, 0.78, 0.76))
			for s: float in [-1.0, 1.0]:
				var at := arm + across * (out + s * 0.36)
				Fronts._insulator(kit, at)
				ends.append(at + Vector3(0, 0.085, 0))
			kit.rod("rust", arm + across * (out + 0.2), arm - Vector3(0, 0.24, 0), 0.010, Color(0.8, 0.78, 0.76))
		heads.append(ends)
		kit.box("matt", foot + Vector3(0, 1.92, 0) + across.cross(Vector3.UP) * 0.088, Vector3(0.11, 0.15, 0.004), Color(0.42, 0.10, 0.07), Vector3(0, rad_to_deg(atan2(across.cross(Vector3.UP).x, across.cross(Vector3.UP).z)), 2))
		for y: float in [1.6, 3.4]:
			kit.ring("rust", foot + Vector3(0.02, y, 0.01), Vector3.UP, 0.086, 0.007, Color(0.7, 0.68, 0.66), 12)
	var black := Color(0.075, 0.068, 0.062)
	for run: Array in [[0, 1, 0.30], [1, 2, 0.24], [3, 4, 0.34]]:
		for w in 4:
			kit.slack("matt", heads[run[0]][w], heads[run[1]][w], float(run[2]) + 0.05 * (w % 3), 0.008, black, 16)
	# From the bend over the wall into the courtyard, and down to the radio, clipped to the wall as before.
	var into := Vector3(-4.75, 3.62, -5.35)
	Fronts._bracket(kit, into, Vector3.LEFT)
	for w: Array in [[1, 0.16, 0.0], [3, 0.20, 0.05]]:
		kit.slack("matt", heads[1][w[0]], into + Vector3(-0.16, 0.09, w[2]), w[1], 0.005, black)
	var brown := Color(0.20, 0.13, 0.085)
	for path: Array in [[Vector3(-4.70, 3.60, -5.30), Vector3(-4.42, 3.06, -4.48), Vector3(4.40, 3.03, -4.48), Vector3(4.475, 3.02, -4.40)], [Vector3(4.475, 3.02, -4.40), Vector3(4.478, 2.90, -1.42), Vector3(4.478, 1.18, -1.42), Vector3(4.55, 1.13, -1.27)]]:
		kit.wire("matt", path, 0.0065, brown, 5)
		for i in path.size() - 1:
			var long: float = path[i].distance_to(path[i + 1])
			for k in int(long / 0.45):
				kit.box("matt", (path[i] as Vector3).lerp(path[i + 1], (k + 0.5) / int(long / 0.45)), Vector3(0.022, 0.022, 0.022), Color(0.72, 0.68, 0.60))
	Fronts._bracket(kit, Vector3(7.64, 3.40, -14.05), Vector3.LEFT)
	kit.slack("matt", heads[2][2], Vector3(7.50, 3.49, -14.05), 0.14, 0.005, black)
	Fronts._bracket(kit, Vector3(-3.35, 5.30, -13.98), Vector3.BACK)
	kit.slack("matt", heads[1][0], Vector3(-3.35, 5.39, -13.84), 0.16, 0.005, black)
	# On into the dyers' lane from the house over the gate.
	kit.slack("matt", Vector3(-3.35, 5.39, -13.84), heads[3][0], 0.20, 0.006, black)
	kit.hang(self, "Wires")


func _lanes() -> void:
	for sheet: Node in stage.get_node("Detail").get_children():
		if String(sheet.name).begins_with("lane_floor"):
			(sheet.get_node("ground") as MeshInstance3D).material_override = Fabric.of("lane_brick")
	if Gather.wanted():
		join_up(self)
	var air := LaneAir.new()
	air.hang_in(self, stage)


## For OpenGL, and so for every browser: all that is made of one thing becomes one piece for each part of
## the town, as in gather.gd. Whether it stops lamplight and throws a shadow stays as it was.
static func join_up(home: Node3D) -> void:
	var heaps := {}
	# The streets behind already are one piece for each material, and always half in view. What throws no
	# shadow and is made of the same goes in with them.
	var behind: Node = home.get_node("Quarter")
	var whole: Array = []
	for part: MeshInstance3D in home.find_children("*", "MeshInstance3D", true, false):
		var stuff := String(part.name)
		if part.get_parent() == behind:
			if stuff.begins_with("lahori"):
				continue
			whole.append([part.material_override, part.cast_shadow, part.layers, false])
		elif stuff in ["dark", "earth"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.remove_from_group(Mason.SMALL)
		var key := [part.material_override, part.cast_shadow, part.layers, part.is_in_group(Mason.SMALL)]
		if not heaps.has(key):
			heaps[key] = []
		heaps[key].append([part, part.transform])
	for key: Array in heaps:
		for heap: Array in [heaps[key]] if key in whole else _few_enough(Gather._by_squares(heaps[key])):
			var joined := MeshInstance3D.new()
			joined.name = "Joined"
			joined.mesh = Gather._one(heap)
			joined.material_override = key[0]
			joined.cast_shadow = key[1]
			joined.layers = key[2]
			if key[3]:
				joined.add_to_group(Mason.SMALL)
			home.add_child(joined, true)
	for kit: Node in home.get_children():
		if kit == behind:
			for part: Node in kit.get_children():
				if not String(part.name).begins_with("lahori"):
					kit.remove_child(part)
					part.free()
		elif not kit is MeshInstance3D:
			home.remove_child(kit)
			kit.free()


## A corner of the town with little in it is not worth a piece of its own.
static func _few_enough(squares: Array) -> Array:
	var out: Array = []
	var rest: Array = []
	for heap: Array in squares:
		var triangles := 0
		for piece: Array in heap:
			triangles += (piece[0].mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		if triangles < LITTLE:
			rest.append_array(heap)
		else:
			out.append(heap)
	if not rest.is_empty():
		if out.is_empty():
			out.append(rest)
		else:
			(out[0] as Array).append_array(rest)
	return out
