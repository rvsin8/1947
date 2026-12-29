extends RefCounted
## What the finer things of the world are made of. A few plain materials, tinted piece by piece through
## the colours of the mesh, so that a street of many colours stays a handful of draw calls. Whatever is
## not named here comes from AssetFactory.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const SurfaceShader: Shader = preload("res://shaders/surface.gdshader")
const TroddenShader: Shader = preload("res://shaders/trodden.gdshader")
const PaintedShader: Shader = preload("res://shaders/painted_wood.gdshader")
const Paving: Shader = preload("res://shaders/paving.gdshader")
const Quilt: Shader = preload("res://shaders/cotton_quilt.gdshader")
const Embroidery: Shader = preload("res://shaders/phulkari.gdshader")
const ClothShader: Shader = preload("res://shaders/print_cloth.gdshader")
const LatticeShader: Shader = preload("res://shaders/lattice.gdshader")
const TuftShader: Shader = preload("res://shaders/tuft.gdshader")
const BeastShader: Shader = preload("res://shaders/beast.gdshader")
const GlassShader: Shader = preload("res://shaders/thin_glass.gdshader")
const MATERIALS := "res://assets/textures/materials/"
const DETAIL := "res://assets/textures/detail/"

# [texture, metres per repeat, tint, extra settings of surface.gdshader], as in AssetFactory.SURFACES.
const SURFACES := {
	"palm": ["", Vector2.ONE, Color.WHITE, {"grit": 0.048, "shine": 0.24, "roughness": 0.72}],
	"matt": ["", Vector2.ONE, Color(1, 1, 1), {"grit": 0.30, "shine": 0.08}],
	"gloss": ["", Vector2.ONE, Color(1, 1, 1), {"grit": 0.10, "roughness": 0.32, "shine": 0.5}],
	"metal": ["", Vector2.ONE, Color(1, 1, 1), {"grit": 0.35, "roughness": 0.42, "shine": 0.6, "metal": 0.7}],
	"cloth": ["weave", Vector2(0.05, 0.05), Color(1.0, 0.98, 0.95), {"relief": 0.3}],
	"yarn": ["wood", Vector2(0.4, 0.1), Color(1.55, 1.75, 1.95), {"relief": 1.4, "shine": 0.05}],
	"cane": ["weave", Vector2(0.10, 0.10), Color(0.92, 0.80, 0.62), {"relief": 1.6, "dust": 0.12}],
	"reed": ["wood", Vector2(1.6, 0.8), Color(1.22, 1.18, 1.06), {"dust": 0.15}],
	"brassware": ["", Vector2.ONE, Color(0.60, 0.43, 0.22), {"grit": 0.35, "roughness": 0.34, "shine": 0.7, "metal": 0.55, "dust": 0.10}],
	"heap": ["earth", Vector2(0.35, 0.35), Color(1.45, 1.75, 2.35), {"grit": 1.0}],
	"dung": ["earth", Vector2(0.55, 0.55), Color(0.70, 0.66, 0.60), {"grit": 0.9, "relief": 1.5}],
	"rust": ["clay", Vector2(0.7, 0.35), Color(0.55, 0.50, 0.48), {"roughness": 0.75, "shine": 0.25, "metal": 0.2}],
	"stone": ["plaster", Vector2(1.3, 1.3), Color(0.92, 0.98, 1.06), {"roughness": 0.85, "relief": 0.8, "grit": 0.5}],
	"bark": ["wood", Vector2(0.8, 0.55), Color(0.62, 0.60, 0.58), {"relief": 2.0, "dust": 0.12}],
	"embers": ["", Vector2.ONE, Color(1.0, 0.33, 0.08), {"glow": 1.5, "grit": 1.0}],
}

static var _made: Dictionary = {}


