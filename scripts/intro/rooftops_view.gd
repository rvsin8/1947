extends TextureRect
## The Lahore rooftops shot. The project's reference picture is split into depth layers, with what
## each layer hides painted in behind it, so the camera can glide forward through the picture.
## It has its own small 3D world, shown full screen and faded over the courtyard scene.

const LayerShader: Shader = preload("res://shaders/rooftop_layer.gdshader")
const PersonShader: Shader = preload("res://shaders/rooftop_person.gdshader")
const TEXTURES := "res://assets/textures/rooftops/"

## Size of the reference picture, and the vertical field of view it is laid out for.
const PICTURE := Vector2(1876, 1056)
const FOV := 62.0
## Turns the picture's nearness values into metres: the closest roof edge is about 4 m away.
const DEPTH_SCALE := 31.0
const GRID_STEP := 6.0
# Nearest layer first: left, top, right, bottom in picture pixels.
const LAYERS: Array[Vector4] = [
	Vector4(360, 624, 1536, 1056), Vector4(0, 594, 1876, 1056), Vector4(0, 492, 1876, 1020),
	Vector4(0, 402, 1876, 864), Vector4(0, 0, 1876, 654),
]
# [picture box, feet at the start of the shot, feet at the end, step phase].
# Feet are picture x, y and the nearness of the ground there.
const PEOPLE: Array = [
	[Rect2(180.6, 714.0, 35.0, 70.1), Vector3(198, 783, 2.60), Vector3(178, 741, 2.15), 0.0],
	[Rect2(215.9, 681.1, 28.1, 60.5), Vector3(230, 740.6, 2.15), Vector3(247, 768, 2.44), 1.9],
	[Rect2(1567.5, 674.8, 24.3, 55.8), Vector3(1580, 729.6, 2.15), Vector3(1556, 762, 2.40), 3.4],
]
## How long the people take to walk their stretch of lane.
const WALK_SECONDS := 24.0
## Draw order in the depth buffer: five layers, with the people between the lane and the walls.
const SLOTS := 6.0
const LAYER_SLOT: Array[float] = [5.0, 4.0, 2.0, 1.0, 0.0]
const PEOPLE_SLOT := 3.0

var world: SubViewport
var camera: Camera3D

var _focal := focal()
var _widest_fov := FOV
var _materials: Array[ShaderMaterial] = []
var _people: Array[MeshInstance3D] = []


## The picture's focal length, in picture pixels.
static func focal() -> float:
	return PICTURE.y * 0.5 / tan(deg_to_rad(FOV * 0.5))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	_build_world()
	texture = world.get_texture()
	get_viewport().size_changed.connect(_fit)
	_fit()


## Render at the window's real resolution, not the 1280 x 720 the interface is laid out in.
func _fit() -> void:
	var shown := get_viewport_rect().size * get_viewport().get_final_transform().get_scale()
	world.size = Vector2i(shown.round()).max(Vector2i(16, 16))
	# On a window wider than the picture, zoom in until the picture's sides are out of view.
	var aspect := float(world.size.x) / float(world.size.y)
	_widest_fov = minf(FOV, rad_to_deg(2.0 * atan(PICTURE.x * 0.5 / _focal / aspect))) - 0.15


func _build_world() -> void:
	world = SubViewport.new()
	world.name = "RooftopWorld"
	world.own_world_3d = true
	world.msaa_3d = Viewport.MSAA_4X
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(world)

	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 0.1
	camera.far = 200.0
	# The picture is already lit and graded; show it as it is.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0.72, 0.66, 0.54)
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	camera.environment = plain
	world.add_child(camera)
	camera.current = true

	for i in range(LAYERS.size() - 1, -1, -1):
		_add_layer(i)
	for i in PEOPLE.size():
		_add_person(i)


