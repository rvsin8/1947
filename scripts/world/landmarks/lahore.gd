extends Node3D
## +Z follows the east gate axis. The mosque pin is assigned to the midpoint
## of the court and hall together. These are reference points, not surveyed doors.
const Factory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Mosque := preload("badshahi.gd")
const Dera := preload("dera_sahib.gd")
const GROUND := -3.74
const WAY_IN := 294.0
const CENTRE := 68.0
const BADSHAHI := Vector2(74.30944, 31.58806)
const PAVILION := Vector2(74.3118, 31.5884)
const DERA := Vector2(74 + 18 / 60.0 + 42.5 / 3600.0, 31 + 35 / 60.0 + 23.3 / 3600.0)
const RED := Color("a75d48")
const LIME := Color("f1dcbc")
const SHADE := Color("926858")
var open_south := false
var kit := Craft.new(1818)
var garden := Node3D.new()


static func metres(pin: Vector2) -> Vector2:
	var d := pin - BADSHAHI
	return Vector2(d.y, d.x * cos(deg_to_rad(BADSHAHI.y))) * 111195


static func locate(pin: Vector2) -> Vector3:
	var axis := metres(PAVILION).normalized()
	var delta := metres(pin)
	return Vector3(delta.cross(axis), GROUND, CENTRE + delta.dot(axis))


func _ready() -> void:
	add_child(Mosque.new())
	var dera := Dera.new()
	dera.position = locate(DERA)
	add_child(dera)
	garden.position = Vector3.UP * GROUND
	add_child(garden)
	# Ground begins under the existing stair landing, a few mm below its surface.
	kit.box(
		"earth", Vector3(60, -0.26, 265), Vector3(260, 0.5, 178), Color("ddd2b7"), Vector3.ZERO, 0
	)
	Solid.box(garden, Vector3(60, -0.25, 265), Vector3(260, 0.5, 178))
	var z := locate(PAVILION).z
	kit.hang(garden, "Ground", 0, false)
	kit = Craft.new(1818)
	pavilion(z)
	kit.hang(garden, "Pavilion")
	kit = Craft.new(1818)
	beds(z)
	kit.hang(garden, "Beds")
	kit = Craft.new(1818)
	enclose()
	kit.hang(garden, "HazuriBagh")
	kit = null


func wall(p: Vector3, size: Vector3, tint: Color) -> void:
	kit.box("matt", p, size, tint, Vector3.ZERO, 0.02)
	Solid.box(garden, p, size)