static func of(kind: String) -> Material:
	if _made.has(kind):
		return _made[kind]
	var m: Material
	if kind.ends_with("!"):
		# The same, but it does not waver: see Craft.steady.
		m = of(kind.trim_suffix("!")).duplicate() as Material
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("steady", 1.0)
		_made[kind] = m
		return m
	if SURFACES.has(kind):
		m = _surface(SURFACES[kind])
	else:
		match kind:
			"trodden", "swept", "open_ground", "drain_water":
				m = _trodden(kind)
			"enamel":
				m = _with(preload("res://shaders/boiler.gdshader"),{})
			"painted":
				m = _with(PaintedShader, {"wood_tex": MATERIALS + "wood.webp", "wood_normal": MATERIALS + "wood_normal.jpg"})
			"lattice":
				m = _with(LatticeShader, {"lattice_tex": DETAIL + "jali.webp"})
			"beast", "wings":
				m = _with(BeastShader, {})
				m.set_shader_parameter("flies", 1.0 if kind == "wings" else 0.0)
			"tufts":
				m = _with(TuftShader, {"tufts_tex": DETAIL + "tufts.webp"})
			"dotted":
				m = _with(SurfaceShader, {"albedo_tex":"res://assets/textures/people/dots.webp",
						"normal_tex":"res://assets/textures/people/cotton_normal.webp"})
				m.set_shader_parameter("tile",Vector2.ONE*0.079)
				m.set_shader_parameter("grit",0.08)
				m.set_shader_parameter("relief",0.24)
				m.set_shader_parameter("roughness",0.91)
				m.set_shader_parameter("shine",0.12)
			"paving":
				m = _with(Paving,{"earth_tex":MATERIALS+"earth.webp","earth_normal":MATERIALS+"earth_normal.jpg"})
			"quilted":
				m = _with(Quilt,{"weave_tex":MATERIALS+"weave.webp","weave_normal":MATERIALS+"weave_normal.jpg","prints_tex":DETAIL+"prints.webp"})
			"folded_end":
				m = of("phulkari!").duplicate() as ShaderMaterial
				m.set_shader_parameter("folded", true)
			"phulkari":
				m = _with(Embroidery, {"weave_tex": MATERIALS + "weave.webp", "weave_normal": MATERIALS + "weave_normal.jpg"})
			"awning", "line_cloth", "line_print", "line_print_dark", "line_stripes":
				m = _with(ClothShader, {"weave_tex": MATERIALS + "weave.webp", "weave_normal": MATERIALS + "weave_normal.jpg", "prints_tex": DETAIL + "prints.webp"})
				if kind == "awning":
					m.set_shader_parameter("stripes", 0.30)
				else:
					m.set_shader_parameter("sway", 1.0)
					m.set_shader_parameter("printed", 1.0 if kind.begins_with("line_print") else 0.0)
					if kind == "line_print_dark":
						m.set_shader_parameter("second", Color(0.42, 0.16, 0.11))
					elif kind == "line_stripes":
						m.set_shader_parameter("stripes", 0.11)
						m.set_shader_parameter("second", Color(0.66, 0.60, 0.46))
			"glass":
				m = ShaderMaterial.new()
				(m as ShaderMaterial).shader = GlassShader
			_:
				return AssetFactory.material(kind)
	_made[kind] = m
	return m


static func _with(shader: Shader, pictures: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("noise_tex", load(MATERIALS + "noise.png"))
	for picture: String in pictures:
		m.set_shader_parameter(picture, load(pictures[picture]))
	return m


static func _surface(spec: Array) -> ShaderMaterial:
	var m := _with(SurfaceShader, {})
	if spec[0] != "":
		m.set_shader_parameter("albedo_tex", load(MATERIALS + spec[0] + ".webp"))
		m.set_shader_parameter("normal_tex", load(MATERIALS + spec[0] + "_normal.jpg"))
	m.set_shader_parameter("tile", spec[1])
	m.set_shader_parameter("tint", spec[2])
	for setting: String in spec[3]:
		m.set_shader_parameter(setting, spec[3][setting])
	return m


static func _trodden(kind: String) -> ShaderMaterial:
	var m := _with(TroddenShader, {"earth_tex": MATERIALS + "earth.webp", "earth_normal": MATERIALS + "earth_normal.jpg",
			"marks_tex": DETAIL + "ground_marks.webp", "marks_normal": DETAIL + "ground_marks_normal.webp", "swept_tex": DETAIL + "swept.webp"})
	m.set_shader_parameter("swept", 1.0 if kind == "swept" else 0.0)
	m.set_shader_parameter("water_moves", 1.0 if kind == "drain_water" else 0.0)
	if kind == "open_ground":
		m.set_shader_parameter("tint", Color(1.03, 1.01, 0.98))
	return m
