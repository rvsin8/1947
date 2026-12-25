extends RefCounted
## What people in the story believe. Everything heard has three parts: what is said, how the speaker
## knows it (cause) and when that was (time). Whether it is so is kept apart from that, for each
## month. The game never says so while the story runs: only F10 and the last pages do.
## Nobody's religion is ever given, and nobody's honesty depends on it.

enum Part { WHAT = 1, CAUSE = 2, TIME = 4 }

const ALL := 7
const PARTS: Array = [Part.WHAT, Part.CAUSE, Part.TIME]
const PART_NAMES := {Part.WHAT: "What", Part.CAUSE: "How they know", Part.TIME: "When"}
const JULY := "july"
const AUGUST := "august"

## Under each month: the time as it was told then, and whether the belief was so.
const FACTS := {
	"quiet_door": {
		"name": "The quiet door",
		"who": "The neighbour across the lane",
		"what": "Her door makes no sound. Knock low, twice.",
		"cause": "She oiled the hinge herself.",
		"july": {"time": "This week, in July.", "so": true},
		"august": {"time": "This morning.", "so": true},
		"was": "It opened without a sound, that night too.",
	},
	"dyers_gate": {
		"name": "The dyers' gate",
		"who": "The shopkeeper",
		"what": "The gate only looks barred. The bar lifts.",
		"cause": "He puts it back himself, behind the lampman.",
		"july": {"time": "The night before, in July.", "so": true},
		"august": {"time": "Last night.", "so": true},
		"was": "The bar only rested on its hooks. Most of the lane never tried it.",
	},
	"lamp_man": {
		"name": "The man with the lamp",
		"who": "The lampman from the railway",
		"what": "When the road is shut, he walks home by the dyers' lane.",
		"cause": "He walks it himself, with his own lamp.",
		"july": {"time": "Three times in one week, in July.", "so": true},
		"august": {"time": "Last night too.", "so": true},
		"was": "He walked it that night as well, more than once.",
	},
	"station_road": {
		"name": "The station road",
		"who": "The carter",
		"what": "The station road is open, with soldiers along it.",
		"cause": "His cousin wrote it in a letter.",
		"july": {"time": "The letter was twelve days old, in July.", "so": false},
		"august": {"time": "The letter was twelve days old, in July.", "so": false},
		"was": "It was open on the day of the letter. The letter travelled for twelve days.",
	},
	"road_shut": {
		"name": "The shut road",
		"who": "The lampman from the railway",
		"what": "The station road is shut at night.",
		"cause": "He was turned back there himself.",
		"july": {"time": "The night before, in July.", "so": true},
		"august": {"time": "The night before, in July.", "so": true},
		"was": "It was shut on the last night as well.",
	},
	"line_known": {
		"name": "The line",
		"who": "The man with the newspaper",
		"what": "The line is already decided.",
		"cause": "The paper said that someone in an office had said so.",
		"july": {"time": "Last week's paper, in July.", "so": false},
		"august": {"time": "Last week's paper, in July.", "so": false},
		"was": "Not in July. It was signed on 12 August and shown to the public on 17 August.",
	},
	"no_one_moves": {
		"name": "Nobody will have to move",
		"who": "Grandfather",
		"what": "Nobody will have to move.",
		"cause": "Rulers changed before, and nobody had to.",
		"july": {"time": "When he was young.", "so": false},
		"august": {"time": "When he was young.", "so": false},
		"was": "Millions had to, in both directions.",
	},
	"noise_passes": {
		"name": "Sitting still",
		"who": "Mother and Father",
		"what": "Lamp out, door barred, sit still. It passes before first light.",
		"cause": "They sat there themselves.",
		"july": {"time": "In March.", "so": true},
		"august": {"time": "In March.", "so": true},
		"was": "That night, in this lane, it did.",
	},
	"he_stays": {
		"name": "Grandfather's place",
		"who": "Grandfather",
		"what": "Grandfather means to stay behind when we go.",
		"cause": "He told Mother so himself.",
		"july": {"time": "On the morning when we packed.", "so": true},
		"august": {"time": "On the morning when we packed.", "so": true},
		"was": "He meant it. Nobody had asked him to come.",
	},
}


static func has(id: String) -> bool:
	return FACTS.has(id)


static func name_of(id: String) -> String:
	return FACTS[id]["name"]


## One part of a fact in words, as it was told in `month`.
static func words(id: String, part: int, month: String) -> String:
	var fact: Dictionary = FACTS[id]
	match part:
		Part.WHAT:
			return fact["what"]
		Part.CAUSE:
			return fact["cause"]
		_:
			return fact[month]["time"]


static func is_so(id: String, month: String) -> bool:
	return FACTS[id][month]["so"]


static func count(parts: int) -> int:
	var n := 0
	for part: int in PARTS:
		n += 1 if parts & part else 0
	return n
