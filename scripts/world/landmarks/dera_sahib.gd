extends Node3D
## Architectural study of the pavilion in the 1909 and 1914 views.
## Local +Z faces the observer. All metric dimensions are estimates.
const Kit := preload("res://scripts/core/mesh_kit.gd")
const Solid := preload("res://scripts/world/solid.gd")
const LIME := Color("f2dfbc")
const BRICK := Color("b18a73")
const BLUE := Color("516776")
const OCHRE := Color("bf9753")
var kit := Kit.new(1909)


func block(at: Vector3, size: Vector3, tint: Color, solid := false) -> void:
	kit.soft_box("plaster", Transform3D(Basis.IDENTITY, at), size, {"edge": 0.0, "color": tint})
	if solid:
		Solid.box(self, at, size)


func turn(at: Vector3, outline: Array, tint: Color, sides := 24) -> void:
	kit.turned("plaster", Transform3D(Basis.IDENTITY, at), outline, sides, tint)


# Latif (1892), p. 130 describes the materials. The plan and textile are studies.
func interior() -> void:
	var silk := Color("863b35")
	var thread := Color("dab879")
	var marble := Color("e0d6c2")
	block(Vector3(0, 0.15, 0), Vector3(2.9, 0.30, 2.9), marble)
	block(Vector3(0, 0.24, 0), Vector3(2.96, 0.06, 2.96), BLUE)
	Solid.box(self, Vector3(0, 0.63, 0), Vector3(2.96, 1.26, 2.96))
	# Shallow folds between the four ties.
	for i in 4:
		var face := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		var corner := face * Vector3(1.35, 0, 1.35)
		turn(corner, [[0.12, 0.3], [0.1, 1.05], [0.13, 1.11], [0.055, 1.24], [0, 1.31]], marble)
		turn(corner, [[0.039, 1.13], [0.039, 3.3], [0.072, 3.36], [0, 3.51]], thread)
		for j in range(-4, 5):
			turn(
				face * Vector3(j * 0.27, 0, 1.35),
				[
					[0.075, 0.3],
					[0.075, 0.41],
					[0.045, 0.49],
					[0.07, 0.6],
					[0.034, 0.78],
					[0.063, 0.91],
					[0.063, 0.98]
				],
				marble,
				8
			)
		var rail := face * Vector3(0, 1.0, 1.35)
		block(rail, (face.basis * Vector3(2.7, 0.115, 0.16)).abs(), marble)
		var last := Vector3.ZERO
		for j in 49:
			var t := (j - 24) / 24.0
			var wave := cos(12 * PI * t)
			var p := Vector3(1.4 * t, 3.15 + 0.19 * t * t, 1.37 + 0.03 * wave)
			if j:
				var drop := Vector3.DOWN * 0.24
				var hem := Vector3.DOWN * 0.038
				kit.quad(
					"plaster",
					face,
					[last, p, p + drop, last + drop],
					silk.lightened((wave + 1) * 0.06)
				)
				kit.quad(
					"plaster",
					face,
					[last + drop, p + drop, p + drop + hem, last + drop + hem],
					thread
				)
				var centre := Vector3(0, 3, 0)
				kit.quad(
					"plaster", face, [last, p, p.lerp(centre, 0.98), last.lerp(centre, 0.98)], silk
				)
			last = p
	block(Vector3(0, 3, 0), Vector3(0.08, 0.015, 0.08), thread)
	# Stucco ceiling. Small alternating facets suggest the inlaid glass.
	for x in [-3.45, 0, 3.45]:
		for z in [-3.45, 0, 3.45]:
			var centre := Vector3(x, 4.45, z)
			turn(centre, [[0.18, 0], [0.11, -0.105], [0, -0.16]], OCHRE)
			for i in 12:
				var frame := Transform3D(Basis(Vector3.UP, i * TAU / 12), centre)
				var a := Vector3(0, -0.035, 0.19)
				var b := Vector3(0.19, -0.045, 0.79)
				var c := Vector3(0, -0.05, 1.35)
				var d := Vector3(-0.19, -0.045, 0.79)
				kit.quad("plaster", frame, [a, b, c, d], BRICK)
				kit.quad(
					"plaster",
					frame.translated_local(Vector3.DOWN * 0.01),
					[a, b * 0.83, c * 0.87, d * 0.83],
					LIME
				)
				var glass := Color("adc2bb") if i % 2 else Color("ece1bf")
				kit.quad(
					"plaster",
					frame.translated_local(Vector3.DOWN * 0.04),
					[a * 1.9, b * 0.60, c * 0.68, d * 0.60],
					glass
				)


