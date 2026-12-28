extends RefCounted
## A folded piece of old work for the shop. A darkened ring remains on
## the tray when the sisters lift a tumbler.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Brass := preload("res://shaders/shop_tray.gdshader")
const NOISE := preload("res://assets/textures/materials/noise.png")


static func place(parent: Node3D, at: Vector3, poured: int) -> ShaderMaterial:
	var kit := Craft.new(27)
	kit.steady = true
	_under(kit)
	kit.turned("brassware", Transform3D.IDENTITY, [
		[0.0,0.0],[0.158,0.0001],[0.174,0.0],[0.188,0.006],
		[0.199,0.019],[0.204,0.020],[0.205,0.022],[0.204,0.024],
		[0.198,0.024],[0.196,0.021],[0.186,0.012],[0.172,0.006],
		[0.150,0.0056],[0.0,0.0056]], 72)
	kit.ring("brassware", Vector3(0,0.023,0), Vector3.UP,0.202,0.0021,Color.WHITE,72)
	var root := kit.hang(parent, "SistersTray")
	root.position = at
	var metal := ShaderMaterial.new()
	metal.shader = Brass
	metal.set_shader_parameter("noise_tex",NOISE)
	metal.set_shader_parameter("served",poured)
	root.get_node("brassware").material_override = metal
	var cover := root.get_node("phulkari") as MeshInstance3D
	cover.material_override = cover.material_override.duplicate()
	cover.material_override.set_shader_parameter("tray",true)
	return metal


static func _under(kit: Craft) -> void:
	# Lay out the small pattern from one edge of the embroidery. A few
	# tails of floss on the cut edge have yet to be drawn through.
	var rows := []
	for j in 41:
		var line := []
		var z := j/40.0*1.618 - 0.809
		for i in 33:
			var x := (i/32.0 - 0.5)*1.237
			var curl := smoothstep(0.36, 0.57, Vector2(x,z).length())
			var bite := 0.016*sin(x*21.4 + z*2.5) + 0.007*sin(z*36.7 - 0.4*x)
			var y := -0.001 + curl*(bite + 0.006)
			line.append(Vector3(x+curl*0.009*sin(z*17.0),y,z+0.012*curl*cos(11*x)))
		rows.append(line)
	kit.here = Craft.place(0,0,0,Vector3(0,-18,0),0.455)
	kit.sheet("phulkari",rows,Color(0.318,0.028,0.012),0.003)
	for i in 57:
		var a: Vector3 = rows[-1][roundi(i*32.0/56.0)]
		a.x += 0.019 * (i%2)
		var length := kit.rng.randf_range(0.024,0.063)
		kit.wire("cloth",[a, a+Vector3(0.004,0.001,length*0.6),
			a+Vector3(0.012*sin(i*2.1),-0.006,length)],0.0018,
			Color(0.46,0.045,0.025) if i%7 else Color(0.82,0.47,0.189),4)
	kit.here = Transform3D.IDENTITY
