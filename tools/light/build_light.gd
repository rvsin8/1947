extends SceneTree
## Makes assets/light/lahore.res, or another place's, from what `bake … pack` wrote:
##   godot --headless --path . --script res://tools/light/build_light.gd -- /ABSOLUTE/lahore.game [amritsar]

const Data := preload("res://scripts/world/lane_light_data.gd")


func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "PJG2":
		printerr("That is not what `bake ... pack` writes.")
		quit(2)
		return
	var head: Array[int] = []
	for i in 12:
		head.append(f.get_32())
	var made := Data.new()
	var place: String = "lahore" if OS.get_cmdline_user_args().size() < 2 else OS.get_cmdline_user_args()[1]
	made.low = Vector3(f.get_float(), f.get_float(), f.get_float())
	made.wide = Vector3(f.get_float(), f.get_float(), f.get_float())
	made.size = Vector3i(head[0], head[1], head[2])
	made.eyes_size = Vector3i(head[7], head[8], head[9])
	made.tops = f.get_buffer(4 * (1 + head[6])).to_float32_array()
	var suns := f.get_buffer(12 * head[6]).to_float32_array()
	for i in head[6]:
		made.suns.append(Vector3(suns[3 * i], suns[3 * i + 1], suns[3 * i + 2]))
	made.eyes = f.get_buffer(4 * head[7] * head[8] * head[9] * 3 * (1 + head[6])).to_float32_array()
	made.pictures = f.get_buffer(f.get_length() - f.get_position())
	var wanted := made.size.x * made.size.y * made.size.z * 8 * (1 + head[6])
	assert(made.pictures.size() == wanted)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/light"))
	var target := "res://assets/light/%s.res" % place
	var error := ResourceSaver.save(made, target, ResourceSaver.FLAG_COMPRESS)
	print("LIGHT %d suns, %d bytes of pictures, %s, %d bytes on the disk" % [head[6], wanted, error_string(error), FileAccess.get_file_as_bytes(target).size()])
	quit()
