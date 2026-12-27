extends SceneTree
## Exercise the real stage after dressing and optional mesh batching.
const Settings := preload("res://scripts/core/settings.gd")
const Stage := preload("res://scripts/world/lahore_stage.gd")
const Repair := preload("res://shaders/indigo.gdshader")


func _initialize() -> void:
	check.call_deferred()


func check() -> void:
	var stage := Stage.new()
	root.add_child(stage)
	stage.build()
	var spans := stage.get_node("Detail/Overhead/matt") as MeshInstance3D
	if spans.material_override.render_priority <= 0 or spans.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		push_error("Overhead lines must draw above the haze without subpixel shadows")
		quit(1)
		return
	var lantern := stage.home_lamp_lit.get_node("Glow") as OmniLight3D
	var initial := Settings.picture
	for preset in [0, 2, 1, 2, initial]:
		Settings.picture = preset
		Settings.fit_shadows(lantern)
		stage.light_home_lamp(true)
		if not lantern.is_visible_in_tree() or lantern.shadow_enabled != (preset != Settings.LIGHTEST):
			push_error("Unexpected lantern lighting on preset %s" % preset)
			quit(1)
			return
		stage.light_home_lamp(false)
		if lantern.is_visible_in_tree():
			push_error("The family could not put out the lamp")
			quit(1)
			return
	print("Lantern responds to the player and picture changes.")
	var pieces: Array[MeshInstance3D] = []
	for mesh in stage.find_children("*", "MeshInstance3D", true, false):
		var mat: Material = mesh.material_override
		if mat is ShaderMaterial and mat.shader == Repair:
			pieces.append(mesh)
	if pieces.size() != 2:
		push_error("Expected one sheet and one bundle, got %d" % pieces.size())
		quit(1)
		return
	for look in ["july", "sunday", "morning", "august", "night", "july"]:
		var packed: bool = look in ["august", "night"]
		stage.set_month(packed, false)
		stage.season.change(look)
		await process_frame
		await process_frame
		for piece in pieces:
			var parcel: Vector3 = piece.material_override.get_shader_parameter("parcel")
			if piece.is_visible_in_tree() != (packed == (parcel != Vector3.ZERO)):
				push_error("Wrong cloth visible in " + look)
				quit(1)
				return
		if stage.radio_light.visible == packed or stage.court_bounce.visible != (look in ["july","august"]):
			push_error("Unexpected courtyard lighting in " + look)
			quit(1)
			return
	for packed in [false, true, false]:
		stage.set_month(false)
		stage.pack_indigo(packed)
		await physics_frame
		if stage.indigo_sheet.is_visible_in_tree() == packed or stage.indigo_parcel.is_visible_in_tree() != packed or stage.indigo_screen.can_process() == packed:
			push_error("The hanging cloth, parcel and sightline disagree")
			quit(1)
			return
	print("Packing and replay restore the courtyard sightline and a single visible repair.")
	print("Two repairs, one visible per chapter. Radio and reflected light checked.")
	quit()
