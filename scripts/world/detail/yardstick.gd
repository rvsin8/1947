extends Node3D
## A wooden spool gives the worn-down pencil a big enough handle
## to hold in a fist. A knot, not the reel, measures the girl.
const Offer := preload("res://scripts/world/detail/offer.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Reel := preload("res://scripts/world/detail/reel.gd")
const Marks := preload("res://scripts/world/detail/height_marks.gd")
const AXIS := Vector3(-.609,-.188,-.77)
const REST := Vector3(2.62,.0,-3.798)
var handle: Node3D
var lower: Node3D
var upper: Node3D
var fingers: Offer
var hanging: Node3D
var knot: Node3D


func build() -> void:
	name = "TheKnotAtHerFeet"
	handle = Marks.make_pencil(self)
	var wood := Reel.wound(handle,false)
	wood.position.y = -.086
	fingers = Offer.new(true,true)
	handle.add_child(fingers)
	fingers.rotation.y = 2.973
	fingers.scale = Vector3.ONE*.84
	fingers.position.y = -.122
	fingers.visible = true
	lower = Offer.sleeve(self,false)
	upper = Offer.sleeve(self,true)
	var k := Craft.new(56)
	k.steady = true
	k.ring("matt",Vector3.DOWN*.009,Vector3.UP,.006,.00232,Reel.BLUE,20,7)
	k.wire("matt",[Vector3(.005,-.009,0),Vector3(-.004,-.010,.005),Vector3(-.005,-.009,-.003)],.00241,Reel.BLUE)
	k.wire("matt",[Vector3(.001,-.01,.003),Vector3(.002,-.016,.005),Vector3(.002,-.021,.005)],.00286,Reel.BLUE)
	k.hang(handle,"OneEnd",5.,false)
	k = Craft.new(239)
	k.steady = true
	k.rod("matt",Vector3.ZERO,Vector3.DOWN,.00328,Reel.BLUE,7)
	hanging = k.hang(self,"OneLength",5.,false)
	k = Craft.new(73)
	k.steady = true
	k.lump("matt",Vector3(.0,.009,.0),Vector3(.008,.009,.008),Reel.BLUE,9)
	k.ring("matt",Vector3(.0,.017,.0),Vector3.UP,.004,.00208,Reel.INDIGO,15,6)
	k.wire("matt",[Vector3(0,.009,.0),Vector3(.012,.003,.004),Vector3(.016,.002,.015)],.0023,Reel.BLUE)
	knot = k.hang(self,"HerFeet",5.,false)


## All motion evaluated by time so a restored game has the same pose.
func put(at: Vector3, high: float, u: float, opened: float) -> void:
	var x := lerpf(-.057,.058,u)
	var tip := Marks.BASE+Vector3(x,high,.003)
	var axis := AXIS.normalized()
	var across := axis.cross(Vector3.UP).normalized()
	handle.transform = Transform3D(Basis(across,axis,across.cross(axis)),tip)
	var shoulder := at+Vector3(.157,1.19,.025)
	fingers.fit_arm(upper,lower,shoulder,Vector3(.75,-1.,.077))
	var offset := tip+Vector3(.009,.0,.023)
	hanging.position = offset
	hanging.scale.y = maxf(.0001,Marks.SALMA*opened)
	knot.position = offset+Vector3.DOWN*hanging.scale.y
	knot.visible = opened>.005
	hanging.visible = knot.visible
