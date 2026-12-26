extends Node3D
## Architectural study of the pavilion in the 1909 and 1914 views.
## Local +Z faces the observer. All metric dimensions are estimates.
const Kit := preload("res://scripts/core/mesh_kit.gd")
const Solid := preload("res://scripts/world/solid.gd")
const LIME := Color("f2dfbc")
const BRICK := Color("bb7656")
const BLUE := Color("516776")
const OCHRE := Color("da9c42")
var kit := Kit.new(1909)


func block(at: Vector3, size: Vector3, tint: Color, solid := false) -> void:
	kit.soft_box("plaster", Transform3D(Basis.IDENTITY, at), size, {"edge": 0.0, "color": tint})
	if solid:
		Solid.box(self, at, size)


func turn(at: Vector3, outline: Array, tint: Color, sides := 24) -> void:
	kit.turned("plaster", Transform3D(Basis.IDENTITY, at), outline, sides, tint)


func _ready() -> void:
	block(Vector3(0, -0.12, 0), Vector3(13, 0.24, 13), LIME, true)
	for i in 4:
		var face := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		facade(face, 1.0, 0.0)
		facade(face, 0.56, 5.25)
		pavilion(face * Vector3(5.4, 6.38, 5.4))
	for course in [
		[4.56, 11.86, 0.2, BRICK],
		[4.74, 12.32, 0.16, BLUE],
		[4.95, 12.7, 0.26, LIME],
		[5.16, 12.1, 0.18, BRICK],
		[7.88, 6.96, 0.3, LIME]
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
			[0, 1.65]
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


func facade(face: Transform3D, scale_factor: float, floor_y: float) -> void:
	var frame := Transform3D(face.basis.scaled(Vector3.ONE * scale_factor), Vector3.UP * floor_y)
	for sign_x in [-1, 1]:
		var center := Vector3(sign_x * 4.35, 2.25, 5.55)
		var size := Vector3(2.55, 4.5, 0.45)
		kit.soft_box("plaster", frame.translated_local(center), size, {"color": BRICK})
		if floor_y == 0:
			Solid.box(self, frame * center, (face.basis * size).abs())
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
	for i in range(-7, 8):
		var foot := face * Vector3(i * 0.75, 5.25, 5.4)
		turn(foot, [[0.14, 0], [0.08, 0.42], [0.16, 0.62], [0.16, 0.79], [0, 1.13]], LIME, 8)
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