func enclose() -> void:
	# The fort edge is a massing study. No access to the fort in this scene.
	wall(Vector3(60, 5.5, 352), Vector3(260, 11, 4), RED)
	for y in [1.1, 9.6, 10.8]:
		kit.box("matt", Vector3(60, y, 349.8), Vector3(260, 0.24, 0.5), SHADE)
	for i in range(-34, 95):
		kit.box("matt", Vector3(i * 2, 11.55, 352), Vector3(1.5, 1.15, 3), RED)
	for s in [-1, 1]:
		var at := Vector3(s * 13, 0, 349)
		kit.turned(
			"matt",
			Transform3D(Basis.IDENTITY, at),
			[[6, 0], [5.4, 16], [6, 16.6], [6, 17], [0, 17]],
			32,
			RED
		)
		Solid.post(garden, at, 6, 17)
		for j in 16:
			var a := TAU * j / 16
			kit.box(
				"matt",
				at + Vector3(5.32 * cos(a), 17.6, 5.32 * sin(a)),
				Vector3(1.2, 1.4, 1.5),
				RED,
				Vector3(0, -rad_to_deg(a), 0)
			)
		kit.turned(
			"matt",
			Transform3D(Basis.IDENTITY, at),
			[[2.1, 17], [2.1, 20], [3, 20.2], [2.4, 20.5], [2.25, 21.8], [1.5, 22.8], [0, 24.1]],
			24,
			LIME
		)
	wall(Vector3(0, 8, 349), Vector3(22, 16, 3), RED)
	kit.box("timber", Vector3(0, 4, 347.45), Vector3(6, 8, 0.18), SHADE)
	for x in [-4, 4]:
		kit.box("matt", Vector3(x, 6, 347.4), Vector3(0.24, 12, 0.3), LIME)
	kit.box("matt", Vector3(0, 12, 347.4), Vector3(8.2, 0.24, 0.3), LIME)
	kit.hang(garden, "FortEdge")
	kit = Craft.new(1818)
	# Enclose the study area. Leave the gate approach open.
	for x in [-69, 189]:
		if not open_south or x > 0:
			wall(Vector3(x, 2.4, 265), Vector3(1, 4.8, 178), SHADE)
			continue
		for interval in [Vector2(176,WAY_IN-1.76),Vector2(WAY_IN+1.76,354)]:
			var span: float = interval.y-interval.x
			wall(Vector3(x,2.4,interval.x+span*.5),Vector3(1,4.8,span),SHADE)
	wall(Vector3(-39.5, 1.7, 176), Vector3(59, 3.4, 1), RED)
	wall(Vector3(99.5, 1.7, 176), Vector3(179, 3.4, 1), RED)
	for s in [-1, 1]:
		Solid.box(garden, Vector3(s * 10, 3, 175), Vector3(0.2, 6, 9), 0, Solid.Layer.EDGE)
	# West boundary of the approach lane and a break for Dera Sahib.
	wall(Vector3(116, 2.2, 302), Vector3(146, 4.4, 0.72), SHADE)
	wall(Vector3(89, 1.85, 324), Vector3(88, 3.7, 0.7), RED)
	# Shade the lane with coping and alternating brick piers.
	for x in [47, 59, 74, 90, 103, 119, 131, 152, 170, 185]:
		kit.box("matt", Vector3(x, 2.23, 302.4), Vector3(0.9, 4.46, 0.34), RED)
		kit.box("matt", Vector3(x, 4.55, 302.4), Vector3(1.16, 0.29, 0.58), SHADE)
	for y in [0.43, 3.94, 4.37]:
		kit.box("matt", Vector3(116, y, 302.4), Vector3(146, 0.15, 0.36), RED)
	kit.box("matt", Vector3(89, 3.74, 324), Vector3(88, 0.19, 1.12), SHADE)
	for x in [52, 66, 89, 107, 127]:
		var tree := Factory.create("tree", {"tall": 8.6, "spread": 3.8, "seed": x % 3})
		tree.position = Vector3(x, 0, 305)
		garden.add_child(tree)
		Solid.post(garden, tree.position, 0.3, 4)
	for x in [50, 72, 96, 122]:
		kit.box("matt", Vector3(x, 2.05, 324), Vector3(0.84, 4.1, 1.06), SHADE)


