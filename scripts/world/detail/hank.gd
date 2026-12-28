extends Node3D
## A piece of work in two pairs of hands. Kiran takes the slack out
## of a hank with two pins while the dyer cuts off a length for her.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Dye := preload("res://shaders/hank.gdshader")
const HALF := 0.14
const WIDTH := 0.029
const TAKE := 0.69
const HANG := 1.42
const DOWN := 0.64
var thread := ShaderMaterial.new()
var hands: Array[Offer] = []
var last_gap := 0.0


func build(color: Color,covered: bool) -> void:
	for i in 2:
		var hand := Offer.new(i==1)
		add_child(hand)
		var wood := Craft.new(381+i)
		wood.steady = true
		wood.turned("timber",Transform3D.IDENTITY,[[0,-0.061],[0.014,-0.061],[0.016,-0.057],
			[0.017,-0.053],[0.018,-0.032],[0.024,-0.017],[0.028,0.008],[0.034,0.064],
			[0.034,0.068],[0.027,0.078],[0.026,0.136],[0.031,0.141],[0.031,0.144],[0.026,0.147],[0,0.147]],
			28,Color(1.41,1.17,0.87))
		for y: float in [-0.041,-0.047,0.145]:
			wood.ring("painted",Vector3(0,y,0),Vector3.UP,0.028 if y>0 else 0.0178,0.0014,Color(0.172,0.032,0.021))
		wood.hang(hand,"Pin",0.0,false)
		if i==1:
			hand.wear_low(covered,true)
		hand.visible = true
		hands.append(hand)
	var silk := Craft.new(2772)
	silk.steady = true
	var low := Settings.on_opengl()
	for i in (22 if low else 36):
		var y := 0.087+float(i)*0.041/(22 if low else 36)
		var r := WIDTH+silk.rng.randf_range(-0.0007,0.0039)
		var path := []
		for signum: float in [1,-1]:
			var offset := 0.0 if signum>0 else PI
			for corner in 12:
				var a := offset-PI*0.5+corner*PI/11.0
				path.append(Vector3(signum*HALF+cos(a)*r,y+sin(a*2.0+i*3.0)*0.0009,sin(a)*r))
			for n in range(1,22):
				var u := n/22.0
				var hang := silk.rng.randf_range(0.00037,0.0013)+0.0019*float(i%4)
				path.append(Vector3(signum*HALF*(1.0-u*2.0),y-sin(PI*u)*hang,signum*r))
		path.append(path[0])
		var dyed := Color(color*silk.rng.randf_range(0.72,1.24),1.0)
		silk.wire("yarn",path,0.0018 if low else 0.00137,dyed,5)
	thread.shader = Dye
	var strands := silk.hang(self,"Silk",0.0,false)
	for part: MeshInstance3D in strands.get_children():
		part.material_override = thread
		part.extra_cull_margin = 0.118


func present(camera: Camera3D,elapsed: float,lower := 0.0) -> void:
	var raise := smoothstep(0.0,TAKE,elapsed)
	var spread := smoothstep(TAKE*0.65,HANG,elapsed)
	var settle := maxf(0,elapsed-HANG)
	var waver := 0.0 if Settings.steady_view else sin(13.7*settle)*exp(-3.92*settle)
	var adrift := 0.0 if Settings.steady_view else sin(elapsed*2.31)
	var falling := smoothstep(0.0,DOWN,lower)
	var fov := tan(deg_to_rad(camera.fov*0.5))
	var far := maxf(0.429,0.252/(fov*camera.get_viewport().get_visible_rect().size.aspect()))
	# As he starts talking she brings the hank down to chest height.
	var listen := smoothstep(0.0,0.68,settle)
	var y := -far*fov*(0.692+0.38*listen+1.11*(1.0-raise+falling))+0.057
	global_transform = camera.global_transform*Transform3D(Basis.from_euler(Vector3(-0.08,0.063,0.032+0.027*adrift)),Vector3(0,y,-far))
	last_gap = lerpf(0.072,0.158,spread-0.86*falling)+waver*0.0018
	thread.set_shader_parameter("apart",last_gap)
	thread.set_shader_parameter("wave",waver)
	for i in 2:
		var side := 2*i-1
		var palm := Basis(Vector3.UP,side*(-0.18+0.052*adrift))
		if i==0:
			palm *= Basis.from_scale(Vector3(-1,1,1))
		hands[i].transform = Transform3D(palm,Vector3(last_gap*side,0,0))
