extends Node3D
## What is in the air: dust that shows where the sun falls through it, smoke over the stove and the
## campfire, a glow and moths round the lamps, and flakes of ash on the evening of 14 August.

const MATERIALS := "res://assets/textures/materials/"
const DriftShader: Shader = preload("res://shaders/drift.gdshader")
const AshShader: Shader = preload("res://shaders/ash.gdshader")
const PuffShader: Shader = preload("res://shaders/puff.gdshader")
const HaloShader: Shader = preload("res://shaders/halo.gdshader")
const MothShader: Shader = preload("res://shaders/moths.gdshader")

var _dust: Node3D
var _ash: Node3D
var _camp_glow: OmniLight3D
var _t := 0.0


func fill(stage: Node3D) -> void:
	name = "Air"
	stage.add_child(self)
	_dust = _swarm(self, "Dust", DriftShader, 520, 1)
	_ash = _swarm(self, "Ash", AshShader, 150, 2)
	_ash.visible = false
	_smoke(stage.july, "Smoke", Vector3(-2.90, 0.48, -4.10), 2.4, 0.34)
	_smoke(self, "CampSmoke", Vector3(23.35, 0.22, -18.55), 3.4, 0.42)
	for lamp: Node3D in [stage.lane.shop_lamp, stage.lane.room_lamp, stage.home_lamp_lit]:
		var glow := lamp.get_node("Glow") as Node3D
		_halo(glow, 0.85, 0.30)
		if lamp != stage.lane.shop_lamp:
			_swarm(glow, "Moths", MothShader, 5, 3, 2.0)
	# The last embers of the fire by the carts light up what stands round it.
	_camp_glow = OmniLight3D.new()
	_camp_glow.name = "Embers"
	_camp_glow.position = Vector3(23.35, 0.12, -18.55)
	_camp_glow.light_color = Color(1.0, 0.56, 0.24)
	_camp_glow.omni_range = 1.7
	_camp_glow.light_energy = 0.2
	add_child(_camp_glow)
	_halo(_camp_glow, 0.9, 0.16)


## `dust` and `ash` say what may be seen now.
func suit(dust: bool, ash: bool) -> void:
	_dust.visible = dust
	_ash.visible = ash


func _process(delta: float) -> void:
	_t += delta
	_camp_glow.light_energy = 0.20 + 0.03 * sin(_t * 7.0) + 0.02 * sin(_t * 17.0)


## Many small cards whose shader moves them.
static func _swarm(parent: Node3D, title: String, shader: Shader, count: int, chance: int, reach := 60.0) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = chance
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = count
	for i in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var m := ShaderMaterial.new()
	m.shader = shader
	var all := MultiMeshInstance3D.new()
	all.name = title
	all.multimesh = many
	all.material_override = m
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.custom_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	parent.add_child(all)
	return all


static func _smoke(parent: Node3D, title: String, at: Vector3, tall: float, thick: float) -> void:
	var all := _swarm(parent, title, PuffShader, 16, 4, 6.0)
	all.position = at
	for i in 16:
		all.multimesh.set_instance_custom_data(i, Color(i / 16.0, fposmod(i * 0.618, 1.0), 0, 0))
	var m := all.material_override as ShaderMaterial
	m.set_shader_parameter("noise_tex", load(MATERIALS + "noise.png"))
	m.set_shader_parameter("tall", tall)
	m.set_shader_parameter("thick", thick)
	all.visibility_range_end = 40.0


static func _halo(parent: Node3D, wide: float, strength: float) -> void:
	var card := MeshInstance3D.new()
	card.name = "Halo"
	card.mesh = QuadMesh.new()
	(card.mesh as QuadMesh).size = Vector2.ONE * wide
	var m := ShaderMaterial.new()
	m.shader = HaloShader
	m.set_shader_parameter("strength", strength)
	card.material_override = m
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(card)
