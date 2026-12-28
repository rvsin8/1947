extends RefCounted
## What the cast is made of. The .glb of a figure names its surfaces ("khaddar.tunic", "hair", "skin"); this gives each
## its shader. Materials are shared between figures of the same person.

const DIR := "res://assets/cast/textures/"
const SkinShader := preload("res://shaders/cast/skin.gdshader")
const ClothShader := preload("res://shaders/cast/cloth.gdshader")
const HairShader := preload("res://shaders/cast/hair.gdshader")
const CombedShader := preload("res://shaders/cast/combed.gdshader")
const EyeShader := preload("res://shaders/cast/eye.gdshader")

const BORDERS := {"mother": Color(0.52, 0.13, 0.09), "grandfather": Color(0.36, 0.22, 0.17), "neighbour": Color(0.13, 0.30, 0.22)}
const AGE := {"mother": 0.10, "father": 0.25, "grandfather": 1.0, "sister": 0.0, "neighbour": 0.6, "reader": 0.4}
## Repeats of the plain weave for one repeat of a print (fabric.py, REPEAT).
const THREADS := {"khaddar": 1.0, "mulmul": 1.0, "sprig": 3.4, "check": 4.2, "dots": 2.6, "stripe": 2.6}
const THIN := {"mulmul": 0.60, "khaddar": 0.30, "sprig": 0.28, "check": 0.20, "dots": 0.28, "stripe": 0.32}

static var _made := {}


static func _picture(file: String) -> Texture2D:
	return load(DIR + file + ".webp") as Texture2D


static func dress(mesh: Mesh, who: String) -> void:
	for i in mesh.get_surface_count():
		var plain := mesh.surface_get_material(i) as BaseMaterial3D
		if plain != null:
			mesh.surface_set_material(i, material(plain.resource_name, plain.albedo_color, who))


static func material(kind: String, tint: Color, who: String) -> Material:
	var key := who + "/" + kind
	if _made.has(key):
		return _made[key]
	var stuff := kind.get_slice(".", 0)
	var m: Material
	match stuff:
		"skin", "limb":
			var s := ShaderMaterial.new()
			s.shader = SkinShader
			if stuff == "skin":
				s.set_shader_parameter("albedo_tex", _picture(who + "_skin"))
				s.set_shader_parameter("normal_tex", _picture(who + "_skin_normal"))
				s.set_shader_parameter("rough_tex", _picture(who + "_skin_orm"))
			else:
				s.set_shader_parameter("limb", true)
				s.set_shader_parameter("grain_tex", _picture("grain_normal"))
			m = s
		"eye":
			var s := ShaderMaterial.new()
			s.shader = EyeShader
			s.set_shader_parameter("albedo_tex", _picture("eye"))
			s.set_shader_parameter("age", AGE.get(who, 0.3))
			m = s
		"hair", "brow", "comb":
			var s := ShaderMaterial.new()
			s.shader = CombedShader if stuff == "comb" else HairShader
			s.set_shader_parameter("albedo_tex", _picture("comb" if stuff == "comb" else "hair"))
			if stuff == "comb":
				s.set_shader_parameter("normal_tex", _picture("comb_normal"))
			s.set_shader_parameter("tint", Color(0.055, 0.042, 0.036) if stuff == "brow" else tint)
			m = s
		"lash":
			var s := ShaderMaterial.new()
			s.shader = HairShader
			s.set_shader_parameter("albedo_tex", _picture("lash"))
			s.set_shader_parameter("tint", Color(0.5, 0.42, 0.38) if who == "grandfather" else Color(0.12, 0.09, 0.08))
			s.set_shader_parameter("shine", 0.1)
			m = s
		"khaddar", "mulmul", "sprig", "check", "dots", "stripe":
			var s := ShaderMaterial.new()
			s.shader = ClothShader
			s.set_shader_parameter("albedo_tex", _picture(stuff))
			s.set_shader_parameter("normal_tex", _picture("khaddar_normal"))
			s.set_shader_parameter("normal_scale", THREADS[stuff])
			s.set_shader_parameter("thin", THIN[stuff])
			s.set_shader_parameter("tint", tint)
			if kind.ends_with(".over") and BORDERS.has(who):
				s.set_shader_parameter("border", BORDERS[who])
			if kind.ends_with(".garment"):
				s.set_shader_parameter("folded", true)
			if kind.ends_with(".turban"):
				s.set_shader_parameter("dust", 0.0)
			m = s
		"ribbon":
			var s := ShaderMaterial.new()
			s.shader = ClothShader
			s.set_shader_parameter("tint", tint)
			s.set_shader_parameter("dust", 0.0)
			m = s
		"leather":
			var s := StandardMaterial3D.new()
			s.vertex_color_use_as_albedo = true
			s.vertex_color_is_srgb = RenderingServer.get_current_rendering_method() != "gl_compatibility"
			s.roughness = 0.62
			s.metallic_specular = 0.3
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = s
		_:
			var s := StandardMaterial3D.new()
			var look: Array = {"bone": [Color(0.80, 0.74, 0.62), 0.45, 0.0], "wood": [Color(0.30, 0.17, 0.10), 0.6, 0.0], "steel": [Color(0.42, 0.40, 0.37), 0.35, 0.85],
					"bangle": [Color(0.50, 0.09, 0.07), 0.12, 0.0], "bangle2": [Color(0.12, 0.28, 0.20), 0.12, 0.0]}.get(stuff, [tint, 0.7, 0.0])
			s.albedo_color = look[0]
			s.roughness = look[1]
			s.metallic = look[2]
			m = s
	m.resource_name = kind
	_made[key] = m
	return m
