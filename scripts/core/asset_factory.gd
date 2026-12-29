extends RefCounted
## Loads assets/meshes/<name>.glb when present; otherwise builds the asset from hand-shaped parts in
## the look of the project's reference picture: mud plaster over thin brick, round beams, weathered
## planks, clay pots. Use via: const AssetFactory := preload("res://scripts/core/asset_factory.gd")

const MeshKit := preload("res://scripts/core/mesh_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")
const KeepsakeShapes := preload("res://scripts/core/keepsake_shapes.gd")
const LaneShapes := preload("res://scripts/core/lane_shapes.gd")
const WallShader: Shader = preload("res://shaders/earth_wall.gdshader")
const SurfaceShader: Shader = preload("res://shaders/surface.gdshader")
const LeavesShader: Shader = preload("res://shaders/leaves.gdshader")
const Stride := preload("res://scripts/world/stride.gd")
const Face := preload("res://scripts/core/face.gd")
const FolkShader: Shader = preload("res://shaders/folk.gdshader")
const MESH_DIR := "res://assets/meshes/"
const TEXTURES := "res://assets/textures/materials/"
const FOLK_TEXTURES := "res://assets/textures/people/"

# Walls: how much brick shows through the plaster.
const WALLS := {"wall": 0.46, "parapet": 0.16, "inside": 0.0, "limewash": 0.0, "brickwork": 2.5}
# Everything else: [texture, metres per repeat, tint, extra shader settings].
const SURFACES := {
	"ground": ["earth", Vector2(5.0, 5.0), Color(1, 1, 1), {"damp": 0.85, "grit": 0.3}],
	"earth": ["earth", Vector2(5.0, 5.0), Color(1.04, 1.02, 0.99), {}],
	"timber": ["wood", Vector2(1.6, 0.8), Color(0.82, 0.77, 0.73), {"dust": 0.18}],
	"beam": ["wood", Vector2(1.6, 0.8), Color(0.72, 0.67, 0.64), {"dust": 0.22}],
	"twig": ["wood", Vector2(1.6, 0.8), Color(0.98, 0.94, 0.90), {"dust": 0.25}],
	"cabinet": ["wood", Vector2(1.6, 0.8), Color(0.72, 0.53, 0.42), {"roughness": 0.45, "shine": 0.4, "relief": 0.35}],
	"clay": ["clay", Vector2(1.5, 0.75), Color(0.86, 0.79, 0.77), {"roughness": 0.72, "shine": 0.25, "dust": 0.12}],
	"band": ["clay", Vector2(1.5, 0.75), Color(0.96, 0.98, 1.0), {"dust": 0.35}],
	"weave": ["weave", Vector2(0.3, 0.3), Color(1, 1, 1), {"dust": 0.05}],
	"rope": ["weave", Vector2(0.12, 0.12), Color(1.05, 1.02, 0.98), {}],
	"khes": ["khes", Vector2(0.64, 0.64), Color(1, 1, 1), {"relief": 0.4}],
	"quilt": ["weave", Vector2(0.05, 0.05), Color(1.0, 0.98, 0.94), {"relief": 0.3}],
	"tin": ["", Vector2.ONE, Color(0.27, 0.31, 0.29), {"roughness": 0.55, "shine": 0.5, "dust": 0.35}],
	"grille": ["weave", Vector2(0.07, 0.07), Color(0.80, 0.68, 0.52), {"relief": 0.5}],
	"indigo": ["weave", Vector2(0.05, 0.05), Color(0.40, 0.52, 0.80), {"relief": 0.25}],
	"madder": ["weave", Vector2(0.05, 0.05), Color(0.86, 0.56, 0.50), {"relief": 0.25}],
	"iron": ["", Vector2.ONE, Color(0.16, 0.14, 0.13), {"roughness": 0.55, "shine": 0.5}],
	"brass": ["", Vector2.ONE, Color(0.78, 0.56, 0.28), {"roughness": 0.38, "shine": 0.6, "metal": 0.75}],
	"dark": ["", Vector2.ONE, Color(0.07, 0.05, 0.04), {}],
	"dial": ["", Vector2.ONE, Color(0.80, 0.64, 0.42), {"glow": 0.95}],
	"sacking": ["weave", Vector2(0.05, 0.05), Color(0.70, 0.62, 0.52), {"relief": 0.6, "dust": 0.2}],
	"grain": ["earth", Vector2(0.35, 0.35), Color(0.98, 0.87, 0.64), {"grit": 1.0}],
	"newsprint": ["newsprint", Vector2(0.62, 0.42), Color(0.96, 0.93, 0.86), {"relief": 0.0}],
	"turmeric": ["weave", Vector2(0.05, 0.05), Color(1.02, 0.78, 0.36), {"relief": 0.25}],
	"leaf": ["weave", Vector2(0.05, 0.05), Color(0.52, 0.66, 0.44), {"relief": 0.25}],
	"dye": ["", Vector2.ONE, Color(0.62, 0.62, 0.62), {"roughness": 0.16, "shine": 0.45}],
	"dull_glass": ["", Vector2.ONE, Color(0.52, 0.50, 0.44), {"roughness": 0.15, "shine": 0.7}],
	"lit_glass": ["", Vector2.ONE, Color(0.98, 0.72, 0.34), {"glow": 1.35, "roughness": 0.2}],
	"flame": ["", Vector2.ONE, Color(1.0, 0.86, 0.52), {"glow": 2.4}],
}
## Height of the corner shop's counter: a standing child sees over it, a crouching one is hidden.
const SHOP_COUNTER := 1.18
# What people are made of and wear: [picture, relief, metres per repeat, shader settings]. "*" stands
# for the person's own name. The colour of each piece comes from the .glb.
const FOLK := {
	"skin": ["*_skin", "", 1.0, {"roughness": 0.52, "shine": 0.38, "glow_through": Color(0.55, 0.16, 0.08)}],
	"eye": ["eye", "", 1.0, {"roughness": 0.12, "shine": 0.6}],
	"hair": ["strands", "strands", 1.0, {"roughness": 0.55, "shine": 0.35, "relief": 0.5, "glow_through": Color(0.2, 0.2, 0.2)}],
	"turban": ["*_turban", "*_turban", 1.0, {"roughness": 0.95, "shine": 0.12, "glow_through": Color(0.15, 0.14, 0.12)}],
	"cotton": ["cotton", "cotton", 0.12, {"roughness": 0.95, "shine": 0.12, "relief": 0.25, "dust": 0.45, "glow_through": Color(0.35, 0.33, 0.28)}],
	"muslin": ["cotton", "cotton", 0.10, {"roughness": 0.95, "shine": 0.1, "relief": 0.2, "dust": 0.3, "glow_through": Color(0.7, 0.66, 0.56)}],
	"check": ["check", "cotton", 0.16, {"roughness": 0.95, "shine": 0.12, "relief": 0.25, "dust": 0.5, "glow_through": Color(0.25, 0.25, 0.25)}],
	"sprig": ["sprig", "cotton", 0.11, {"roughness": 0.95, "shine": 0.12, "relief": 0.25, "dust": 0.35, "glow_through": Color(0.3, 0.25, 0.25)}],
	"dots": ["dots", "cotton", 0.08, {"roughness": 0.95, "shine": 0.12, "relief": 0.25, "dust": 0.5, "glow_through": Color(0.3, 0.3, 0.25)}],
	"bone": ["", "", 1.0, {"roughness": 0.4, "shine": 0.4}],
	"glass": ["", "", 1.0, {"roughness": 0.15, "shine": 0.7}],
	"silver": ["", "", 1.0, {"roughness": 0.35, "shine": 0.9}],
}

static var _materials: Dictionary = {}
static var _shapes: Dictionary = {}


