extends RefCounted
## Masi keeps her tea in a painted tin. No seal or postmark on the card.
## A corner sticks out, low enough for a child to catch with a finger.
const Craft := preload("res://scripts/world/detail/craft.gd")
const GREEN := Color(0.026,0.177,0.132)
const GOLD := Color(0.83,0.49,0.124)
const BROWN := Color(0.46,0.139,0.036)
const IVORY := Color(0.846,0.693,0.393)
const BLUE := Color(0.073,0.116,0.17)


static func on_table(parent: Node3D, at: Vector3) -> Node3D:
	var k := Craft.new(47)
	k.steady = true
	k.coarse = false
	# The paper is skew to the tin, folded once and opening at the end.
	k.set_at(Craft.place(-0.038,0.0026,0.035,Vector3(0,13,0)),func() -> void:
		k.box("matt",Vector3.ZERO,Vector3(0.257,0.0019,0.148),IVORY,Vector3.ZERO,0.0005)
		k.box("matt",Vector3(-0.103,0.003,0),Vector3(0.062,0.0018,0.146),IVORY*1.12,Vector3(0,0,-4),0.0006)
		for i in 3:
			for j in 5:
				k.box("matt",Vector3(-0.125+0.019*j,0.006-0.00045*j,0.051-0.033*i),Vector3(k.rng.randf_range(0.012,0.018),0.0007,0.0022),BLUE,Vector3(0,k.rng.randf_range(-5,5),0)))
	k.turned("gloss",Transform3D.IDENTITY,
			[[0,0.003],[0.073,0.003],[0.075,0.008],[0.075,0.171],[0.077,0.173],[0.077,0.202],[0.068,0.206],[0,0.206]],40,GREEN)
	for height: float in [0.009,0.019,0.157,0.162,0.174,0.197]:
		k.ring("metal",Vector3.UP*height,Vector3.UP,0.077 if height>0.17 else 0.075,0.0023,GOLD,32)
	k.ring("gloss",Vector3.UP*0.207,Vector3.UP,0.063,0.002,BROWN,36)
	k.ring("gloss",Vector3.UP*0.207,Vector3.UP,0.057,0.0015,GOLD,36)
	k.ring("metal",Vector3.UP*0.207,Vector3.UP,0.019,0.0015,GOLD,20)
	for i in 8:
		var angle := i*PI/4.0
		var up := Vector3.UP*0.2073
		var far := Vector3(sin(angle),0,cos(angle))
		var across := far.cross(Vector3.UP)
		k.wire("gloss",[up+far*0.049,up+far*0.029+across*0.008,up+far*0.024,up+far*0.029-across*0.008,up+far*0.049],0.0019,GOLD,4)
		k.set_at(Craft.place(0,0,0,Vector3(0,45*i,0)),func() -> void:
			var leaf := [Vector3(0,0.028,0.075),Vector3(-0.011,0.064,0.075),Vector3(-0.009,0.101,0.075),Vector3(0,0.117,0.075),
					Vector3(0.009,0.101,0.075),Vector3(0.011,0.064,0.075),Vector3(0,0.028,0.075)]
			k.wire("gloss",leaf,0.0015,IVORY,4)
			k.ring("gloss",Vector3(0,0.133,0.075),Vector3.BACK,0.007,0.0034,GOLD,8,4)
			for side: float in [-1.0,1.0]:
				k.wire("gloss",[Vector3(0,0.045,0.075),Vector3(0.004*side,0.067,0.075),Vector3(0,0.086,0.075)],0.0016,BROWN,4))
	var tin := k.hang(parent,"UnderTheTeaTin")
	tin.position = at
	return tin
