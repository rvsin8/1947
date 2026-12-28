extends Node3D
## Island and bridge study. +Z points toward the approach bank, bearing unresolved.
const Kit := preload("res://scripts/core/mesh_kit.gd")
const Solid := preload("res://scripts/world/solid.gd")
const CREAM := Color("f5e8d0")
const SAND := Color("d4b38e")
const UMBER := Color("78463b")
const SLATE := Color("41545b")
const COPPER := Color("ac683b")
const WIDTH := 541 * 0.3048
const LENGTH := 432 * 0.3048
const BANK := LENGTH * 0.5
var kit := Kit.new(1924)
var evening := false
var lime: ShaderMaterial


func block(
	p: Vector3, size: Vector3, c: Color, solid := false, frame := Transform3D.IDENTITY
) -> void:
	kit.soft_box("fabric", frame.translated_local(p), size, {"color": c, "edge": 0.0})
	if solid:
		Solid.box(self, frame * p, size, frame.basis.get_euler().y)


func turn(p: Vector3, profile: Array, c: Color, n := 12) -> void:
	kit.turned("fabric", Transform3D(Basis.IDENTITY, p), profile, n, c)


func tank() -> void:
	for side in [-1, 1]:
		Solid.box(
			self,
			Vector3(side * (WIDTH / 2 + 8), 0.6, 0),
			Vector3(0.2, 1.2, LENGTH + 16),
			0,
			Solid.Layer.EDGE
		)
		bank_edge(side)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDTH, LENGTH)
	water.mesh = plane
	water.position.y = -0.68
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/durgiana_tank.gdshader")
	paint.set_shader_parameter("weather",preload("res://assets/textures/materials/noise.png"))
	paint.set_shader_parameter("dusk",1. if evening else .0)
	water.material_override = paint
	add_child(water)
	for s in [-1, 1]:
		block(Vector3(0, -0.6, s * (BANK + 4)), Vector3(WIDTH + 16, 1.2, 8), SAND, true)
		block(Vector3(s * (WIDTH / 2 + 4), -0.6, 0), Vector3(8, 1.2, LENGTH), SAND, true)
		# Edge layer catches a walker without occluding sight.
		Solid.box(
			self, Vector3(s * WIDTH / 2, 0.6, 0), Vector3(0.15, 1.2, LENGTH), 0, Solid.Layer.EDGE
		)
		Solid.box(
			self,
			Vector3(s * (WIDTH / 4 + 1.5), 0.6, BANK),
			Vector3(WIDTH / 2 - 3, 1.2, 0.15),
			0,
			Solid.Layer.EDGE
		)
	Solid.box(self, Vector3(0, 0.6, -BANK), Vector3(WIDTH, 1.2, 0.15), 0, Solid.Layer.EDGE)
	block(Vector3(0, -0.62, 0), Vector3(30, 1.24, 30), CREAM, true)
	var span := BANK - 15
	block(Vector3(0, -0.36, 15 + span / 2), Vector3(6, 0.72, span), CREAM, true)
	for s in [-1, 1]:
		block(Vector3(s * 1.25, 0.006, 15 + span / 2), Vector3(0.1, 0.012, span), UMBER)
		rail(Transform3D(Basis.IDENTITY, Vector3(s * 2.88, 0, 15)), span)
	_finish_part("Crossing")
	for s in [-1, 1]:
		rail(Transform3D(Basis.IDENTITY, Vector3(s * 14.88, 0, -15)), 30)
		rail(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(9 * s - 6, 0, 14.88)), 12)
	rail(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-15, 0, -14.88)), 30)


func rail(frame: Transform3D, length: float) -> void:
	var count := ceili(length / 2.4)
	for i in count + 1:
		var p := frame * Vector3(0, 0, length * i / count)
		turn(
			p,
			[[0.14, 0], [0.14, 0.2], [0.087, 0.26], [0.087, 0.91], [0.16, 1.02], [0, 1.24]],
			SAND,
			8
		)
	for y in [0.28, 0.93]:
		block(Vector3(0, y, length / 2), Vector3(0.11, 0.105, length), UMBER, false, frame)
	Solid.box(
		self,
		frame * Vector3(0, 0.5, length / 2),
		Vector3(0.24, 1, length),
		frame.basis.get_euler().y
	)


func surround(frame: Transform3D, x: float, y: float) -> void:
	var base := frame.translated_local(Vector3(x, y, 9.06))
	for s in [-1, 1]:
		block(Vector3(s * 1.32, 1.64, 0), Vector3(0.18, 3.28, 0.25), SAND, false, base)
		block(Vector3(s * 1.32, 3.15, 0), Vector3(0.45, 0.22, 0.39), CREAM, false, base)
	var last := Vector3.ZERO
	for i in 25:
		var a := PI * i / 24
		var p := Vector3(-1.32 * cos(a), 3.28 + sin(a) * (1.17 - 0.12 * absf(sin(5 * a))), 0.08)
		if i:
			kit.quad(
				"fabric", base, [last, p, Vector3(p.x, 4.8, 0.08), Vector3(last.x, 4.8, 0.08)], SAND
			)
			var band := Vector3.UP * 0.13
			kit.quad(
				"fabric",
				base.translated_local(Vector3.BACK * 0.02),
				[last, p, p + band, last + band],
				CREAM
			)
		last = p


