extends RefCounted
## Bashir works beside the open drain. The chalk determines when a warning
## reaches him, not the player's progress in talking to his niece.
const STALL := Vector3(10.15,0,-15.76)
const TURN := Vector3(-10.0,0,-10.0)
const WEST := Vector3(-10.0,0,-8.0)
const FIRST := [STALL,Vector3(8.48,0,-14.04),Vector3(2.76,0,-13.50),Vector3(-2.83,0,-12.10),
		Vector3(-8.44,0,-11.37),TURN]
const LAST := [TURN, WEST,Vector3(-10,0,-5.71),Vector3(-10.19,0,-1.49),
		Vector3(-10.92,0,2.37),Vector3(-12.25,0,5.42),Vector3(-16.61,0,6.34)]
const WARNED := 156.0
const FINISH := 224.0
const SPEED := 1.41
const STOP_FOR_BAR := 2.7
const COLOURS := ["indigo","madder","yellow"]
## Inks on paper, bright silk crossing the dark blue square, and the
## linear colours of the skeins when seen in the sun.
const INKS := {"indigo":Color("235177"),"madder":Color("912c18"),"yellow":Color("8b520e")}
const SILKS := {"indigo":Color("8dd8f4"),"madder":Color("ff8878"),"yellow":Color("fed274")}
const RACK := {
	"indigo":Vector3(10.926,1.91,-17.342),
	"yellow":Vector3(10.926,1.96,-16.414),
	"madder":Vector3(10.926,2.00,-15.514),
}
const DYES := {
	"indigo":Color(0.031,0.163,0.324),
	"madder":Color(0.416,0.042,0.028),
	"yellow":Color(0.82,0.446,0.021),
}


static func distance(road: Array) -> float:
	var meters := 0.0
	for i in range(1,road.size()):
		meters += (road[i-1] as Vector3).distance_to(road[i])
	return meters


static func along(road: Array,meters: float) -> Vector3:
	for i in range(1,road.size()):
		var start: Vector3 = road[i-1]
		var end: Vector3 = road[i]
		var length := start.distance_to(end)
		if meters<=length:
			return start.lerp(end,maxf(0,meters/length))
		meters -= length
	return road.back()


static func departure(j: RefCounted) -> float:
	return WARNED if j.copied_address else FINISH


static func working(j: RefCounted) -> bool:
	return j.elapsed<departure(j) and not j.reached("home")


static func at_bar(j: RefCounted) -> float:
	return departure(j)+distance(FIRST)/SPEED


static func unbarred(j: RefCounted) -> bool:
	return j.elapsed>=at_bar(j)+0.68


static func here(j: RefCounted) -> bool:
	return not j.reached("tap") and j.elapsed<at_bar(j)+STOP_FOR_BAR+distance(LAST)/SPEED


static func at(j: RefCounted) -> Vector3:
	var left: float = j.elapsed-departure(j)
	if left<=0:
		return STALL
	var meters := left*SPEED
	var remaining := meters-distance(FIRST)-SPEED*STOP_FOR_BAR
	return along(FIRST,meters) if remaining<0.0 else along(LAST,remaining)


const OFFER := [
	["dyer","Could you hold a hank for me? About so far apart."],
	["child","I'm on my way to my aunt's."],
	["dyer","Then you can take a little of the colour with you. Which one?"],
]
const NOTE := [
	["child","I gave some water to a woman with white stitches on her shawl."],
	["dyer","My niece. Did she ask you about our door?"],
	["child","She asked me not to tell anybody which one it was."],
	["dyer","Good. You haven't told me either."],
]
const HUES := {
	"indigo":[["dyer","Do you know when it turns that blue?"],["child","In the pot?"],["dyer","When you take it out. You have to let the air get to it."]],
	"madder":[["dyer","Mostly I buy tins now. This red came out of a root."],["child","Have you got some?"],["dyer","I had a whole sack once. There's the last of it, between your hands."]],
	"yellow":[["dyer","You should have seen our yellow before the rain."],["child","What happened?"],["dyer","For a week the sparrows had yellow feet."]],
}
const THANKS := [
	["dyer","Here. Enough for the edge of something."],
	["child","What if I need more?"],
	["dyer","There's a man in Lahore who knows my colours. I'll be asking him for work."],
]
const GONE := [
	["narrator","There was still a needle in the mat. The eye was threaded."],
	["child","Is anybody here?"],
	["voice","He took a bundle under one arm. He left the other one free for his niece."],
]
