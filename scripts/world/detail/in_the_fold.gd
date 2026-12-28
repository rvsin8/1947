extends Node3D
## The same hand that held the paper to the door holds it for her sister.
const Post := preload("salma_door.gd")
const Offer := preload("offer.gd")
const Settings := preload("res://scripts/core/settings.gd")
var lower: Node3D
var upper: Node3D
var corner: Node3D
var original: MeshInstance3D
var eye: Camera3D
var up := 0.
var down := -1.


func take(camera: Camera3D, paper: MeshInstance3D, height: float) -> void:
	name = "WhatSheCouldBring"
	original = paper
	original.visible = false
	eye = camera
	camera.add_child(self)
	corner = Post.corner_hand(self)
	upper = Offer.sleeve(self,true)
	lower = Offer.sleeve(self,false)
	Post.sheet(self,height)
	_pose()


func _physics_process(dt: float) -> void:
	up += dt
	if down>=.0:
		down += dt
		if down>.57:
			original.visible = true
			queue_free()
			return
	_pose()


func _pose() -> void:
	var t := smoothstep(.0,.585,up)-smoothstep(.0,.57,down)
	var wiggle := .0 if Settings.steady_view else .004*sin(up*3.13)
	var f := tan(deg_to_rad(eye.fov*.5))
	position = Vector3(.0,.027-.35*(1.-t)+wiggle,-.202/f)
	rotation = Vector3(-.17-.5*(1.-t),.19,.063+wiggle*1.19)
	var start := corner.to_global(Vector3(-.127,-.098,.104))
	var shoulder := eye.to_global(Vector3(-.163,-.187,.022))
	var way := shoulder-start
	var pole := (eye.global_basis*Vector3(-.81,-1.,.18)).slide(way.normalized()).normalized()
	var hinge := start.lerp(shoulder,.5)+pole*sqrt(maxf(.001,.228*.228-way.length_squared()*.25))
	Offer._join(upper,hinge,shoulder)
	Offer._join(lower,start,hinge)


func tuck() -> void:
	down = .0