func facade(frame: Transform3D) -> void:
	for j in range(-3, 4):
		var x := j * 2.88
		block(Vector3(x, 5.45, 8.8), Vector3(0.72, 10.9, 0.4), CREAM, true, frame)
		for y in [0.25, 4.8, 9.9]:
			block(Vector3(x, y, 9), Vector3(0.92, 0.36, 0.5), SAND, false, frame)
	for j in 6:
		var x := (j - 2.5) * 2.88
		for y in [0, 5.2]:
			surround(frame, x, y)
			if y > 0 or j == 0 or j == 5:
				block(Vector3(x, y + 2.4, 8.75), Vector3(2.2, 4.8, 0.42), CREAM, y == 0, frame)
				if y > 0:
					block(
						Vector3(x, y + 1.65, 8.985), Vector3(1.32, 2.1, 0.07), SLATE, false, frame
					)
					for k in range(-2, 3):
						block(
							Vector3(x + 0.25 * k, y + 1.65, 9.05),
							Vector3(0.055, 2.1, 0.07),
							SAND,
							false,
							frame
						)
	for i in 15:
		turn(
			frame * Vector3(i * 1.1 - 7.7, 11.2, 8.68),
			[[0.32, 0], [0.37, 0.2], [0.2, 0.46], [0, 0.93]],
			SAND,
			8
		)


func shrine() -> void:
	for i in 4:
		var frame := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		facade(frame)
		var p := frame * Vector3(8.64, 11.2, 8.64)
		turn(
			p,
			[
				[0.54, 0],
				[0.54, 0.8],
				[0.72, 0.92],
				[0.47, 1.04],
				[0.4, 1.5],
				[0.11, 1.82],
				[0, 2.32]
			],
			COPPER
		)
	for y in [5.0, 10.2, 11.0]:
		block(Vector3(0, y, 0), Vector3(18.95, 0.42, 18.95), CREAM)
		block(Vector3(0, y - 0.29, 0), Vector3(18.55, 0.17, 18.55), SAND)
	turn(
		Vector3(0, 11.2, 0),
		[
			[4.6, 0],
			[4.6, 1.5],
			[4.8, 1.7],
			[3.88, 2],
			[3.64, 2.38],
			[3.93, 3.28],
			[3.78, 4.32],
			[3.31, 5.21],
			[2.51, 5.89],
			[1.44, 6.54],
			[0, 7]
		],
		SAND,
		48
	)
	turn(
		Vector3(0, 18, 0),
		[[1.04, -0.26], [0.38, 0.18], [0.14, 0.7], [0.38, 1.04], [0.13, 1.42], [0, 2.7]],
		COPPER
	)
	# Screen off the unresolved sanctum. Keep a walkable circuit on all sides.
	block(Vector3(0, 2.35, 0), Vector3(7.4, 4.7, 7.4), UMBER, true)
	for i in 4:
		var frame := Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		for x in [-4.5, 0]:
			var foot := frame * Vector3(x, 0, 4.5)
			turn(
				foot,
				[[0.43, 0], [0.43, 0.45], [0.26, 0.65], [0.2, 3.92], [0.44, 4.23], [0.52, 4.73]],
				CREAM
			)
			Solid.post(self, foot, 0.4, 4.7)
		for j in range(-8, 9):
			var x := j * 0.42
			block(Vector3(x, 2.34, 3.77), Vector3(0.16, 4.68, 0.17), COPPER, false, frame)
			for y in [0.75, 3.86]:
				kit.soft_box(
					"fabric",
					frame * Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(x, y, 3.89)),
					Vector3(0.28, 0.28, 0.08),
					{"color": SAND, "edge": 0}
				)
		for y in [0.34, 1.09, 3.52, 4.23]:
			block(Vector3(0, y, 3.82), Vector3(7.5, 0.11, 0.2), SAND, false, frame)
		for r in [5.3, 7.7]:
			block(Vector3(0, 0.008, r), Vector3(r * 2, 0.016, 0.1), SLATE, false, frame)


func _ready() -> void:
	tank()
	_finish_part("IslandRails")
	shrine()
	_finish_part("Shrine")
	kit = null


func _finish_part(title: String) -> void:
	var model := MeshInstance3D.new()
	model.name = title
	model.mesh = kit.meshes()["fabric"]
	if not lime:
		lime = ShaderMaterial.new()
		lime.shader = preload("res://shaders/lime_and_stone.gdshader")
		lime.set_shader_parameter("plaster",preload("res://assets/textures/materials/plaster.webp"))
		lime.set_shader_parameter("weather",preload("res://assets/textures/materials/noise.png"))
		lime.set_shader_parameter("grain",preload("res://assets/textures/materials/plaster_normal.jpg"))
	model.material_override = lime
	add_child(model)
	kit = Kit.new(1924)


func bank_edge(side: int) -> void:
	Solid.box(
		self, Vector3(0, 0.6, side * (BANK + 8)), Vector3(WIDTH + 16, 1.2, 0.2), 0, Solid.Layer.EDGE
	)
