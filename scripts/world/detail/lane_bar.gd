extends Node3D
## Two timber arms resting in iron shoes. They lift clear of the
## entrance. Nobody in the lane has to walk through the open bar.
const Craft := preload("res://scripts/world/detail/craft.gd")
const RED := Color(0.43,0.065,0.046)
const BRONZE := Color(0.28,0.16,0.064)
const HEIGHT := 0.88
var arms: Array[Node3D] = []
var lift := 0.0:
	set(value):
		lift = value
		for i in arms.size():
			arms[i].rotation.z = (1-2*i)*lift


func build(at: Vector3,wide: float) -> void:
	name = "LiftingBar"
	position = at+Vector3(0,HEIGHT,-0.22)
	var half := wide*0.5-0.09
	var fixed := Craft.new(197)
	for side: float in [1.0,-1.0]:
		var foot := Vector3(-side*half,0.0,0.0)
		fixed.box("beam",foot+Vector3(0,-0.35,-0.109),Vector3(0.134,1.064,0.1))
		fixed.box("metal",foot+Vector3(0,0,-0.036),Vector3(0.143,0.24,0.042),BRONZE)
		fixed.rod("metal",foot+Vector3.FORWARD*0.17,foot+Vector3.BACK*0.085,0.031,BRONZE,16)
		fixed.ring("metal",foot+Vector3.BACK*0.076,Vector3.BACK,0.051,0.009,BRONZE,20)
		for y: float in [-0.74,-0.19]:
			fixed.box("metal",foot+Vector3(0,y,-0.109),Vector3(0.14,0.037,0.108),BRONZE)
		var k := Craft.new(190)
		k.box("beam",Vector3(side*(half*0.5-0.033),0,0),Vector3(half+0.056,0.133,0.091))
		for i in 2:
			var band := Vector3((i+0.5)*half*side/2.0,0,0)
			k.box("painted",band,Vector3(half*0.262,0.136,0.095),RED)
		k.box("metal",Vector3(side*(half-0.052),0,0),Vector3(0.047,0.138,0.104),BRONZE)
		var arm := k.hang(self,"Arm")
		arm.position = foot
		arms.append(arm)
	fixed.hang(self,"Pivots")
