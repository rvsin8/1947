extends RefCounted
## A card carried by hand. The marks in pencil belong to Masi waiting
## in Amritsar. The last line, added beside the address, is Kiran's.
const MARKS := {
	"gate":{
		"whole":"The dyers have put three nails in it since.",
		"undated":"Ask the carter again. Which day?",
	},
	"shut":{
		"whole":"Try the carts. Ask for five together.",
		"undated":"Inside or outside?",
		"bare":"Who saw the nails?",
	},
	"door":{
		"whole":"The blue door? Ask about the woman there.",
		"undated":"Two knocks. Can't hear them from the back.",
		"bare":"The girl who came for buttermilk?",
	},
	"road":{
		"whole":"How many days from the last train?",
		"undated":"Two tiffins. Take them again tomorrow.",
		"bare":"Find someone who's walked it.",
	},
	"still":{
		"whole":"We did that too.",
		"undated":"Was that the night I sat up?",
		"bare":"My sister's words.",
	},
	"well":{
		"whole":"Five.",
		"undated":"Put this away with today's paper.",
	},
}
const ADDED := {
	"heard":"I heard it. I didn't see it.",
	"here":"I live here too.",
	"there":"Our house is in Lahore.",
}
const REMEMBER := {
	"heard":"In October I wrote underneath that I had only heard it. Masi read the two lines aloud. She left them both there.",
	"here":"I added myself to Masi's address. Her tea tin stood on the word “here” and left a little circle round it.",
	"there":"I put our house in Lahore underneath the address in Amritsar. Masi said the card knew the way between them.",
}
const WORDS := {
	"heard":[["child","I only heard it, Masi."],["aunty","Let me read that."],["child","Shall I rub the other one out?"],["aunty","How would I know what you were telling me today?"]],
	"here":[["child","I live here too."],["aunty","A little to the left."],["child","What?"],["aunty","The tin. You'll cover up your whole address."]],
	"there":[["child","I've put both houses, Masi."],["aunty","Good. This card knows the way."]],
}
const CHOICES := {
	"read":[["turn","Turn it over"],["away","Put it back"]],
	"noted":[["turn","Turn it over"],["write","Add a line"],["away","Put it back"]],
}


static func additions(claimed: bool) -> Array:
	var result := []
	if claimed:
		result.append(["heard",ADDED.heard])
	result.append(["here",ADDED.here])
	result.append(["there",ADDED.there])
	result.append(["leave","(Put the pencil down.)"])
	return result
