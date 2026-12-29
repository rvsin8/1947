extends Node3D
## Who reached first? A short insert in the two rooms on 14 August.
## The hands are built in millimetres. The eye and the microphones stay
## with the seated child, who can turn out of the shot at any time.

const Craft := preload("res://scripts/world/detail/craft.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const Shopkeeper := preload("res://scripts/world/detail/shopkeeper.gd")
const Settings := preload("res://scripts/core/settings.gd")
const AtNight := preload("res://assets/meshes/at_night.glb")
const SkinShader := preload("res://shaders/small_hands.gdshader")
const LAYER := 1 << 18
const TARGET := Vector3(0.0, 0.012, 0.0)
const MM := 0.001
const TIME := 3.1

var _eye: Camera3D
var _lens: Camera3D
var _key: SpotLight3D
var _older: MeshInstance3D
var _younger: MeshInstance3D
var _given: bool
var _lamp: bool
var _age := 0.0
var _start: Vector3


func _init(eyes: Camera3D, lamp: bool) -> void:
	name = "TwoHands"
	visible = false
	_eye = eyes
	_lamp = lamp
	var pair := AtNight.instantiate() as Node3D
	# The close-up uses the same hands as Handclasp in the room.
	# Reflect the two source poses together so contact stays exact.
	pair.scale = Vector3(-1.0, 1.0, 1.0)
	add_child(pair)
	_older = _hand(pair,false)
	_younger = _hand(pair,true)
	_ground()
	_light()
	_lens = Camera3D.new()
	_lens.name = "InHerLap"
	_lens.cull_mask = LAYER
	_lens.near = 0.03
	_lens.far = 1.1
	var fill := Environment.new()
	fill.background_mode = Environment.BG_COLOR
	fill.background_color = Color(0.046,0.046,0.085)
	fill.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	fill.ambient_light_color = Color(0.64,0.76,0.94) if lamp else Color(0.62,0.69,0.93)
	fill.ambient_light_energy = 0.27 if lamp else 0.21
	_lens.environment = fill
	add_child(_lens)
	for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		part.layers = LAYER


func _ready() -> void:
	set_process(false)


func reveal(given: bool) -> void:
	_given = given
	visible = true
	set_process(true)
	_start = _eye.global_basis.z
	# Keep both lenses at the same point, with the same azimuth. Only the
	# insert camera sees this set and its two small lights.
	_compose(0.0)
	global_basis = Basis(Vector3.UP, _eye.global_rotation.y)
	global_position = _eye.global_position - global_basis * _lens.position
	_lens.make_current()


func _exit_tree() -> void:
	if is_instance_valid(_eye) and _eye.is_inside_tree() and _lens.current:
		_eye.make_current()


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME or not is_instance_valid(_eye) or not _lens.current or _eye.global_basis.z.dot(_start) < 0.988:
		visible = false
		if is_instance_valid(_eye) and _lens.current:
			_eye.make_current()
		queue_free()
		return
	_compose(_age)


func _compose(t: float) -> void:
	var settle := 0.5 if Settings.steady_view else smoothstep(0.0,TIME,t)
	var width := get_viewport().get_visible_rect().size.aspect()
	_lens.fov = rad_to_deg(2.0 * atan(maxf(0.246, 0.34 / width)))
	_lens.position = TARGET + Vector3(0.0,0.269,0.213) * lerpf(1.045,0.952,settle)
	_lens.look_at_from_position(_lens.global_position, to_global(TARGET), global_basis.y)
	var reach := smoothstep(0.02,0.88,t) if _given else 1.0
	var let_go := 0.0 if _given else smoothstep(1.28,3.24,t)
	var clasp := smoothstep(0.61,1.57,t) if _given else 0.17 * (1.0 - let_go)
	var answer := smoothstep(1.26,1.9,t) if _given else 1.0 - smoothstep(0.44,1.85,t)
	var squeeze := answer * (1.0 - 0.26 * smoothstep(2.06,2.65,t))
	var first := 1.0 - reach
	var lift := 0.003 * clasp + 0.002 * squeeze
	_older.position = Vector3(-0.005 - 0.058 * first, lift - 0.017 * first, 0.002 + 0.019 * first)
	_older.rotation = Vector3(0.034 - first * 0.22, 0.26 + 0.14 * first, 0.02 + 0.04 * first)
	_older.set_blend_shape_value(0,clasp)
	(_older.material_override as ShaderMaterial).set_shader_parameter("lift",0.00565*sin(PI*clasp))
	var raise := 0.0 if _given else squeeze * 0.00077
	_younger.position = Vector3(0.006 + 0.074 * let_go, 0.0226 + lift + raise + 0.011 * first + 0.007 * sin(PI*let_go),
			-0.001 - 0.013 * first - 0.027 * let_go)
	_younger.rotation = Vector3(0.118 - first * 0.09, PI + 0.39 - 0.08 * clasp, -0.012 - 0.064 * first + 0.12 * let_go)
	_younger.set_blend_shape_value(0,squeeze)
	var flame := 1.0 if not _lamp or Settings.steady_view else 1.0 + sin(t * 6.1)*0.026 + sin(t * 17.0)*0.011
	_key.light_energy = flame * (0.61 if _lamp else 0.54) * (1.0 if Settings.on_opengl() else 1.58)


func _light() -> void:
	_key = SpotLight3D.new()
	_key.position = Vector3(-0.258,0.29,-0.073)
	_key.basis = Basis.looking_at(TARGET - _key.position)
	_key.spot_range = 0.78
	_key.spot_angle = 33.0
	_key.spot_angle_attenuation = 1.25
	_key.light_color = Color(1.0,0.767,0.498) if _lamp else Color(0.648,0.795,1.0)
	_key.layers = LAYER
	_key.light_cull_mask = LAYER
	_key.shadow_enabled = true
	_key.shadow_caster_mask = LAYER
	_key.shadow_bias = 0.023
	_key.shadow_normal_bias = 0.52
	add_child(_key)
	var edge := OmniLight3D.new()
	edge.position = Vector3(0.106,0.053,-0.153)
	edge.light_color = Color(0.55,0.72,1.0) if _lamp else Color(1.0,0.66,0.42)
	edge.light_energy = 0.12 if _lamp else 0.059
	edge.omni_range = 0.29
	edge.layers = LAYER
	edge.light_cull_mask = LAYER
	add_child(edge)
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(0.015,0.165,0.168)
	bounce.light_color = Color(0.87,0.72,0.71) if _lamp else Color(0.57,0.68,0.89)
	bounce.light_energy = 0.064 if _lamp else 0.042
	bounce.omni_range = 0.44
	bounce.layers = LAYER
	bounce.light_cull_mask = LAYER
	add_child(bounce)


## A few stripes of the neighbour's dark red dhurrie, or the plain
## blue folds on our knees. Keep the centre clear of the edge of a stripe.
func _ground() -> void:
	var k := Craft.new(893)
	k.steady = true
	var rows := []
	for j in 72:
		var z := -0.41 + 0.76 * j / 71.0
		var row := []
		for i in 131:
			var x := (i-65)*0.006
			var rise := 0.006 * sin(37.0*x - 14.0*z) + 0.002*sin(73.0*x+11.0*z)
			row.append(Vector3(x, -0.058 + rise, z))
		rows.append(row)
	k.sheet("cloth",rows)
	var bag := k._bag("cloth")
	for i in bag.points.size():
		var p := bag.points[i]
		var border := absf(wrapf(p.x + p.z*0.55, -0.14,0.14))
		var red := Color(0.117,0.008,0.012).lerp(Color(0.014,0.019,0.032), smoothstep(0.087,0.095,border))
		var dye := red.lerp(Color(0.42,0.238,0.081), 1.0-smoothstep(0.002,0.009,absf(border-0.079))) if _lamp else Offer.INDIGO
		var occlusion := smoothstep(0.012,0.10,absf(p.z + 0.30*p.x))
		bag.colors[i] = dye * ((0.27 + 0.68 * occlusion) * (1.0 - smoothstep(0.03,0.30,p.length())*0.75))
	k.hang(self, "Below", 0.0, false)


## The seated girl offers her left hand. Kiran supports it with her
## right. Sleeves and cuffs move with the wrists, the digits bend freely.
func _hand(pair: Node, little: bool) -> MeshInstance3D:
	var hand := pair.find_child("LittleSister" if little else "Kiran", true, false) as MeshInstance3D
	var skin := ShaderMaterial.new()
	skin.shader = SkinShader
	var dye := Shopkeeper.SKIN if little else Offer.SKIN
	skin.set_shader_parameter("skin", Vector3(dye.r,dye.g,dye.b))
	skin.set_shader_parameter("grain", preload("res://assets/textures/materials/noise.png"))
	hand.material_override = skin
	var k := Craft.new(47)
	k.steady = true
	_sleeve(k,little)
	k.hang(hand,"Cuff",0.0,true)
	if little:
		hand.scale = Vector3.ONE * 0.84
	return hand


static func _sleeve(k: Craft,little: bool) -> void:
	var rows := []
	for pair: Array in [[-330,51],[-197,42],[-150,39],[-131,33],[-124,37],[-119,38],[-113,35],
			[-110,30],[-105,29],[-90,28],[-86,28],[-84,26],[-84,21],[-88,19]]:
		var row := []
		var x: float = pair[0]
		for i in 41:
			var a := TAU * i/40.0
			var hem := clampf((-x-110.0)*0.07,0.0,1.0)
			var r: float = pair[1] + (0.45 + hem * 2.1) * sin(8.0*a+x*0.038)
			row.append(Vector3(x, r*cos(a) + minf(x+95.0,0.0)*0.07, -r*sin(a))*MM)
		rows.append(row)
	k.sheet("dotted" if little else "cloth",rows,Shopkeeper.DYE if little else Offer.INDIGO)
	if not little:
		k.ring("metal", Vector3(-0.073,0,0), Vector3.RIGHT, 0.025, 0.0026, Color(0.47,0.48,0.47), 42, 12)
		k.ring("metal", Vector3(-0.071,0,0), Vector3.RIGHT, 0.026, 0.0005, Color(0.81,0.83,0.87), 42)
	for j in 3:
		var thread := (Shopkeeper.BORDER if little else Offer.ROSE) if j == 1 else Offer.YARN
		k.ring("cloth",Vector3(-0.089 - j*0.006,0.0,0.0),Vector3.RIGHT,0.0285,0.0016 if j==1 else 0.00075,thread,48,7)