## `kind` may end in "!": the same look, but held still, for things that people carry about. Or in
## "~": the same look on cloth that hangs from a line and moves in the air.
static func material(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	if kind.ends_with("!"):
		var still := material(kind.trim_suffix("!")).duplicate() as ShaderMaterial
		still.set_shader_parameter("steady", 1.0)
		_materials[kind] = still
		return still
	if kind.ends_with("~"):
		var airy := material(kind.trim_suffix("~")).duplicate() as ShaderMaterial
		airy.set_shader_parameter("sway", 1.0)
		_materials[kind] = airy
		return airy
	var m := ShaderMaterial.new()
	m.set_shader_parameter("noise_tex", load(TEXTURES + "noise.png"))
	if WALLS.has(kind):
		m.shader = WallShader
		for layer in ["plaster", "brick"]:
			m.set_shader_parameter(layer + "_tex", load(TEXTURES + layer + ".webp"))
			m.set_shader_parameter(layer + "_normal", load(TEXTURES + layer + "_normal.jpg"))
		m.set_shader_parameter("brick_show", WALLS[kind])
		if kind == "limewash":
			m.set_shader_parameter("coat", Color(0.90, 0.87, 0.80, 0.72))
	else:
		var spec: Array = SURFACES[kind]
		m.shader = SurfaceShader
		if spec[0] != "":
			m.set_shader_parameter("albedo_tex", load(TEXTURES + spec[0] + ".webp"))
			m.set_shader_parameter("normal_tex", load(TEXTURES + spec[0] + "_normal.jpg"))
		m.set_shader_parameter("tile", spec[1])
		m.set_shader_parameter("tint", spec[2])
		for setting: String in spec[3]:
			m.set_shader_parameter(setting, spec[3][setting])
	_materials[kind] = m
	return m


## True if a hand-made .glb exists for this asset name.
static func has_glb(asset_name: String) -> bool:
	return ResourceLoader.exists(MESH_DIR + asset_name + ".glb")


## With `coarse` it is shaped alike, but with fewer corners.
static func create(asset_name: String, params: Dictionary = {}, coarse := false) -> Node3D:
	if has_glb(asset_name):
		var scene := load(MESH_DIR + asset_name + ".glb") as PackedScene
		if scene != null:
			var holder := Node3D.new()
			holder.name = asset_name
			holder.add_child(scene.instantiate())
			_dress(holder, asset_name)
			return holder
	var root := Node3D.new()
	root.name = asset_name
	# For scripts/world/detail, which puts finer shapes in the place of some.
	root.set_meta("made_of", [asset_name, params])
	# Two assets with the same settings share their meshes.
	var seed_words := asset_name + str(params)
	var key := seed_words + (" coarse" if coarse else "")
	if not _shapes.has(key):
		var kit := MeshKit.new(hash(seed_words))
		kit.coarse = coarse
		match asset_name:
			"house":
				_shape_house(kit, params)
			"wall":
				_shape_wall(kit, params)
			"courtyard_floor":
				_shape_courtyard_floor(kit, params)
			"street":
				kit.quad("earth", Transform3D.IDENTITY, [Vector3(-150, 0, 150), Vector3(150, 0, 150), Vector3(150, 0, -150), Vector3(-150, 0, -150)])
			"manji":
				_shape_manji(kit, params)
			"ghara":
				_shape_ghara(kit, params)
			"radio":
				_shape_radio(kit, params)
			"ladder":
				_shape_ladder(kit, params)
			"stick_bundle":
				_shape_stick_bundle(kit)
			"loose_planks":
				_shape_loose_planks(kit)
			"shelter":
				_shape_shelter(kit, params)
			"trunk":
				_shape_trunk_box(kit, params)
			"draped_cloth":
				_shape_draped_cloth(kit, params)
			"tree":
				_shape_tree_wood(kit, params)
			_:
				if not LaneShapes.shape(kit, asset_name, params) and not KeepsakeShapes.shape(kit, asset_name, params):
					push_error("AssetFactory: unknown asset '%s'" % asset_name)
					return root
		_shapes[key] = kit.meshes()
	var made: Dictionary = _shapes[key]
	for kind: String in made:
		var part := MeshInstance3D.new()
		part.name = kind
		part.mesh = made[kind]
		var manner := "!" if params.get("held", false) else ("~" if asset_name == "cloth_line" and kind != "rope" and kind != "beam" else "")
		part.material_override = material(kind + manner)
		root.add_child(part)
	if asset_name == "tree":
		_add_leaves(root, params)
	return root


# ---------------------------------------------------------------- people

## Skin vertices nearest UV (0.255, 0.481) and (0.255, 0.571) on each
## figure. Hair uses a separate atlas. Bind both surfaces in model space.
const BROWS := {
	"aunt": [Vector3(0.0268, 1.3867, 0.3111), Vector3(-0.0343, 1.3837, 0.31)],
	"carter": [Vector3(0.0469, 1.1057, 0.4325), Vector3(-0.0193, 1.1006, 0.4417)],
	"elder": [Vector3(0.0334, 1.1268, 0.3631), Vector3(-0.0334, 1.1268, 0.3631)],
	"elder_up": [Vector3(0.0334, 1.4744, 0.4107), Vector3(-0.0334, 1.4744, 0.4107)],
	"father": [Vector3(0.0369, 1.5469, 0.2412), Vector3(-0.0301, 1.5427, 0.246)],
	"girl": [Vector3(0.0249, 0.5699, 0.1882), Vector3(-0.0335, 0.5658, 0.188)],
	"girl_up": [Vector3(0.0227, 1.0511, 0.1194), Vector3(-0.0352, 1.0558, 0.1127)],
	"keeper": [Vector3(0.0332, 1.548, 0.2974), Vector3(-0.0332, 1.548, 0.2974)],
	"lampman": [Vector3(0.0693, 1.6082, 0.1795), Vector3(0.0026, 1.6108, 0.1857)],
	"mother": [Vector3(0.0364, 1.4605, 0.1978), Vector3(-0.0236, 1.4664, 0.1909)],
	"reader": [Vector3(0.0234, 1.4933, 0.246), Vector3(-0.0434, 1.4933, 0.246)],
}


## A hand-made mesh names what each of its surfaces is made of; the look comes from here.
static func _dress(holder: Node3D, asset_name: String) -> void:
	var who := asset_name.trim_suffix("_up")
	# The same person standing up wears the same face and turban.
	var neck := holder.find_child("Neck", true, false) as Node3D
	for part: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var plain := part.mesh.surface_get_material(i) as BaseMaterial3D
			if plain == null:
				continue
			if FOLK.has(plain.resource_name) or (asset_name=="elder_up" and plain.resource_name=="timber"):
				part.set_surface_override_material(i, _folk_material(plain, who, asset_name, neck.position if neck != null else Vector3(0, 1.4, 0)))
			elif SURFACES.has(plain.resource_name):
				part.set_surface_override_material(i, material(plain.resource_name + "!"))


static func _folk_material(plain: BaseMaterial3D, who: String, asset: String, neck: Vector3) -> ShaderMaterial:
	var key := asset + plain.resource_name + str(plain.albedo_color) + str(neck)
	if _materials.has(key):
		return _materials[key]
	var spec: Array = FOLK.get(plain.resource_name,["","",1.0,{"roughness":0.76,"shine":0.19}])
	var m := ShaderMaterial.new()
	m.shader = FolkShader
	if spec[0] != "":
		m.set_shader_parameter("albedo_tex", load(FOLK_TEXTURES + str(spec[0]).replace("*", who) + ".webp"))
	if spec[1] != "":
		m.set_shader_parameter("normal_tex", load(FOLK_TEXTURES + str(spec[1]).replace("*", who) + "_normal.webp"))
	m.set_shader_parameter("tile", Vector2.ONE * float(spec[2]))
	m.set_shader_parameter("tint", plain.albedo_color)
	m.set_shader_parameter("neck", neck)
	m.set_shader_parameter("ankles",Stride.ANKLES.get(asset,Vector2.ZERO))
	var kind := plain.resource_name
	if asset=="reader" and kind in ["skin","cotton"]:
		m.set_shader_parameter("reading",true)
	if asset in ["mother","aunt"] and kind in ["skin","glass","sprig","cotton","muslin"]:
		m.set_shader_parameter("printer",1 if asset=="mother" else 2)
	if asset=="girl_up" and kind in ["skin","dots"]:
		m.set_shader_parameter("crossed_arms",1)
	if asset=="father" and kind in ["skin","cotton"]:
		m.set_shader_parameter("crossed_arms",2)
	if asset=="girl" and kind in ["skin","dots"]:
		m.set_shader_parameter("seated_child",true)
	if kind=="timber":
		m.set_shader_parameter("drape",3)
		m.set_shader_parameter("tint",Color("845135"))
	elif kind=="muslin":
		m.set_shader_parameter("drape",2)
	elif kind=="check" or (asset in ["keeper","father","elder_up"] and kind=="cotton"):
		m.set_shader_parameter("drape",1)
	elif kind in ["sprig","dots"]:
		m.set_shader_parameter("drape",4)
	m.set_shader_parameter("pace", 0.85 + 0.3 * absf(sin(hash(who) * 0.001)))
	Face.fit(m, asset, plain.resource_name, plain.albedo_color)
	for setting: String in spec[3]:
		m.set_shader_parameter(setting, spec[3][setting])
	_materials[key] = m
	return m


# ---------------------------------------------------------------- buildings

static func _place(x: float, y: float, z: float, turn: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## Looks straight at one side of a box: x across, y up, z out of the wall.
static func _side(at: Transform3D, size: Vector3, side: int) -> Transform3D:
	var axes: Array = MeshKit.SIDES[side]
	var out: Vector3 = axes[0]
	return at * Transform3D(Basis(axes[1], axes[2], out), out * absf((size * 0.5).dot(out)))


## A flat-roofed house. `size` is width, height to the roof, depth. `openings` maps a side to
## [kind, x] or [kind, x, sill height], where kind is "door" or "window".
static func _shape_house(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector3 = p.get("size", Vector3(6.0, 3.4, 6.0))
	var openings: Dictionary = p.get("openings", {MeshKit.FRONT: [["door", 0.8], ["window", -1.4]]})
	var near: bool = p.get("near", false)
	var middle := _place(0, size.y * 0.5, 0)
	if p.get("far", false):
		_plain_house(kit, size, p)
		return
	var holes := {}
	for side: int in openings:
		holes[side] = openings[side].map(func(o: Array) -> Rect2: return _opening_rect(o, size.y))
	var grids := kit.soft_box("wall", middle, size, {"edge": 0.07, "cell": 0.7, "holes": holes, "skip": [MeshKit.TOP, MeshKit.BOTTOM]})
	for side: int in openings:
		for o: Array in openings[side]:
			_fill_opening(kit, _side(middle, size, side), _opening_rect(o, size.y), o[0], grids[side])
	kit.soft_box("earth", _place(0, size.y - 0.1, 0), Vector3(size.x - 0.3, 0.2, size.z - 0.3), {"edge": 0.0, "cell": 1.1})
	_parapet(kit, size, p.get("parapet", 0.75))
	for side: int in [MeshKit.FRONT, MeshKit.BACK, MeshKit.RIGHT, MeshKit.LEFT]:
		var frame := _side(middle, size, side)
		var wide := size.x if side in [MeshKit.FRONT, MeshKit.BACK] else size.z
		if p.get("eave", false):
			_eave(kit, frame, wide, size.y * 0.5 + 0.02, near)
		else:
			_brick_band(kit, frame, wide, size.y * 0.5 + 0.02, near)
		if side in p.get("beams", [MeshKit.FRONT, MeshKit.LEFT]):
			_beams(kit, frame, wide, size.y * 0.5 - 0.34)
	if p.has("mumti"):
		var spot: Vector2 = p["mumti"]
		_mumti(kit, _place(spot.x, size.y, spot.y, Vector3(0, p.get("mumti_turn", 0.0), 0)), near)


## The same house seen from far away: body, parapet, roof, stair-head room and dark openings.
static func _plain_house(kit: MeshKit, size: Vector3, p: Dictionary) -> void:
	var middle := _place(0, size.y * 0.5, 0)
	var bare := {"edge": 0.0, "skip": [MeshKit.TOP, MeshKit.BOTTOM]}
	kit.soft_box("wall", middle, size, bare)
	kit.soft_box("earth", _place(0, size.y - 0.05, 0), Vector3(size.x - 0.4, 0.1, size.z - 0.4), {"edge": 0.0, "skip": [MeshKit.BOTTOM]})
	for s: float in [-1.0, 1.0]:
		kit.soft_box("parapet", _place(0, size.y + 0.32, s * (size.z * 0.5 - 0.16)), Vector3(size.x, 0.7, 0.32), {"edge": 0.0})
		kit.soft_box("parapet", _place(s * (size.x * 0.5 - 0.16), size.y + 0.32, 0), Vector3(0.32, 0.7, size.z), {"edge": 0.0})
	for side in 4:
		var frame := _side(middle, size, side)
		for i in 2:
			var x := kit.rng.randf_range(-0.36, 0.36) * (size.x if side < 2 else size.z)
			kit.soft_box("dark", frame * _place(x, kit.rng.randf_range(-0.1, 0.3) * size.y * 0.5, 0.0), Vector3(0.6, 0.8, 0.06), {"edge": 0.0, "skip": [MeshKit.BACK]})
	if p.has("mumti"):
		var spot: Vector2 = p["mumti"]
		var at := _place(spot.x, size.y + 1.05, spot.y)
		kit.soft_box("wall", at, Vector3(1.75, 2.1, 1.75), bare)
		kit.soft_box("parapet", at * _place(0, 1.1, 0), Vector3(2.05, 0.18, 2.05), {"edge": 0.0})
		kit.soft_box("dark", at * _place(0, -0.2, 0.88), Vector3(0.75, 1.7, 0.05), {"edge": 0.0, "skip": [MeshKit.BACK]})


static func _opening_rect(o: Array, wall_height: float) -> Rect2:
	var x: float = o[1]
	if o[0] == "door":
		return Rect2(x - 0.62, -wall_height * 0.5, 1.24, 2.08)
	if o[0] == "niche":
		return Rect2(x - 0.50, 1.02 - wall_height * 0.5, 1.0, 0.74)
	if o[0] == "way":
		return Rect2(x - 0.62, -wall_height * 0.5, 1.24, 2.08)
	if o[0] == "shop":
		return Rect2(x - 1.25, SHOP_COUNTER - 0.04 - wall_height * 0.5, 2.5, 1.20)
	var sill: float = o[2] if o.size() > 2 else 1.25
	return Rect2(x - 0.33, sill - wall_height * 0.5, 0.66, 0.84)


static func _fill_opening(kit: MeshKit, frame: Transform3D, r: Rect2, kind: String, grid: Array) -> void:
	if kind == "door":
		kit.reveal("inside", frame, r, 0.3, "dark", grid)
		_plank_door(kit, frame, r)
	elif kind == "niche":
		kit.reveal("limewash", frame, r, 0.36, "limewash", grid)
		_lintel(kit, frame, r, 0.10)
		# The shelf the radio stands on.
		kit.soft_box("timber", frame * _place(r.get_center().x, r.position.y + 0.02, -0.12),
				Vector3(r.size.x + 0.10, 0.045, 0.40), {"edge": 0.008, "grain": Vector3.RIGHT})
	else:
		kit.reveal("inside", frame, r, 0.28, "dark", grid)
		_barred_window(kit, frame, r)


## Walls around the roof: thick, round-shouldered and a little uneven.
static func _parapet(kit: MeshKit, size: Vector3, tall: float) -> void:
	var thick := 0.32
	var sunk := 0.2
	var y := size.y + (tall - sunk) * 0.5
	var look := {"edge": 0.115, "cell": 0.42}
	for z: float in [-1.0, 1.0]:
		var rise := kit.rng.randf_range(-0.05, 0.06)
		kit.soft_box("parapet", _place(0, y + rise * 0.5, z * (size.z - thick) * 0.5 - z * 0.015),
				Vector3(size.x - 0.03, tall + sunk + rise, thick), look)
	for x: float in [-1.0, 1.0]:
		var rise := kit.rng.randf_range(-0.05, 0.06)
		kit.soft_box("parapet", _place(x * (size.x - thick) * 0.5 - x * 0.02, y + rise * 0.5, 0),
				Vector3(thick, tall + sunk + rise, size.z - thick * 1.2), look)


## The red-brown course of bricks at roof level.
static func _brick_band(kit: MeshKit, frame: Transform3D, wide: float, y: float, near: bool) -> void:
	if not near:
		kit.soft_box("band", frame * _place(0, y, 0.0), Vector3(wide + 0.08, 0.085, 0.13),
				{"edge": 0.012, "cell": 1.4, "grain": Vector3.RIGHT})
		return
	var x := -wide * 0.5 - 0.035
	while x < wide * 0.5 + 0.03:
		var length := minf(kit.rng.randf_range(0.22, 0.29), wide * 0.5 + 0.035 - x)
		kit.soft_box("band", frame * _place(x + length * 0.5, y + kit.rng.randf_range(-0.004, 0.004), kit.rng.randf_range(-0.006, 0.006)),
				Vector3(length - 0.007, 0.082, 0.14), {"edge": 0.0 if Settings.on_opengl() else 0.010, "grain": Vector3.RIGHT,
				"shift": Vector2(kit.rng.randf(), kit.rng.randf()), "color": kit.vary(0.13)})
		x += maxf(length, 0.05)


## Ends of the round roof beams, standing out of the wall.
static func _beams(kit: MeshKit, frame: Transform3D, wide: float, y: float) -> void:
	var count := int(round(wide / 0.86))
	for i in count:
		var x := (float(i) + 0.5) / count * wide - wide * 0.5 + kit.rng.randf_range(-0.05, 0.05)
		var fat := kit.rng.randf_range(0.062, 0.080)
		var reach := kit.rng.randf_range(0.27, 0.38)
		var droop := kit.rng.randf_range(-0.02, 0.012)
		kit.pole("beam", [frame * Vector3(x, y, -0.12), frame * Vector3(x + droop, y + droop, reach)],
				[fat, fat * 0.94], 10, kit.vary(0.16))


## Roof edge on a bed of twigs: a mud slab with sticks poking out from under it.
static func _eave(kit: MeshKit, frame: Transform3D, wide: float, y: float, near: bool) -> void:
	kit.soft_box("parapet", frame * _place(0, y + 0.07, 0.03), Vector3(wide + 0.32, 0.17, 0.30), {"edge": 0.05, "cell": 0.4})
	var step := 0.085 if near else 0.17
	var x := -wide * 0.5 - 0.1
	while x < wide * 0.5 + 0.1:
		var size := Vector3(kit.rng.randf_range(0.035, 0.075), kit.rng.randf_range(0.014, 0.026), 0.42)
		var turn := Vector3(kit.rng.randf_range(0.02, 0.17), kit.rng.randf_range(-0.16, 0.16), kit.rng.randf_range(-0.2, 0.2))
		kit.soft_box("twig", frame * _place(x, y - 0.035, kit.rng.randf_range(0.06, 0.15), turn), size,
				{"edge": 0.0, "grain": Vector3.BACK, "shift": Vector2(kit.rng.randf(), kit.rng.randf()), "color": kit.vary(0.25), "skip": [MeshKit.BACK]})
		x += step * kit.rng.randf_range(0.75, 1.3)


## The small room at the head of the roof stair.
static func _mumti(kit: MeshKit, at: Transform3D, near: bool) -> void:
	var size := Vector3(1.75, 2.15, 1.75)
	var middle := at * _place(0, size.y * 0.5, 0)
	var r := Rect2(-0.40, -size.y * 0.5, 0.80, 1.72)
	var grids := kit.soft_box("wall", middle, size, {"edge": 0.07, "cell": 0.6, "holes": {MeshKit.FRONT: [r]}, "skip": [MeshKit.TOP, MeshKit.BOTTOM]})
	var front := _side(middle, size, MeshKit.FRONT)
	kit.reveal("inside", front, r, 0.25, "dark", grids[MeshKit.FRONT])
	_plank_door(kit, front, r, 1)
	for side: int in [MeshKit.FRONT, MeshKit.BACK, MeshKit.RIGHT, MeshKit.LEFT]:
		_eave(kit, _side(middle, size, side), size.x, size.y * 0.5, near)
	kit.soft_box("earth", middle * _place(0, size.y * 0.5 + 0.04, 0), Vector3(size.x, 0.2, size.z), {"edge": 0.0, "cell": 0.9})


static func _lintel(kit: MeshKit, frame: Transform3D, r: Rect2, tall: float) -> void:
	kit.soft_box("timber", frame * _place(r.get_center().x, r.end.y + tall * 0.42, -0.02, Vector3(0, 0, kit.rng.randf_range(-0.012, 0.012))),
			Vector3(r.size.x + 0.42, tall, 0.17), {"edge": 0.012, "cell": 0.5, "grain": Vector3.RIGHT, "color": kit.vary(0.08)})


## Plank leaves in a timber frame, held by cross boards, with an iron ring.
static func _plank_door(kit: MeshKit, frame: Transform3D, r: Rect2, leaves: int = 2) -> void:
	_lintel(kit, frame, r, 0.17)
	var post := 0.085
	for x: float in [r.position.x + post * 0.5, r.end.x - post * 0.5]:
		kit.soft_box("timber", frame * _place(x, r.get_center().y, -0.08), Vector3(post, r.size.y, 0.12),
				{"edge": 0.008, "cell": 0.5, "grain": Vector3.UP, "shift": Vector2(x, x), "color": kit.vary(0.1)})
	kit.soft_box("timber", frame * _place(r.get_center().x, r.position.y + 0.04, -0.08), Vector3(r.size.x, 0.08, 0.15),
			{"edge": 0.01, "grain": Vector3.RIGHT})
	var inside := r.size.x - post * 2.0
	var leaf := inside / leaves
	for l in leaves:
		var x0 := r.position.x + post + l * leaf
		var boards := maxi(int(round(leaf / 0.125)), 3)
		for b in boards:
			var w := leaf / boards
			kit.soft_box("timber", frame * _place(x0 + (b + 0.5) * w, r.get_center().y + 0.03, -0.125 + kit.rng.randf_range(-0.004, 0.004)),
					Vector3(w - 0.007, r.size.y - 0.09, 0.03), {"edge": 0.005, "cell": 0.5, "grain": Vector3.UP,
					"shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.13)})
		for h: float in [0.16, 0.50, 0.86]:
			kit.soft_box("timber", frame * _place(x0 + leaf * 0.5, r.position.y + r.size.y * h, -0.098, Vector3(0, 0, kit.rng.randf_range(-0.015, 0.015))),
					Vector3(leaf - 0.05, 0.095, 0.028), {"edge": 0.006, "grain": Vector3.RIGHT,
					"shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.12)})
	# Ring and hasp by the meeting edge.
	var hand := Vector3(r.position.x + post + leaf * (0.86 if leaves == 1 else 0.90), r.position.y + r.size.y * 0.50, -0.07)
	var ring := []
	for i in 13:
		ring.append(frame * (hand + Vector3(sin(TAU * i / 12.0) * 0.038, cos(TAU * i / 12.0) * 0.038 - 0.035, 0.006)))
	var thin := []
	thin.resize(13)
	thin.fill(0.0055)
	kit.pole("iron", ring, thin, 6)
	kit.soft_box("iron", frame * Transform3D(Basis.IDENTITY, hand), Vector3(0.045, 0.045, 0.02), {"edge": 0.004})
	if leaves == 2:
		kit.soft_box("iron", frame * _place(r.get_center().x + 0.02, hand.y + 0.10, -0.072), Vector3(0.17, 0.022, 0.012), {"edge": 0.003})


## A doorway right through a wall, with a lintel on both sides. Frame and leaves come with door.gd.
static func _way_through(kit: MeshKit, frame: Transform3D, r: Rect2, thick: float, grid: Array) -> void:
	kit.reveal("inside", frame, r, thick + 0.01, "", grid)
	# The wall is hollow. Boards inside it keep hairline cracks beside the opening from showing light.
	for x: float in [r.position.x - 0.40, r.end.x + 0.40]:
		kit.soft_box("dark", frame * _place(x, r.get_center().y + 0.15, -thick * 0.5), Vector3(0.72, r.size.y + 0.30, 0.04), {"edge": 0.0})
	var behind := frame * Transform3D(Basis(Vector3.UP, PI), Vector3(r.get_center().x, 0, -thick)) * _place(-r.get_center().x, 0, 0)
	for face: Transform3D in [frame, behind]:
		_lintel(kit, face, r, 0.17)
	kit.soft_box("timber", frame * _place(r.get_center().x, r.position.y + 0.005, -thick * 0.5), Vector3(r.size.x, 0.07, thick + 0.06),
			{"edge": 0.01, "grain": Vector3.RIGHT})


## The corner shop's wide opening, with a counter board across its foot.
static func _shop_front(kit: MeshKit, frame: Transform3D, r: Rect2, thick: float, grid: Array) -> void:
	kit.reveal("inside", frame, r, thick + 0.01, "", grid)
	_lintel(kit, frame, r, 0.16)
	for x: float in [r.position.x + 0.05, r.end.x - 0.05]:
		kit.soft_box("timber", frame * _place(x, r.get_center().y, -0.08), Vector3(0.10, r.size.y, 0.12),
				{"edge": 0.008, "cell": 0.5, "grain": Vector3.UP, "shift": Vector2(x, x), "color": kit.vary(0.1)})
	for i in 3:
		kit.soft_box("timber", frame * _place(r.get_center().x, r.position.y + 0.02, 0.06 - i * 0.225), Vector3(r.size.x + (0.10 if i == 0 else -0.02), 0.045, 0.218),
				{"edge": 0.010, "cell": 0.6, "grain": Vector3.RIGHT, "shift": Vector2(i * 0.7, i * 0.31), "color": kit.vary(0.10)})


static func _barred_window(kit: MeshKit, frame: Transform3D, r: Rect2) -> void:
	_lintel(kit, frame, r, 0.10)
	var t := 0.055
	for x: float in [r.position.x + t * 0.5, r.end.x - t * 0.5]:
		kit.soft_box("timber", frame * _place(x, r.get_center().y, -0.07), Vector3(t, r.size.y, 0.08), {"edge": 0.006, "grain": Vector3.UP, "shift": Vector2(x, x)})
	kit.soft_box("timber", frame * _place(r.get_center().x, r.position.y + 0.02, -0.03), Vector3(r.size.x + 0.12, 0.05, 0.18), {"edge": 0.008, "grain": Vector3.RIGHT})
	for i in 5:
		var x := r.position.x + t + (r.size.x - t * 2.0) * (i + 1) / 6.0
		kit.pole("iron", [frame * Vector3(x, r.position.y, -0.07), frame * Vector3(x, r.end.y, -0.07)], [0.009, 0.009], 6)


## A courtyard wall standing on its own. `size` is length, height, thickness; it faces +z.
static func _shape_wall(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector3 = p.get("size", Vector3(9.0, 3.4, 0.5))
	var openings: Array = p.get("openings", [])
	var middle := _place(0, size.y * 0.5, 0)
	var holes := openings.map(func(o: Array) -> Rect2: return _opening_rect(o, size.y))
	var through := []
	for i in openings.size():
		if openings[i][0] in ["way", "shop"]:
			through.append(Rect2(-holes[i].end.x, holes[i].position.y, holes[i].size.x, holes[i].size.y))
	var grids := kit.soft_box(p.get("stuff", "wall"), middle, size, {"edge": p.get("edge", 0.13), "cell": 0.55, "holes": {MeshKit.FRONT: holes, MeshKit.BACK: through},
			"shift": p.get("shift", Vector2.ZERO), "skip": [MeshKit.BOTTOM]})
	var frame := _side(middle, size, MeshKit.FRONT)
	for i in openings.size():
		var grid: Array = grids[MeshKit.FRONT]
		if openings[i][0] == "way":
			_way_through(kit, frame, holes[i], size.z, grid)
		elif openings[i][0] == "shop":
			_shop_front(kit, frame, holes[i], size.z, grid)
		else:
			_fill_opening(kit, frame, holes[i], openings[i][0], grid)
	if p.get("band", false):
		_brick_band(kit, frame, size.x - 0.12, size.y * 0.5 - 0.72, true)
	if p.get("beams", false):
		_beams(kit, frame, size.x - 0.4, size.y * 0.5 - 1.06)


# ---------------------------------------------------------------- the courtyard and what is in it

## Trodden earth, banked up a little along the walls.
static func _shape_courtyard_floor(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector2 = p.get("size", Vector2(9, 9))
	var steps := 34
	var rows := []
	for j in steps + 1:
		var row := []
		for i in steps + 1:
			var x := (float(i) / steps - 0.5) * size.x
			var z := (float(j) / steps - 0.5) * size.y
			var to_wall := minf(size.x * 0.5 - absf(x), size.y * 0.5 - absf(z))
			var bank := 0.075 * pow(1.0 - clampf(to_wall / 0.55, 0.0, 1.0), 2.0)
			var worn := 0.018 * sin(x * 1.7 + 0.6) * cos(z * 1.3 - 0.4) + 0.010 * sin(x * 3.9 + z * 2.7)
			row.append(Vector3(x, bank + worn, z))
		rows.append(row)
	kit.sheet("ground", rows)
	# Loose stones and crumbs of plaster, mostly swept against the walls.
	for i in int(p.get("crumbs", 150)):
		var spot := Vector2(kit.rng.randf_range(-0.5, 0.5), kit.rng.randf_range(-0.5, 0.5)) * (size - Vector2(0.2, 0.2))
		if i % 3 != 0:
			var axis := i % 2
			spot[axis] = signf(spot[axis]) * (size[axis] * 0.5 - absf(kit.rng.randfn(0.0, 0.22)) - 0.06)
		var r := kit.rng.randf_range(0.008, 0.028) * (1.6 if i % 11 == 0 else 1.0)
		var turn := Vector3(kit.rng.randf(), kit.rng.randf(), kit.rng.randf()) * TAU
		kit.soft_box("earth", _place(spot.x, 0.035 + r * 0.3, spot.y, turn), Vector3(r * 2.4, r * 1.5, r * 2.0),
				{"edge": r * 0.6, "color": kit.vary(0.22)})


## A string bed: turned legs, round rails, woven rope with an open lacing at the foot.
static func _shape_manji(kit: MeshKit, p: Dictionary) -> void:
	var long := 1.92
	var wide := 1.02
	var high: float = p.get("high", 0.44)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.turned("timber", _place(sx * long * 0.5, 0, sz * wide * 0.5),
					[[0.0, 0.0], [0.040, 0.0], [0.046, 0.02], [0.041, 0.10], [0.046, 0.15], [0.040, 0.19], [0.050, 0.28],
					[0.057, 0.36], [0.056, 0.50], [0.050, 0.535], [0.030, 0.552], [0.0, 0.556]], 14, kit.vary(0.12))
	for s: float in [-1.0, 1.0]:
		kit.pole("timber", [Vector3(-long * 0.5, high, s * wide * 0.5), Vector3(0, high - 0.012, s * wide * 0.5), Vector3(long * 0.5, high, s * wide * 0.5)], [0.031, 0.028, 0.031], 10)
		kit.pole("timber", [Vector3(s * long * 0.5, high, -wide * 0.5), Vector3(s * long * 0.5, high, wide * 0.5)], [0.031, 0.031], 10)
	# The weave sags in the middle and wraps over the side rails.
	var foot := long * 0.5 - 0.34
	var rows := []
	for j in 15:
		var row := []
		var v := float(j) / 14.0 * 2.0 - 1.0
		for i in 19:
			var u := float(i) / 18.0
			var x := lerpf(-long * 0.5, foot, u)
			var sag := 0.055 * (1.0 - v * v) * sin(PI * clampf(u * 0.92 + 0.04, 0.0, 1.0))
			var roll := 0.034 * sqrt(maxf(0.0, 1.0 - pow(maxf(absf(v) - 0.93, 0.0) / 0.07, 2.0)))
			row.append(Vector3(x, high + roll - sag, v * (wide * 0.5 + 0.024)))
		rows.append(row)
	kit.sheet("weave", rows, Color.WHITE, 0.012)
	if p.get("spread", false):
		# A cotton spread thrown over the head end, hanging down one side.
		var cloth := []
		for j in 24:
			var v := float(j) / 23.0
			var over := lerpf(-0.42, 0.86, v)  # Across the bed, then down past the rail.
			var line := []
			for i in 25:
				var u := float(i) / 24.0
				var x := lerpf(-long * 0.5 + 0.07, foot - 0.12 + 0.05 * sin(v * 7.0), u)
				var dip := 0.050 * (1.0 - pow(clampf(over / (wide * 0.5), -1.0, 1.0), 2.0)) * sin(PI * clampf(u * 0.8 + 0.08, 0.0, 1.0))
				var crease := 0.010 * sin(u * 23.0 + v * 9.0) * sin(v * 17.0 + u * 5.0) + 0.006 * sin(u * 41.0 - v * 13.0)
				if over < wide * 0.5:
					line.append(Vector3(x, high + 0.052 - dip + crease, over))
				else:
					var fall := over - wide * 0.5
					var wave := 0.022 * sin(u * 16.0 + 1.0) * clampf(fall / 0.2, 0.0, 1.0)
					line.append(Vector3(x, high + 0.052 - fall, wide * 0.5 + 0.048 + wave))
			cloth.append(line)
		kit.sheet("khes", cloth, Color.WHITE, 0.005)
	kit.pole("rope", [Vector3(foot, high + 0.012, -wide * 0.5), Vector3(foot, high - 0.025, 0), Vector3(foot, high + 0.012, wide * 0.5)], [0.021, 0.021, 0.021], 7)
	for i in 13:
		var z := (float(i) / 12.0 - 0.5) * (wide - 0.14)
		var sag := 0.03 * (1.0 - pow(z / (wide * 0.5), 2.0))
		kit.pole("rope", [Vector3(foot, high + 0.014 - sag, z), Vector3(long * 0.5, high + 0.040, z * 0.97), Vector3(long * 0.5 + 0.042, high, z * 0.97)], [0.0115, 0.0115, 0.0115], 6, kit.vary(0.12))
	for i in 30:
		var s := -1.0 if i % 2 == 0 else 1.0
		var x := lerpf(-long * 0.5 + 0.09, foot, float(i) / 29.0)
		var wrap := []
		for k in 7:
			var turn := lerpf(-0.7, 3.6, k / 6.0)
			wrap.append(Vector3(x + (k - 3) * 0.004, high + sin(turn) * 0.040, s * (wide * 0.5 + cos(turn) * 0.040)))
		kit.pole("rope", wrap, [0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013], 5, kit.vary(0.12))


## Clay water pots. `shape`: "round" (narrow neck), "wide" (open mouth) or "jar" (tall, for storage).
static func _shape_ghara(kit: MeshKit, p: Dictionary) -> void:
	var k: float = p.get("scale", 1.0)
	var stuff: String = p.get("stuff", "clay")
	var outline: Array
	match p.get("shape", "round"):
		"wide":
			outline = [[0.0, 0.0], [0.07, 0.0], [0.13, 0.03], [0.17, 0.09], [0.175, 0.15], [0.15, 0.205], [0.128, 0.225],
					[0.132, 0.245], [0.150, 0.262], [0.147, 0.272], [0.128, 0.262], [0.112, 0.235], [0.128, 0.20], [0.150, 0.14], [0.10, 0.03], [0.0, 0.02]]
		"jar":
			outline = [[0.0, 0.0], [0.12, 0.0], [0.17, 0.04], [0.235, 0.16], [0.275, 0.30], [0.280, 0.42], [0.245, 0.54], [0.175, 0.62],
					[0.140, 0.645], [0.136, 0.675], [0.160, 0.705], [0.168, 0.718], [0.158, 0.727], [0.126, 0.70], [0.116, 0.655], [0.150, 0.61], [0.20, 0.50], [0.0, 0.30]]
		_:
			outline = [[0.0, 0.0], [0.06, 0.0], [0.125, 0.025], [0.190, 0.085], [0.222, 0.165], [0.218, 0.240], [0.180, 0.315], [0.125, 0.358],
					[0.092, 0.376], [0.087, 0.402], [0.102, 0.428], [0.112, 0.438], [0.106, 0.447], [0.082, 0.430], [0.072, 0.395], [0.09, 0.35], [0.14, 0.28], [0.0, 0.12]]
	kit.turned(stuff, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3.ZERO), outline, 30, kit.vary(0.12))


## A wooden table radio facing +z: cabinet, cloth grille, dial (lit, or `dark`) and three knobs.
static func _shape_radio(kit: MeshKit, p: Dictionary) -> void:
	kit.stiff = true
	kit.soft_box("cabinet", _place(0, 0.17, 0), Vector3(0.52, 0.33, 0.21), {"edge": 0.035, "grain": Vector3.RIGHT})
	kit.soft_box("cabinet", _place(0, 0.012, 0.005), Vector3(0.55, 0.024, 0.235), {"edge": 0.008, "grain": Vector3.RIGHT, "color": Color(0.7, 0.7, 0.7)})
	kit.soft_box("grille", _place(-0.105, 0.185, 0.104), Vector3(0.25, 0.225, 0.008), {"edge": 0.002})
	for x: float in [-0.170, -0.105, -0.040]:
		kit.soft_box("cabinet", _place(x, 0.185, 0.110), Vector3(0.013, 0.235, 0.012), {"edge": 0.004, "grain": Vector3.UP})
	for y: float in [0.068, 0.302]:
		kit.soft_box("cabinet", _place(-0.105, y, 0.110), Vector3(0.272, 0.013, 0.014), {"edge": 0.004, "grain": Vector3.RIGHT})
	for x: float in [-0.236, 0.026]:
		kit.soft_box("cabinet", _place(x, 0.185, 0.110), Vector3(0.013, 0.247, 0.014), {"edge": 0.004, "grain": Vector3.UP})
	kit.soft_box("dull_glass" if p.get("dark", false) else "dial", _place(0.142, 0.235, 0.105), Vector3(0.155, 0.095, 0.006), {"edge": 0.0})
	for i in 9:
		kit.soft_box("iron", _place(0.078 + i * 0.016, 0.222 + (i % 2) * 0.004, 0.109), Vector3(0.0016, 0.018 + (i % 2) * 0.008, 0.002), {"edge": 0.0})
	kit.soft_box("madder", _place(0.158, 0.235, 0.110), Vector3(0.0022, 0.080, 0.002), {"edge": 0.0})
	for side: Array in [[0.142, 0.288, 0.175, 0.012], [0.142, 0.182, 0.175, 0.012]]:
		kit.soft_box("brass", _place(side[0], side[1], 0.108), Vector3(side[2], side[3], 0.010), {"edge": 0.003})
	for x: float in [0.080, 0.142, 0.204]:
		kit.turned("cabinet", _place(x, 0.105, 0.100, Vector3(PI * 0.5, 0, 0)),
				[[0.024, 0.0], [0.024, 0.006], [0.019, 0.010], [0.0175, 0.026], [0.014, 0.030], [0.0, 0.031]], 16, Color(0.55, 0.55, 0.55))


static func _shape_ladder(kit: MeshKit, p: Dictionary) -> void:
	var length: float = p.get("length", 4.1)
	for s: float in [-1.0, 1.0]:
		kit.pole("twig", [Vector3(s * 0.23, 0, 0), Vector3(s * 0.215, length * 0.5, 0.015), Vector3(s * 0.19, length, 0)], [0.034, 0.031, 0.027], 9, Color(0.82, 0.78, 0.70))
	var rungs := int(length / 0.34)
	for i in rungs:
		var y := 0.28 + i * 0.34
		var tilt := kit.rng.randf_range(-0.012, 0.012)
		kit.pole("twig", [Vector3(-0.29, y + tilt, 0.02), Vector3(0.28, y - tilt, 0.02)], [0.016, 0.015], 7, kit.vary(0.12, Color(0.86, 0.82, 0.74)))


## Firewood and thin branches leaning in a corner.
static func _shape_stick_bundle(kit: MeshKit) -> void:
	for i in 26:
		var foot := Vector3(kit.rng.randfn(0.0, 0.17), 0.02, kit.rng.randfn(0.0, 0.10) + 0.42)
		var top := Vector3(kit.rng.randfn(0.0, 0.20), kit.rng.randf_range(1.0, 1.9), kit.rng.randf_range(-0.02, 0.08))
		var bow := (foot + top) * 0.5 + Vector3(kit.rng.randfn(0.0, 0.03), 0, kit.rng.randfn(0.0, 0.03))
		var fat := kit.rng.randf_range(0.007, 0.019)
		kit.pole("twig", [foot, bow, top], [fat, fat * 0.9, fat * 0.55], 5, kit.vary(0.25, Color(0.72, 0.66, 0.60)))


## Poles holding up a roof of reeds and sticks: shade beside a lane.
static func _shape_shelter(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector2 = p.get("size", Vector2(3.4, 2.6))
	var high: float = p.get("height", 2.25)
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [-0.5, 0.5]:
			var lean := Vector3(kit.rng.randf_range(-0.06, 0.06), 0, kit.rng.randf_range(-0.06, 0.06))
			var foot := Vector3(x * size.x, -0.1, z * size.y)
			var head := foot + lean + Vector3(0, high + 0.1 + z * 0.16, 0)
			kit.pole("beam", [foot, (foot + head) * 0.5 + lean * 0.4, head], [0.055, 0.050, 0.044], 8, kit.vary(0.12))
	for z: float in [-0.5, 0.0, 0.5]:
		kit.pole("beam", [Vector3(-size.x * 0.56, high + z * 0.16, z * size.y), Vector3(size.x * 0.56, high + z * 0.16 + 0.03, z * size.y)], [0.045, 0.040], 8, kit.vary(0.1))
	for layer in 3:
		var x := -size.x * 0.58
		while x < size.x * 0.58:
			var length := size.y * kit.rng.randf_range(0.95, 1.22)
			var slide := kit.rng.randf_range(-0.16, 0.16)
			var turn := Vector3(-0.061 + kit.rng.randf_range(-0.02, 0.02), kit.rng.randf_range(-0.07, 0.07), kit.rng.randf_range(-0.3, 0.3))
			kit.soft_box("twig", _place(x, high + 0.055 + layer * 0.026 + kit.rng.randf_range(-0.012, 0.012), slide, turn),
					Vector3(kit.rng.randf_range(0.03, 0.09), 0.014, length), {"edge": 0.0, "cell": 0.9, "grain": Vector3.BACK,
					"shift": Vector2(kit.rng.randf(), kit.rng.randf()), "color": kit.vary(0.24, Color(1.08, 1.0, 0.88))})
			x += kit.rng.randf_range(0.045, 0.085)
	for z: float in [-0.30, 0.22]:
		kit.pole("twig", [Vector3(-size.x * 0.6, high + 0.15 + z * 0.16, z * size.y), Vector3(size.x * 0.6, high + 0.17 + z * 0.16, z * size.y)], [0.020, 0.017], 6, kit.vary(0.1))


## A painted tin trunk with folded bedding on top.
## `bare`: without the quilts folded on its lid.
static func _shape_trunk_box(kit: MeshKit, p: Dictionary) -> void:
	kit.soft_box("tin", _place(0, 0.045 + 0.19, 0), Vector3(0.92, 0.38, 0.50), {"edge": 0.012})
	kit.soft_box("tin", _place(0, 0.455, 0), Vector3(0.94, 0.07, 0.52), {"edge": 0.016, "color": Color(0.92, 0.92, 0.92)})
	for x: float in [-0.44, 0.44]:
		for z: float in [-0.22, 0.22]:
			kit.soft_box("timber", _place(x * 0.92, 0.0225, z), Vector3(0.09, 0.05, 0.09), {"edge": 0.004, "grain": Vector3.RIGHT})
	for x: float in [-0.30, 0.30]:
		kit.soft_box("iron", _place(x, 0.24, 0.252), Vector3(0.035, 0.38, 0.006), {"edge": 0.0})
	kit.soft_box("brass", _place(0, 0.405, 0.264), Vector3(0.075, 0.10, 0.014), {"edge": 0.005})
	if p.get("bare", false):
		return
	var y := 0.492
	for fold: Array in [["quilt", 0.10, 0.80, 0.44, Color(0.98, 0.96, 0.92)], ["madder", 0.085, 0.76, 0.42, Color(0.95, 0.92, 0.90)], ["khes", 0.075, 0.74, 0.43, Color.WHITE], ["quilt", 0.055, 0.60, 0.38, Color(0.92, 0.88, 0.80)]]:
		kit.soft_box(fold[0], _place(kit.rng.randf_range(-0.03, 0.03), y + fold[1] * 0.5, kit.rng.randf_range(-0.01, 0.015), Vector3(0, kit.rng.randf_range(-0.05, 0.05), 0)),
				Vector3(fold[2], fold[1], fold[3]), {"edge": fold[1] * 0.46, "cell": 0.10, "color": fold[4]})
		y += fold[1] - 0.004


static func _shape_loose_planks(kit: MeshKit) -> void:
	for i in 4:
		var length := kit.rng.randf_range(1.5, 2.2)
		var lean := kit.rng.randf_range(0.20, 0.28)
		kit.soft_box("timber", _place((i - 1.5) * 0.17, length * 0.5 * cos(lean), 0.08 + length * 0.5 * sin(lean) + i * 0.012, Vector3(-lean, kit.rng.randf_range(-0.1, 0.1), kit.rng.randf_range(-0.05, 0.05))),
				Vector3(kit.rng.randf_range(0.13, 0.19), length, 0.028), {"edge": 0.005, "cell": 0.6, "grain": Vector3.UP,
				"shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.16)})


## Washing thrown over a wall `thick` metres deep, facing +z, hanging from y = 0.
static func _shape_draped_cloth(kit: MeshKit, p: Dictionary) -> void:
	var wide: float = p.get("wide", 1.0)
	var drop: float = p.get("drop", 0.95)
	var thick: float = p.get("thick", 0.34)
	var phase := kit.rng.randf() * TAU
	# Down the back a little way, over the rounded top, then down the front.
	var path := PackedVector2Array()
	for i in 4:
		path.append(Vector2(-thick * 0.5 - 0.02, -0.34 + i * 0.09))
	for i in 7:
		var turn := PI - PI * i / 6.0
		path.append(Vector2(cos(turn) * (thick * 0.5 + 0.015), -0.08 + sin(turn) * 0.10))
	for i in range(1, 13):
		path.append(Vector2(thick * 0.5 + 0.02, -0.08 - drop * i / 12.0))
	var rows := []
	for j in path.size():
		var row := []
		var hang := clampf((j - 10) / 12.0, 0.0, 1.0)
		for i in 31:
			var u := float(i) / 30.0 - 0.5
			var fold := (sin(u * 19.0 + phase) * 0.6 + sin(u * 33.0 + phase * 1.7) * 0.4) * (0.006 + 0.030 * hang)
			var narrow := 1.0 - 0.10 * hang
			var uneven := 0.05 * sin(u * 3.0 + phase) * hang
			row.append(Vector3(u * wide * narrow, path[j].y - uneven, path[j].x + absf(fold) * 0.8 + fold * 0.5))
		rows.append(row)
	kit.sheet(p.get("cloth", "indigo"), rows, Color.WHITE, 0.004)


# ---------------------------------------------------------------- trees

static func _shape_tree_wood(kit: MeshKit, p: Dictionary) -> void:
	var tall: float = p.get("tall", 7.0)
	var bark := Color(0.62, 0.56, 0.52)
	if p.has("habit"):
		_field_tree(kit,p)
		return
	var fork := Vector3(0.15, tall * 0.42, -0.1)
	kit.pole("beam", [Vector3(0, -0.2, 0), Vector3(-0.08, tall * 0.2, 0.05), fork], [0.30, 0.21, 0.17], 12, bark)
	for clump: Array in _crown(p):
		var tip: Vector3 = clump[0]
		var bend := fork.lerp(tip, 0.55) + Vector3(0, -0.12 * tall * 0.2, 0)
		kit.pole("beam", [fork, bend, tip], [0.11, 0.065, 0.02], 7, bark)


## A small number of branching limbs carries several bunches of leaves.
## Each cluster of four shares a shoulder, with a different rise and turn.
static func _field_tree(kit: MeshKit, p: Dictionary) -> void:
	var height: float = p["tall"]
	var split := height * (0.23 if p.habit=="wide" else 0.32)
	var oak := Color(0.53,0.56,0.56)
	var rng := RandomNumberGenerator.new()
	rng.seed = p.seed+392
	var base := Vector3(0,-0.22,0)
	var middle := Vector3(0.18,split*0.6,0.05)
	var fork := Vector3(-0.12,split,0.08)
	var thickness := height*(0.046 if p.habit=="wide" else 0.032)
	kit.pole("beam",[base,middle.lerp(base,0.70),middle,middle.lerp(fork,0.42)+Vector3.RIGHT*0.066,fork],[thickness*1.32,thickness,thickness*0.89,thickness*0.71,thickness*0.64],10,oak)
	for n in 5:
		var root := Vector3(cos(n*1.257),0,sin(n*1.257))*thickness
		kit.pole("beam",[root*2.7-Vector3.UP*0.095,root*1.4+Vector3.UP*0.14,middle*0.34+root*0.64],[0.061,0.124,0.093],6,oak)
	var canopy := _crown(p)
	var limb := Vector3.ZERO
	var origin := Vector3.ZERO
	for i in canopy.size():
		var goal: Vector3 = canopy[i][0]
		if i%4==0:
			var next := fork.lerp(goal,0.29)
			origin = fork.lerp(middle,rng.randf_range(0,0.47))
			next.y -= 0.17
			limb = fork.lerp(goal,0.66)
			limb.x += rng.randf_range(-0.33,0.31)
			limb.y -= 0.18
			kit.pole("beam",[origin,next,next.lerp(limb,0.5)+Vector3(0.071,0.13,-0.09),limb],[thickness*0.56,thickness*0.38,thickness*0.31,thickness*0.21],7,oak)
		var branch := limb
		var bend := branch.lerp(goal,0.63)+Vector3(rng.randf_range(-0.18,0.18),rng.randf_range(-0.35,0.1),0)
		kit.pole("beam",[branch,bend,goal],[thickness*0.21,thickness*0.11,0.014],5,oak)


## Leafy masses that make up the crown: [centre, radius].
static func _crown(p: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = p.get("seed", 1)
	var tall: float = p.get("tall", 7.0)
	var spread: float = p.get("spread", 3.0)
	var clumps := []
	var count: int = p.get("clumps", 21)
	if p.has("habit"):
		var wide: bool = p.habit=="wide"
		var high: bool = p.habit=="tall"
		var centre := Vector3.ZERO
		for i in count:
			if i%4==0:
				var a := i*0.6+rng.randf_range(-0.4,0.4)
				var reach := sqrt((i+3.0)/count)
				var level := lerpf(0.93,0.57 if not wide else 0.49,reach)
				if high:
					level = lerpf(0.96,0.41,reach)
				centre = Vector3(cos(a)*spread*reach,tall*level+rng.randf_range(-0.5,0.64),sin(a)*spread*reach)
			var branch := Vector3(rng.randfn(0,0.55),rng.randfn(0,0.42),rng.randfn(0,0.49)).limit_length(0.91)
			clumps.append([centre+branch,rng.randf_range(0.78,1.23)*maxf(1,spread*0.32)])
		return clumps
	for i in count:
		var turn := i * 2.399 + rng.randf() * 0.5
		var out := sqrt((i + 0.5) / count)
		var y := tall * lerpf(0.90, 0.60, out) + rng.randf_range(-0.35, 0.35)
		clumps.append([Vector3(cos(turn) * out * spread, y, sin(turn) * out * spread), rng.randf_range(0.75, 1.25) * spread * 0.31])
	return clumps


static func _add_leaves(root: Node3D, p: Dictionary) -> void:
	var leaves := MultiMeshInstance3D.new()
	leaves.name = "leaves"
	leaves.material_override = _leaf_material()
	root.add_child(leaves)
	var key := "leaves" + str(p)
	if _shapes.has(key):
		leaves.multimesh = _shapes[key]
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = p.get("seed", 1) + 100
	var clumps := _crown(p)
	var per: int = p.get("sprays", 130)
	var card := QuadMesh.new()
	card.size = Vector2.ONE * float(p.get("spray_size", 0.62))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true
	many.mesh = card
	many.instance_count = clumps.size() * per
	var core := Vector3(0, float(p.get("tall", 7.0)) * 0.66, 0)
	var n := 0
	for clump: Array in clumps:
		var centre: Vector3 = clump[0]
		var radius: float = clump[1]
		for i in per:
			var way := Vector3(rng.randfn(), rng.randfn() * 0.75, rng.randfn()).normalized()
			var reach := rng.randf_range(0.37, 1.25 if p.has("habit") else 1.38)
			var at := centre + way * radius * reach * Vector3(1.0, 0.55, 1.0)
			var facing := (way + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.55).normalized()
			var basis := Basis.looking_at(facing, Vector3(0.1, 1.0, 0.05).normalized()).rotated(facing, rng.randf() * TAU)
			many.set_instance_transform(n, Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.7, 1.15)), at))
			var out := ((at - core).normalized() * 0.65 + way * 0.55 + Vector3(0, 0.25, 0)).normalized()
			many.set_instance_custom_data(n, Color(out.x * 0.5 + 0.5, out.y * 0.5 + 0.5, out.z * 0.5 + 0.5, rng.randf() * 0.999))
			# Leaves deep in the crown get less light.
			var depth := clampf((at - core).length() / float(p.get("spread", 3.0)), 0.0, 1.0)
			var light := lerpf(0.62, 1.05, depth) * rng.randf_range(0.88, 1.10)
			var hue: Color = p.get("hue",Color.WHITE)
			many.set_instance_color(n, Color(light, light, light)*hue)
			n += 1
	leaves.multimesh = many
	_shapes[key] = many


## Many trees of one kind, drawn at one go. For those on the horizon.
static func create_grove(params: Dictionary, spots: Array[Transform3D]) -> Node3D:
	var root := Node3D.new()
	root.name = "grove"
	var tree := create("tree", params)
	for part: GeometryInstance3D in tree.get_children():
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		if part is MultiMeshInstance3D:
			var one: MultiMesh = part.multimesh
			many.use_custom_data = true
			many.use_colors = true
			many.mesh = one.mesh
			many.instance_count = one.instance_count * spots.size()
			for i in one.instance_count:
				var at := one.get_instance_transform(i)
				var shade := one.get_instance_color(i)
				var custom := one.get_instance_custom_data(i)
				var out := Vector3(custom.r, custom.g, custom.b) * 2.0 - Vector3.ONE
				for k in spots.size():
					var n := k * one.instance_count + i
					var way := (spots[k].basis * out) * 0.5 + Vector3.ONE * 0.5
					many.set_instance_transform(n, spots[k] * at)
					many.set_instance_color(n, shade * (Color(0.96+0.11*sin(k*2.53),1.0,1.0+0.15*sin(k*1.57)) if params.has("habit") else Color.WHITE))
					many.set_instance_custom_data(n, Color(way.x, way.y, way.z, custom.a))
		else:
			many.mesh = (part as MeshInstance3D).mesh
			many.instance_count = spots.size()
			for k in spots.size():
				many.set_instance_transform(k, spots[k])
		var crowd := MultiMeshInstance3D.new()
		crowd.multimesh = many
		crowd.material_override = part.material_override
		crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(crowd)
	tree.free()
	return root


static func _leaf_material() -> ShaderMaterial:
	if not _materials.has("leaves"):
		var m := ShaderMaterial.new()
		m.shader = LeavesShader
		m.set_shader_parameter("leaves_tex", load(TEXTURES + "leaves.webp"))
		_materials["leaves"] = m
	return _materials["leaves"]