func _add_layer(i: int) -> void:
	var rect := LAYERS[i]
	var depth: Texture2D = load(TEXTURES + "depth%d.png" % i)
	var m := ShaderMaterial.new()
	m.shader = LayerShader
	m.render_priority = int(LAYER_SLOT[i])
	m.set_shader_parameter("layer_tex", load(TEXTURES + "layer%d.webp" % i))
	m.set_shader_parameter("depth_tex", depth)
	m.set_shader_parameter("rect", rect)
	m.set_shader_parameter("picture", PICTURE)
	m.set_shader_parameter("focal", _focal)
	m.set_shader_parameter("depth_scale", DEPTH_SCALE)
	m.set_shader_parameter("grid_step", GRID_STEP)
	m.set_shader_parameter("slot", LAYER_SLOT[i])
	m.set_shader_parameter("slots", SLOTS)
	if i == LAYERS.size() - 1:
		m.set_shader_parameter("drifting", true)
		m.set_shader_parameter("motion_tex", load(TEXTURES + "motion.png"))
	elif i == LAYERS.size() - 2:
		m.set_shader_parameter("leaf_sway", 1.0)
	_materials.append(m)

	var grid := PlaneMesh.new()
	grid.size = Vector2.ONE
	grid.subdivide_width = depth.get_width() - 2
	grid.subdivide_depth = depth.get_height() - 2
	var mesh := MeshInstance3D.new()
	mesh.name = "Layer%d" % i
	mesh.mesh = grid
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader moves every vertex, so tell the culling where the layer really is.
	mesh.custom_aabb = AABB(Vector3(-80, -60, -80), Vector3(160, 120, 80))
	world.add_child(mesh)


func _add_person(i: int) -> void:
	var spec: Array = PEOPLE[i]
	var box: Rect2 = spec[0]
	var feet: Vector3 = spec[1]
	var away := DEPTH_SCALE / feet.z
	var m := ShaderMaterial.new()
	m.shader = PersonShader
	m.render_priority = int(PEOPLE_SLOT)
	m.set_shader_parameter("person_tex", load(TEXTURES + "person%d.webp" % i))
	m.set_shader_parameter("slot", PEOPLE_SLOT)
	m.set_shader_parameter("slots", SLOTS)
	m.set_shader_parameter("phase", spec[3])
	_materials.append(m)
	var quad := QuadMesh.new()
	quad.size = box.size * away / _focal
	var mesh := MeshInstance3D.new()
	mesh.name = "Person%d" % i
	mesh.mesh = quad
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta("above_feet", _unproject(box.get_center(), away) - _on_ground(feet))
	world.add_child(mesh)
	_people.append(mesh)


## Where a picture pixel sits in the world, `away` metres in front of the starting camera.
func _unproject(pixel: Vector2, away: float) -> Vector3:
	var ray := Vector2(pixel.x - PICTURE.x * 0.5, PICTURE.y * 0.5 - pixel.y) / _focal
	return Vector3(ray.x, ray.y, -1.0) * away


## A point given as picture x, y and nearness.
func _on_ground(point: Vector3) -> Vector3:
	return _unproject(Vector2(point.x, point.y), DEPTH_SCALE / point.z)


## Shows the shot at `seconds` since it began, `travel` (0..1) of the way along the glide.
func show_at(seconds: float, travel: float, opacity: float) -> void:
	visible = opacity > 0.001
	modulate.a = opacity
	world.render_target_update_mode = (
			SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED)
	if not visible:
		return
	# Starts exactly on the reference picture, then eases forward, up and to the right over the roofs.
	camera.position = Vector3(0.62, 0.26, -1.25) * travel
	camera.fov = minf(lerpf(FOV, 55.0, travel), _widest_fov)
	for m in _materials:
		m.set_shader_parameter("clock", seconds)
	for i in _people.size():
		var walked := clampf(seconds / WALK_SECONDS, 0.0, 1.0)
		var feet := _on_ground(PEOPLE[i][1]).lerp(_on_ground(PEOPLE[i][2]), walked)
		_people[i].position = feet + (_people[i].get_meta("above_feet") as Vector3)