func beds(z: float) -> void:
	var spots: Array[Transform3D] = []
	for x in [-1, 1]:
		for side in [-1, 1]:
			var middle := Vector3(x * 23, 0, z + side * 21)
			kit.box("ground", middle, Vector3(31, 0.04, 25), Color("749354"), Vector3.ZERO, 0)
			for edge in [-1, 1]:
				kit.box("matt", middle + Vector3(edge * 15.5, 0.04, 0), Vector3(0.18, 0.1, 25), RED)
				kit.box("matt", middle + Vector3(0, 0.04, edge * 12.5), Vector3(31, 0.1, 0.18), RED)
			for off in [Vector2(-10, -7), Vector2(9, 6), Vector2(-2, 4)]:
				var foot := middle + Vector3(off.x, 0, off.y)
				spots.append(Transform3D(Basis(Vector3.UP, foot.x), foot))
	for foot in [
		Vector3(53, 0, 327),
		Vector3(84, 0, 327),
		Vector3(119, 0, 328),
		Vector3(142, 0, 315),
		Vector3(165, 0, 314),
		Vector3(172, 0, 335),
		Vector3(135, 0, 344),
		Vector3(-21, 0, 220),
		Vector3(18, 0, 241),
		Vector3(-10, 0, 249)
	]:
		spots.append(Transform3D(Basis(Vector3.UP, foot.x), foot))
	for at in spots:
		Solid.post(garden, at.origin, 0.32, 4)
	# Keep instancing local so a single visible tree does not draw the whole precinct.
	var groves := {}
	for at in spots:
		var cell := Vector2i(floori((at.origin.x + 46) / 84), floori((at.origin.z - 190) / 70))
		if not groves.has(cell):
			var group: Array[Transform3D] = []
			groves[cell] = group
		groves[cell].append(at)
	for group in groves.values():
		garden.add_child(Factory.create_grove({"tall": 10.5, "spread": 4.4, "seed": 23}, group))
	for s in [-1, 1]:
		kit.box("matt", Vector3(98, 0, 311 + s * 3), Vector3(188, 0.035, 0.24), RED)
		kit.box("matt", Vector3(s * 3, 0, 233), Vector3(0.24, 0.035, 100), RED)


func pavilion(z: float) -> void:
	var base := Vector3(0, 0, z)
	wall(base + Vector3.UP * 0.45, Vector3(15.6, 0.9, 15.6), LIME)
	for i in 4:
		var frame := Transform3D(Basis(Vector3.UP, i * PI / 2), base)
		kit.here = frame
		for step in 5:
			kit.box(
				"matt",
				Vector3(0, 0.09 + step * 0.18, 9.15 - step * 0.3),
				Vector3(2.3, 0.18, 0.32),
				LIME
			)
		var ramp := Solid.box(garden, frame * Vector3(0, 0.37, 8.55), Vector3(2.3, 0.16, 2.04))
		ramp.basis = frame.basis * Basis(Vector3.RIGHT, atan(0.6))
		for x in [-5.7, 5.7]:
			kit.box("matt", Vector3(x, 3.2, 6), Vector3(3.9, 4.6, 0.6), LIME)
			Solid.box(garden, frame * Vector3(x, 3.2, 6), Vector3(3.9, 4.6, 0.6), i * PI / 2)
			kit.box("matt", Vector3(x, 2.5, 6.32), Vector3(1.35, 3.2, 0.08), SHADE)
		for x in [-3.75, -1.25, 1.25, 3.75]:
			kit.turned(
				"matt",
				Craft.place(x, 0.9, 6),
				[[0.25, 0], [0.25, 0.38], [0.15, 0.5], [0.14, 2.77], [0.27, 2.96], [0.27, 3.12]],
				12,
				LIME
			)
			Solid.post(garden, frame * Vector3(x, 0.9, 6), 0.22, 3)
		for x in [-2.5, 0, 2.5]:
			var last := Vector3.ZERO
			for j in 25:
				var a := PI * j / 24
				var point := Vector3(
					x - 1.25 * cos(a), 3.85 + sin(a) + 0.095 * absf(sin(a * 5)), 6.15
				)
				if j:
					for side in [-1, 1]:
						var edge := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.18 * side))
						var corners := [
							last, point, Vector3(point.x, 5.52, 6.15), Vector3(last.x, 5.52, 6.15)
						]
						if side < 0:
							corners.reverse()
						kit.quad("matt", edge, corners, LIME)
				last = point
		for k in range(-12, 13):
			kit.box("matt", Vector3(k * 0.6, 5.39, 6.44), Vector3(0.18, 0.39, 0.66), SHADE)
		kit.box("matt", Vector3(0, 5.99, 6.23), Vector3(14.8, 0.52, 0.23), LIME)
	kit.here = Transform3D.IDENTITY
	kit.box("matt", base + Vector3.UP * 5.63, Vector3(15.8, 0.32, 15.8), LIME)
