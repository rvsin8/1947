extends RefCounted
## One evening in September. These times are relative to Kiran looking
## up from the yard. No answer is required to bring the family inside.
const WAIT := 24.0
const HEAR := 2.82
const REPEAT := 12.7
const GAP := 1.63
const LATCH := Vector3(6.371,1.203,-22.026)
const SILL := Vector3(6.09,0,-22.63)
const BEGIN := Vector3(7.44,0.02,-26.24)
const MASI := Vector3(4.00,0,-26.76)
const START := {
	"mother":Vector3(6.04,0,-21.07),
	"sister":Vector3(6.91,0,-20.59),
	"father":Vector3(5.34,0,-19.53),
}
const STOP := {
	"mother":Vector3(7.14,0,-24.74),
	"sister":Vector3(6.207,0,-24.748),
	"father":Vector3(4.88,0,-24.92),
}
const ORDER := {"mother":0.0,"sister":1.49,"father":2.72}
const WHO := ["mother","sister","father"]
const START_ALONE := Vector3(6.12,0,-21.11)
const MASI_HANDLE := Vector3(6.927,0,-23.104)
const MASI_SIDE := Vector3(8.014,0,-23.738)
const OPEN_TIME := 1.29
const INDOORS := 9.3
const MAX_TIME := 120.0

var seconds := 0.0
var beats: Array[float] = []
var first := ""


static func relevant(route: String,apart: bool) -> bool:
	return route in ["alone","with_him"] or apart


func record() -> Dictionary:
	return {"seconds":seconds,"beats":beats.duplicate(),"first":first}


func restore(data: Variant, only_father: bool) -> void:
	seconds = 0.0
	beats.clear()
	first = ""
	if not data is Dictionary:
		return
	var t: Variant = data.get("seconds")
	if (t is float or t is int) and is_finite(t):
		seconds = clampf(t,0.0,MAX_TIME)
	var strokes: Variant = data.get("beats")
	if strokes is Array and strokes.size()<=3:
		for at: Variant in strokes:
			if (at is float or at is int) and is_finite(at) and at>=0.0 and at<=seconds and can_tap(at) and (beats.is_empty() or at>beats.back()):
				beats.append(at)
	var role: Variant = data.get("first")
	if inside() and role is String and role in WHO and (not only_father or role=="father"):
		first = role


func can_tap(at := -1.0) -> bool:
	var now := seconds if at<0.0 else at
	if beats.size()>=3 or now>=WAIT:
		return false
	return beats.is_empty() or now<beats.back()+GAP


func knock() -> bool:
	if not can_tap():
		return false
	if not beats.is_empty() and seconds<=beats.back()+0.086:
		return false
	beats.append(seconds)
	return true


func answer_at() -> float:
	if beats.is_empty():
		return WAIT
	return minf(WAIT,beats.back()+(0.94 if beats.size()==3 else GAP))


func unfasten() -> float:
	return answer_at()+3.62


func inside() -> bool:
	return seconds>=unfasten()+INDOORS


func hinge() -> float:
	return PI*0.49*smoothstep(0.0,OPEN_TIME,seconds-unfasten())


func masi() -> Vector3:
	var u := seconds-answer_at()
	if u<=0:
		return MASI
	if u<3.62:
		return MASI.lerp(MASI_HANDLE,u/3.62)
	return MASI_HANDLE.lerp(MASI_SIDE,smoothstep(4.3,5.94,u))


func where(role: String,alone: bool) -> Vector3:
	var p: Vector3 = START_ALONE if alone else START[role]
	var end: Vector3 = STOP[role]
	# The last person takes the small step out of the light, beside his wife.
	var u: float = seconds-unfasten()-0.93-(0.0 if alone else ORDER[role])
	var span := p.distance_to(SILL)
	var walked := maxf(0.0,u)*1.18
	if walked<=span:
		return p.lerp(SILL,walked/span)
	return SILL.move_toward(end,walked-span)


func advance(delta: float) -> void:
	seconds = minf(MAX_TIME,seconds+maxf(0.0,delta))


func sound_match(code: int) -> bool:
	return code>0 and code==beats.size()


func words(only_father: bool, code: int, no_word: bool, elder: bool) -> Array:
	if only_father:
		var looked := [["father","I went back to the pump. I thought you might be thirsty."],["child","I was."]]
		if not no_word:
			looked = [["father","Read it to me."],["child","What?"],["father","What Leela wrote on this scrap. I kept looking at it all the way up the lane."]]
		return looked + [["child","Your hand's gone cold."],["father","Keep it a minute, then."]]
	var replies := {
		"mother":[["child","Where's your plait?"],["mother","It's under here. Feel."],["child","The knot was on the other side."],["mother","You've got taller. You couldn't reach it before."]],
		"father":[["father","You can let go of my sleeve. I'm taking my shoes off."],["child","First one, then the other."],["father","Right. You hold this arm."]],
		"sister":[["sister","I got to your side of the bed."],["child","Which side?"],["sister","The side by the wall. I kept thinking you'd push me over."]],
	}
	var lines: Array = replies.get(first,replies.sister).duplicate()
	if beats.is_empty():
		lines += [["sister","Didn't you hear me?"],["child","I was waiting to hear it again."]]
	elif sound_match(code):
		lines += [["sister","See? I knew it was you."],["child","You said you would. Even in the dark."]]
	else:
		lines += [["sister","That's not how we did it."],["child","No?"],["sister","Do it the new way, then. I'll learn."]]
	if elder:
		lines += [["grandfather","Is there a place where an old man can put his feet?"],["mother","Put them on my lap."]]
	else:
		lines += [["child","And Grandfather?"],["mother","Your father asks every cart that comes in."]]
	return lines


func remember(code: int, waiting_for_father: bool, name_left: bool) -> String:
	if waiting_for_father:
		return "For years Father kept the scrap with my name in his wallet. On the back he did a sum and put down the size of my shoes." if name_left else "I knew the shape of Father's hand in the dark. One finger had a dent where he held his pen."
	if beats.is_empty():
		return "I let Masi go to the door. For a minute I could have my whole family on the other side of it."
	if not sound_match(code):
		return "My sister used one signal at the house in Lahore and another in Amritsar. I could tell where she'd been in her dreams by the way she woke me."
	return {"mother":"The knot of Mother's hair had moved. My hand went on looking for it in its old place.",
			"father":"Until the soles of his shoes were dry I sat with Father on the step, each of us with one shoe on.",
			"sister":"That night my sister kicked me. We were head to foot again, with the wall on her side."}.get(first,"")
