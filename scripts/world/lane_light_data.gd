extends Resource
## The baked light of the family's quarter, made by tools/light/build_light.gd. See docs/lane-light.

@export var low := Vector3(-16.0, -0.55, -28.0)  ## Where the box of the volume begins, and how far it goes.
@export var wide := Vector3(50.0, 9.0, 84.0)
@export var size := Vector3i.ZERO  ## Points of every volume, half a metre apart.
@export var tops := PackedFloat32Array()  ## The brightest value of each, the sky's first.
@export var suns := PackedVector3Array()  ## Towards each sun that was followed.
@export var eyes_size := Vector3i.ZERO  ## Places to look from: 2 m apart, in the street and on the roofs.
@export var eyes := PackedFloat32Array()  ## At each, in red, green and blue: how open what one sees is, then each sun's bounce there.
@export var pictures := PackedByteArray()  ## Every volume, mean and direction, 8 bits a channel, one after another. In alpha: what a face turned down, and an upright one, gets against that; 128 is as much.
