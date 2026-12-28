extends RefCounted
## The road down to the railway in the same brick and lime as the lanes: storeys, bays and awnings on the
## houses that rail/station.gd puts up, and dressed red brick on the station itself, which was built like
## a fort and by other people. Nothing is moved; what stops feet stays as station.gd has it.
##
## station.gd calls dress() before it joins its pieces. See docs/map-dec28.

const Mason := preload("res://scripts/world/old_city/mason.gd")
const Fabric := preload("res://scripts/world/old_city/fabric.gd")
const Skins := preload("res://scripts/world/old_city/skins.gd")
const OldCity := preload("res://scripts/world/old_city/old_city.gd")

const STREET := -0.12


static func dress(station: Node3D) -> void:
	var kit := Mason.new(5601)
	_houses(kit, station)
	var walls: Array = [["lahori", Fabric.BARE], ["lahori_lime", Fabric.ROSE], ["lahori", Fabric.BURNT], ["lahori_lime", Fabric.CREAM], ["lahori_lime", Fabric.LIME]]
	var number := 0
	for piece: Node3D in station.get_node("Road").get_children():
		if piece.get_meta("made_of", [""])[0] != "wall":
			continue
		var skin: Array = walls[number % walls.size()]
		# Out along the line nobody has whitewashed anything.
		if piece.position.z > 44.0:
			skin = ["lahori", Fabric.BURNT]
		Skins.wall(kit, piece, piece.transform, skin, skin, piece.position.z < 44.0)
		number += 1
	kit.hang(station, "RoadOldCity")
	for part: MeshInstance3D in station.find_children("brickwork*", "MeshInstance3D", true, false):
		part.material_override = Fabric.of("station!")


static func _houses(kit: Mason, station: Node3D) -> void:
	var skins: Array = [["lahori_lime", Fabric.SKY], ["lahori", Fabric.BARE], ["lahori_lime", Fabric.CREAM], ["lahori_lime", Fabric.ROSE],
			["lahori", Fabric.BURNT], ["lahori_lime", Fabric.OCHRE], ["lahori", Fabric.BARE], ["lahori_lime", Fabric.CREAM]]
	var raised: Array = [0.0, 2.5, 0.0, 2.4, 0.0, 0.0, 2.4, 0.0]
	var number := 0
	for piece: Node3D in station.get_node("Road").get_children():
		if piece.get_meta("made_of", [""])[0] != "house" or number >= station.HOUSES.size():
			continue
		var h: Array = station.HOUSES[number]
		var size: Vector3 = h[1]
		var side: int = h[2]
		var paint: Color = h[4]
		var skin: Array = skins[number]
		var more: float = raised[number]
		Skins.house(kit, piece, piece.transform, {-1: skin}, {"top": "none" if more > 0.0 else "grilles", "mumti": more == 0.0})
		var wide := size.x if side in [Mason.FRONT, Mason.BACK] else size.z
		var front := Skins.front(piece.transform, size, side)
		kit.set_at(front, func() -> void:
			for s: float in [-1.0, 1.0]:
				kit.pilaster(s * (wide * 0.5 - 0.14), 0.02, size.y - 0.14, 0.24, "lahori" if skin[0] != "lahori" else "lahori_kept", Fabric.BARE if skin[0] != "lahori" else Fabric.LIME)
			if size.y > 4.6:
				kit.cornice(wide, size.y * 0.5 + 0.42, true, 0.03))
		if more > 0.0:
			for s in 4:
				var broad := size.x if s < 2 else size.z
				kit.set_at(Skins.front(piece.transform, size, s) * Mason.place(0, size.y - 0.12, 0), func() -> void:
					if s != side:
						kit.storey(Transform3D.IDENTITY, Vector3(broad, more + 0.12, 0.3), skin[0], skin[1], [], [Mason.TOP, Mason.BOTTOM, Mason.BACK])
						for x: float in [-broad * 0.25, broad * 0.25]:
							kit.flat_window(Vector2(x, 1.45), Vector2(0.64, 1.06), paint, Vector2(0, 156) if x < 0.0 else Vector2(150, 0))
					kit.cornice(broad, more, true)
					kit.parapet(broad - (0.0 if s < 2 else 0.4), more + 0.12, 0.70, skin[0], skin[1]))
			kit.set_at(front * Mason.place(0, size.y - 0.12, 0), func() -> void: _upper(kit, number, Vector3(wide, more + 0.12, 0.3), skin, paint))
		match number:
			5:
				kit.set_at(front, func() -> void:
					for x: float in [-1.9, 0.0, 1.9]:
						kit.flat_window(Vector2(x, 3.85), Vector2(0.66, 1.10), paint.lerp(Mason.TEAL, 0.5), [Vector2(0, 156), Vector2(150, 160), Vector2(24, 0)][int(x / 1.9) + 1]))
			0:
				kit.set_at(front * Mason.place(0, 3.22, 0), func() -> void: kit.balcony(4.10, Color(0.050, 0.075, 0.070), 0.66))
			2:
				kit.set_at(front * Mason.place(0, 0, 0), func() -> void: kit.awning(2.5, 2.92, 1.05, 0.40, Color(0.250, 0.110, 0.080)))
			4:
				kit.set_at(front * Mason.place(0.1, 3.42, 0), func() -> void: kit.balcony(4.10, Color(0.060, 0.060, 0.056), 0.66))
				kit.set_at(front * Mason.place(1.3, 0, 0), func() -> void: kit.awning(1.9, 2.86, 0.95, 0.38, Color(0.400, 0.345, 0.260), false))
		number += 1


## The front of a storey that was put on: each house another one.
static func _upper(kit: Mason, number: int, size: Vector3, skin: Array, paint: Color) -> void:
	var holes: Array = [Rect2(-size.x * 0.5 + 0.44, 0.78, 0.66, 1.12), Rect2(size.x * 0.5 - 1.10, 0.78, 0.66, 1.12)]
	var up := kit.storey(Transform3D.IDENTITY, size, skin[0], skin[1], holes, [Mason.TOP, Mason.BOTTOM, Mason.BACK])
	OldCity._windows(kit, up, paint, [[Vector2(158, 146), "bars"], [Vector2(0, 160), "blind"]])
	if number == 1:
		kit.set_at(Mason.place(0, 0.40, 0), func() -> void: kit.bukharcha(Vector2(2.70, 1.62), 4, Mason.TEAK * 1.5, [Vector2(0, 0), Vector2(150, 28), Vector2(70, 136), Vector2(0, 0)]))
	else:
		kit.set_at(Mason.place(0, 0.52, 0), func() -> void: kit.jharokha(1.36, 1.44, paint, Fabric.LIME * 0.9))