func _ready() -> void:
	interior()
	block(Vector3(0, -0.12, 0), Vector3(13, 0.24, 13), LIME, true)
	for i in 4:
		var face := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		facade(face, 1.0, 0.0)
		facade(face, 0.56, 5.25)
		crown(face)
		pavilion(face * Vector3(5.4, 6.38, 5.4))
	for course in [
		[4.56, 11.86, 0.2, BRICK],
		[4.74, 12.32, 0.16, BLUE],
		[4.95, 12.7, 0.26, LIME],
		[5.16, 12.1, 0.18, BRICK],
		[7.88, 6.42, 0.3, LIME]
	]:
		block(Vector3(0, course[0], 0), Vector3(course[1], course[2], course[1]), course[3])
	turn(
		Vector3(0, 8, 0),
		[
			[3, 0],
			[3.15, 0.16],
			[2.96, 0.35],
			[2.76, 0.5],
			[2.92, 1.1],
			[2.94, 1.53],
			[2.8, 2.1],
			[2.46, 2.62],
			[1.94, 3.08],
			[1.24, 3.47],
			[0.54, 3.66],
			[0, 3.72]
		],
		OCHRE,
		48
	)
	turn(
		Vector3(0, 11.56, 0),
		[
			[0.8, 0],
			[0.54, 0.22],
			[0.12, 0.34],
			[0.28, 0.52],
			[0.1, 0.73],
			[0.19, 0.86],
			[0.07, 1.06],
			[0.13, 1.5],
			[0.05, 1.72],
			[0, 2.23]
		],
		OCHRE
	)
	for i in 24:
		var a := TAU * i / 24
		turn(
			Vector3(2.95 * cos(a), 8.02, 2.95 * sin(a)),
			[[0.23, 0], [0.23, 0.24], [0.1, 0.47], [0, 0.76]],
			LIME,
			8
		)
	var model := MeshInstance3D.new()
	model.mesh = kit.meshes()["plaster"]
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	model.material_override = finish
	add_child(model)
	kit = null


# Front elevation in the 1914 corner photograph. The wall behind each shallow
# recess stays intact. No mural or inscription is extrapolated from the print.
func relief(frame: Transform3D, width: float, height: float, tint: Color) -> void:
	var last := Vector3.ZERO
	for i in 13:
		var a := PI * i / 12
		var p := Vector3(-width * cos(a), height + width * 0.76 * sin(a), 0)
		if i:
			kit.quad("plaster", frame, [Vector3(last.x, 0, 0), Vector3(p.x, 0, 0), p, last], tint)
			var band := Vector3.UP * 0.048
			kit.quad("plaster", frame, [last, p, p + band, last + band], LIME)
		last = p


func crown(face: Transform3D) -> void:
	var last := Vector3.ZERO
	for i in 73:
		var t := (i - 36) / 36.0
		var p := Vector3(
			t * 2.33, 7.95 + 0.86 * (1 - t * t) + 0.087 * absf(sin(4.5 * PI * (t + 1))), 3.24
		)
		if i:
			var depth := Vector3.BACK * 0.49
			var lip := Vector3.UP * 0.075
			kit.quad(
				"plaster",
				face,
				[Vector3(last.x, 7.79, 3.24), Vector3(p.x, 7.79, 3.24), p, last],
				BRICK
			)
			kit.quad("plaster", face, [last, p, p + depth, last + depth], BLUE)
			kit.quad(
				"plaster",
				face,
				[last + depth, p + depth, p + depth + lip, last + depth + lip],
				LIME
			)
			kit.quad(
				"plaster", face, [last + lip, p + lip, p + depth + lip, last + depth + lip], LIME
			)
		last = p
	for x in [-1.39, -0.28, 0.0, 0.28, 1.39]:
		relief(face.translated_local(Vector3(x, 7.58, 3.26)), 0.093, 0.22, BLUE)
	for x in [-1.12, 0, 1.12]:
		kit.soft_box(
			"plaster",
			face.translated_local(Vector3(x, 7.42, 3.26)),
			Vector3(1.09, 0.055, 0.08),
			{"color": LIME, "edge": 0}
		)


