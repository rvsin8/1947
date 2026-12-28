extends "res://tests/run_tests.gd"
## After import: godot --headless --fixed-fps 60 --script res://tests/courtyard_art/invariants.gd
## Repeat with --rendering-method gl_compatibility for Gather's browser path.
## Chapter entries use the game's jump_to. F8, F9, walking, crouching and
## overhearing use the repository robot. These are scene checks, not pixel tests.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Mending := preload("res://scripts/world/detail/mending.gdshader")
const Patch := preload("res://scripts/world/detail/mending.svg")
const Facts := preload("res://scripts/story/facts.gd")
const Robot := preload("res://tests/robot.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")

var game: Node
var stage: Node3D
var keys: Robot


func _run() -> void:
	await process_frame
	var checks: RefCounted = load(CHECKS).new(self)
	await checks.start_game()
	game = checks.main
	stage = game.stage
	keys = checks.robot
	# Sound is outside this test. Keep dispatch live without queuing bursts
	# of sampled effects into the headless audio mixer.
	while not game.sounds.is_ready():
		await process_frame
	game.sounds.streams.clear()
	game.audio.set_process(false)
	for channel in game.audio.get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
	_group = "July"
	await checks.jump("radio")
	_batches()
	_repairs()
	await _compare("july")
	await _cross()
	await checks.jump("radio")
	await checks.plays.whisper()
	same(game.story.beat, "handkerchief", "walked from the radio to the whisper")
	same(game.story.knots.parts("quiet_door"), Facts.ALL, "heard the whole secret behind the washing")

	_group = "10 August"
	await checks.jump("bundle")
	await _free_to_walk()
	check(game.story.get_node("Packing")._cloth.is_visible_in_tree(), "separate packing cloth")
	_repairs()
	await _compare("sunday")

	_group = "13 August"
	await checks.jump("train")
	await _free_to_walk()
	_repairs()
	await _morning()

	_group = "14 August"
	await checks.jump("august")
	await _free_to_walk()
	_repairs()
	await _compare("august")

	for way: String in ["door", "gate"]:
		_group = "17 August " + way
		game.story.recall_endings([way])
		await checks.jump("line")
		await _free_to_walk()
		same(game.story.way, way, "the chosen return")
		same(game.story.get_node("Seventeenth").away, way == "gate", "home or carts")
		await keys.tap(KEY_F9)
		check(not game.story._previewing, "no month preview on the seventeenth")
		_view("sunday", way == "gate")
		_solids(way == "gate")
	await checks.end_game()
	for words in complaints.take():
		check(false, "engine: " + words)
	_report()


func _free_to_walk() -> void:
	await keys.until(func() -> bool: return game.player.can_move and not game.story.speaking, 90.0, _group + " control")


func _batches() -> void:
	note("Rendering method " + RenderingServer.get_current_rendering_method())
	for area: Node3D in [stage, stage.july, stage.august]:
		var batches := area.find_children("Joined*", "MeshInstance3D", false, false)
		same(not batches.is_empty(), Settings.on_opengl(), "%s joins static meshes only in GL" % area.name)
		note("%s has %d static batches" % [area.name, batches.size()])


func _view(look: String, packed: bool) -> void:
	same(stage.season.look, look, "light")
	same(stage.july.is_visible_in_tree(), not packed, "washing")
	same(stage.august.is_visible_in_tree(), packed, "luggage")
	same(stage.lane.july.is_visible_in_tree(), not packed, "lane in July")
	same(stage.lane.august.is_visible_in_tree(), packed, "lane in August")
	# On the train morning the washing is still up but the radio has been packed.
	var at_home := not packed and look != "first_sun"
	same(stage.everyday.is_visible_in_tree(), at_home, "everyday things")
	same(stage.radio_light.is_visible_in_tree(), at_home, "powered radio")
	same(stage.home_lamp_lit.is_visible_in_tree(), look == "august", "lit lantern")
	same(stage.home_lamp.is_visible_in_tree(), look != "august", "cold lantern")


func _compare(normal: String) -> void:
	var packed := normal == "august"
	var story: Node = game.story
	var beat: String = story.beat
	var month: String = story.month
	var knots: Dictionary = story.knots.to_save().duplicate(true)
	var done: Dictionary = story.doings.to_save().duplicate(true)
	var gate: Transform3D = stage.lane.gate_bar.transform
	var ink := Settings.ink
	_view(normal, packed)
	_solids(packed)
	await keys.tap(KEY_F8)
	same(game.ink.visible, not ink, "F8 flips the ink")
	await keys.tap(KEY_F9)
	check(story._previewing, "F9 entered preview")
	_view("july" if packed else "august", not packed)
	_solids(packed)
	same(game.ink.visible, not ink, "ink survives comparison")
	await keys.tap(KEY_F9)
	check(not story._previewing, "F9 returned")
	_view(normal, packed)
	_solids(packed)
	await keys.tap(KEY_F8)
	same(game.ink.visible, ink, "F8 restores ink")
	same(Settings.ink, ink, "saved ink setting")
	same(stage.lane.gate_bar.transform, gate, "bar untouched")
	same(story.beat, beat, "chapter untouched")
	same(story.month, month, "month untouched")
	same(story.knots.to_save(), knots, "what the child knows")
	same(story.doings.to_save(), done, "what the child did")


