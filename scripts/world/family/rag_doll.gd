extends RefCounted
## The sister's close-up prop. All three positions use the same doll, right down to
## the crooked seam on her dress. Keep the height and foot of the original keepsake.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const MeshKit := preload("res://scripts/core/mesh_kit.gd")

const IN_HAND := Vector3(0.217, -0.151, -0.505)


static func make() -> Node3D:
	var kit := MeshKit.new(47)
	kit.stiff = true
	kit.turned("madder", Transform3D.IDENTITY, [[0, 0.004], [0.059, 0], [0.063, 0.008],
			[0.034, 0.090], [0.024, 0.104], [0, 0.108]], 24)
	kit.turned("indigo", Transform3D(Basis.IDENTITY, Vector3(0, 0.094, 0)),
			[[0, 0], [0.025, 0], [0.030, 0.022], [0.027, 0.044], [0, 0.058]], 16)
	var head := Transform3D(Basis(Vector3.BACK, -0.25), Vector3(0, 0.144, 0.003))
	kit.turned("quilt", head, [[0, 0], [0.015, 0.002], [0.029, 0.018], [0.031, 0.034],
			[0.022, 0.051], [0, 0.058]], 16)
	kit.turned("indigo", head.translated_local(Vector3(0, 0, -0.010)),
			[[0, -0.004], [0.019, 0], [0.032, 0.019], [0.034, 0.037], [0.022, 0.058], [0, 0.064]], 16)
	for side: float in [-1.0, 1.0]:
		var eye := head * Vector3(side * 0.011, 0.030, 0.0284)
		var stitch := head.basis * Vector3(0.001, 0.0024, 0.0)
		kit.pole("indigo", [eye - stitch, eye + stitch], [0.0023, 0.0023], 6, Color(0.25, 0.23, 0.26))
		# The short sleeve has been let out with a different cloth.
		var wrist := Vector3(side * 0.058, 0.102 if side < 0 else 0.121, 0.020)
		var elbow := Vector3(side * 0.041, 0.13, 0.008)
		kit.pole("indigo", [Vector3(side * 0.018, 0.138, 0), elbow, wrist], [0.012, 0.012, 0.010], 10)
		if side > 0:
			kit.pole("turmeric", [elbow.lerp(wrist, 0.60), wrist], [0.012, 0.011], 9)
		kit.pole("quilt", [wrist, wrist + Vector3(side * 0.009, -0.019, 0.007)], [0.009, 0.008], 9)
	_patch(kit)
	var doll := Node3D.new()
	doll.name = "rag_doll"
	var meshes := kit.meshes()
	for fabric: String in meshes:
		var part := MeshInstance3D.new()
		part.name = fabric
		part.mesh = meshes[fabric]
		part.material_override = AssetFactory.material(fabric + "!")
		doll.add_child(part)
	return doll


static func _patch(kit: MeshKit) -> void:
	# Follow the flare of the skirt instead of putting a flat badge across it.
	var rows := []
	for j in 4:
		var row := []
		for i in 5:
			var y := 0.073 - j * 0.013 - 0.0015 * i + kit.rng.randf_range(-0.0015, 0.0015)
			var a := -0.61 + 0.21 * i + 0.04 * j
			var radius := 0.065 - (y - 0.008) * 0.029 / 0.082
			row.append(Vector3(sin(a) * radius, y, cos(a) * radius))
		rows.append(row)
	kit.sheet("turmeric", rows, Color(0.94, 0.84, 0.72), 0.0008)
	for row: Array in [rows.front(), rows.back()]:
		for i in [0, 2]:
			var off := Vector3(0, 0, 0.001)
			kit.pole("quilt", [row[i] + off, row[i + 1] + off], [0.0016, 0.0012], 5)