func parapet(face: Transform3D) -> void:
	for i in range(-7, 8):
		var x := i * 0.75
		var foot := face * Vector3(x, 5.25, 5.4)
		turn(foot, [[0.14, 0], [0.105, 0.42], [0.16, 0.62], [0.16, 0.79]], BLUE, 8)
		turn(foot, [[0.09, 0.78], [0.18, 0.91], [0.16, 1.0], [0, 1.14]], BLUE, 8)
		if i == 7:
			continue
		var frame := face.translated_local(Vector3(x + 0.375, 5.25, 5.4))
		var prev := Vector3.ZERO
		for j in 9:
			var a := PI * j / 8
			var p := Vector3(-0.285 * cos(a), 0.43 + 0.21 * sin(a), 0)
			if j:
				var d := Vector3.BACK * 0.12
				kit.quad("plaster", frame, [prev - d, p - d, p + d, prev + d], BLUE)
				for side in [-d, d]:
					kit.quad(
						"plaster",
						frame.translated_local(side),
						[prev, p, Vector3(p.x, 0.73, 0), Vector3(prev.x, 0.73, 0)],
						BLUE
					)
			prev = p
	for i in range(-12, 13):
		var frame := face.translated_local(Vector3(i * 0.46, 4.39, 5.96))
		kit.soft_box("plaster", frame, Vector3(0.16, 0.27, 0.46), {"color": BLUE, "edge": 0.03})


func facade(face: Transform3D, scale_factor: float, floor_y: float) -> void:
	var frame := Transform3D(face.basis.scaled(Vector3.ONE * scale_factor), Vector3.UP * floor_y)
	for sign_x in [-1, 1]:
		var center := Vector3(sign_x * 4.35, 2.25, 5.55)
		var size := Vector3(2.55, 4.5, 0.45)
		kit.soft_box("plaster", frame.translated_local(center), size, {"color": BRICK})
		if floor_y == 0:
			Solid.box(self, frame * center, (face.basis * size).abs())
		if floor_y == 0:
			relief(
				frame.translated_local(Vector3(sign_x * 4.35, 0.41, 5.79)),
				0.88,
				2.08,
				Color("926b5a")
			)
			relief(frame.translated_local(Vector3(sign_x * 4.35, 0.45, 5.8)), 0.76, 1.96, BRICK)
		for x in [3.24, 5.43]:
			kit.soft_box(
				"plaster",
				frame.translated_local(Vector3(sign_x * x, 2.26, 5.8)),
				Vector3(0.13, 4.5, 0.12),
				{"color": LIME}
			)
		for y in [0.3, 3.35, 4.15]:
			kit.soft_box(
				"plaster",
				frame.translated_local(Vector3(sign_x * 4.35, y, 5.8)),
				Vector3(2.2, 0.09, 0.1),
				{"color": LIME}
			)
	for x in [-3, -1, 1, 3]:
		var foot := frame * Vector3(x, 0, 5.55)
		if floor_y == 0:
			turn(
				foot,
				[[0.23, 0], [0.23, 0.25], [0.16, 0.4], [0.13, 2.46], [0.22, 2.64], [0.22, 2.8]],
				LIME,
				12
			)
			Solid.post(self, foot, 0.18, 2.8)
		else:
			turn(foot, [[0.1, 0], [0.07, 1.4], [0.13, 1.58]], LIME, 8)
	for x in [-2, 0, 2]:
		arch(frame.translated_local(Vector3(x, 0, 5.55)))
	if floor_y != 0:
		return
	parapet(face)
	kit.soft_box(
		"plaster",
		face.translated_local(Vector3(0, 6, 5.4)),
		Vector3(11, 0.19, 0.25),
		{"color": BLUE}
	)


func arch(frame: Transform3D) -> void:
	# The lower edge follows seven cusps. Bridge the reveals through the wall.
	var previous := Vector3.ZERO
	for i in 43:
		var a := PI * i / 42
		var p := Vector3(-cos(a), 2.68 + 0.94 * sin(a) + 0.09 * absf(sin(7 * a)), 0)
		if i:
			var top := Vector3(p.x, 4.51, 0)
			var last_top := Vector3(previous.x, 4.51, 0)
			for z in [-0.225, 0.225]:
				var skin := frame.translated_local(Vector3(0, 0, z))
				kit.quad("plaster", skin, [previous, p, top, last_top], LIME)
				kit.quad(
					"plaster",
					skin.translated_local(Vector3(0, 0, 0.004)),
					[previous, p, p + Vector3.UP * 0.08, previous + Vector3.UP * 0.08],
					BLUE
				)
			var depth := Vector3.BACK * 0.225
			kit.quad(
				"plaster", frame, [previous - depth, p - depth, p + depth, previous + depth], BRICK
			)
		previous = p


func pavilion(base: Vector3) -> void:
	turn(base, [[0.5, -0.43], [0.52, 0], [0.4, 0.07]], LIME, 8)
	for i in 8:
		var a := TAU * i / 8
		turn(base + Vector3(0.35 * cos(a), 0, 0.35 * sin(a)), [[0.06, 0], [0.05, 0.72]], LIME, 6)
	turn(
		base,
		[[0.53, 0.7], [0.53, 0.8], [0.36, 0.86], [0.34, 1.08], [0.12, 1.3], [0, 1.55]],
		BLUE,
		12
	)