func _blocked(x: float, y: float, z: float, mask: int) -> bool:
	var start := Vector3(x, y, z)
	var ray := PhysicsRayQueryParameters3D.create(start, start + Vector3.BACK, mask)
	return not stage.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## The story, not the preview, owns the solids. The fabric stops sight only.
func _solids(packed: bool) -> void:
	for eye: float in [0.90, 1.40]:
		same(_blocked(-2.2, eye, 1.7, Solid.SIGHT), not packed, "sight at %.2f m" % eye)
		check(not _blocked(-2.2, eye, 1.7, Solid.WALKER), "feet pass through the sheet")
	for x: float in [-4.05, -0.35]:
		same(_blocked(x, 1.0, 1.7, Solid.Layer.WORLD), not packed, "post at %.2f" % x)
	same(_blocked(-3.55, 0.6, 1.0, Solid.Layer.WORLD), packed, "trunk at exit")
	same(_blocked(-2.75, 0.2, 1.5, Solid.Layer.WORLD), packed, "bedroll at exit")


func _cross() -> void:
	near(game.player.eye, 1.4, 0.001, "standing eye")
	keys.press(KEY_CTRL)
	await keys.rest(0.8)
	near(game.player.eye, 0.9, 0.001, "crouched eye")
	keys.release(KEY_CTRL)
	await keys.rest(0.8)
	check(await keys.go([Vector2(-2.2, 1.55), Vector2(-2.2, 2.75)]), "walk through the cloth")


func _morning() -> void:
	_view("first_sun", false)
	var clock: RefCounted = game.story.morning.clock
	var start: float = clock.minute
	var pitch: float = stage.sun.rotation_degrees.x
	await keys.tap(KEY_F9)
	await keys.rest(3.0)
	check(not game.story._previewing, "no month preview on the train morning")
	check(clock.minute > start, "morning clock running")
	check(stage.sun.rotation_degrees.x < pitch, "sun keeps rising by the clock")
	near(-stage.sun.rotation_degrees.x, lerpf(12.3, 35.6, (clock.minute - 420) / 110), 0.055, "morning elevation")
	check(stage.shoes.is_visible_in_tree(), "Grandfather's shoes at home")


## Include hidden months, the lane, people, packing props and station baggage.
## Gather reparents the meshes, so inspect the actual material and UVs on
## each surface in the finished scene, not the names assigned at construction.
func _repairs() -> void:
	var count := [0, 0]
	for part: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null:
			continue
		for i in part.mesh.get_surface_count():
			var cloth := part.get_active_material(i) as ShaderMaterial
			if cloth == null or cloth.shader != Mending:
				continue
			var folded: bool = cloth.get_shader_parameter("folded")
			count[int(folded)] += 1
			var month: Node3D = stage.august if folded else stage.july
			check(month.is_ancestor_of(part), "mend belongs to " + str(month.name))
			same(part.is_visible_in_tree(), month.visible, "mend follows the right scenery")
			if Settings.on_opengl():
				check(str(part.name).begins_with("Joined"), "mending survives GL batching")
			else:
				var tag := "family_bundle" if folded else "family_linen"
				check(part.get_parent().get_meta(tag, false), "mend belongs to " + tag)
			same(cloth.get_shader_parameter("repair"), Patch, "same patch on both surfaces")
			var flags := (part.mesh as ArrayMesh).surface_get_format(i)
			check(flags & Mesh.ARRAY_FORMAT_TEX_UV != 0, "woven cloth coordinates")
			check(flags & Mesh.ARRAY_FORMAT_TEX_UV2 != 0, "fold or hanging weight coordinates")
	same(count, [1, 1], "exactly one hanging and one folded mend")
	# This request uses the same factory cache key as the August bundle.
	var spare := AssetFactory.create("bundle", {"size": 0.21, "cloth": "indigo"})
	var indigo := spare.get_node("indigo") as MeshInstance3D
	var material := indigo.get_active_material(0) as ShaderMaterial
	check(material == null or material.shader != Mending, "no repair on another household's indigo")
	check((indigo.mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2 == 0, "no repair UVs on the shared mesh")
	spare.free()
