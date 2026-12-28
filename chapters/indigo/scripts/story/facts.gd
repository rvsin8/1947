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
		"was": "The July law put Lahore in West Punjab for the time being. We learned the final line on 17 August.",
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
	# 13 August. Until then nobody can have heard these.
	"train_late": {
		"name": "Twenty past nine",
		"who": "Father",
		"what": "The train to Amritsar leaves at twenty past nine.",
		"cause": "The clerk at the window told him so himself.",
		"july": {"time": "Last Wednesday.", "so": false},
		"august": {"time": "The Wednesday before.", "so": false},
		"was": "It had been so until Monday.",
	},
	"train_lamp": {
		"name": "Twenty to nine",
		"who": "The lampman from the railway",
		"what": "The train to Amritsar leaves at twenty to nine.",
		"cause": "He hung the lamp on its last carriage himself.",
		"july": {"time": "Since Monday.", "so": true},
		"august": {"time": "Since Monday.", "so": true},
		"was": "It left at twenty to nine, to the minute.",
	},
	"train_board": {
		"name": "The board in the hall",
		"who": "The board at the station",
		"what": "The train to Amritsar leaves at 8.40.",
		"cause": "I read it there myself.",
		"july": {"time": "On Wednesday morning.", "so": true},
		"august": {"time": "On Wednesday morning.", "so": true},
		"was": "It left at 8.40. Anybody could have read it.",
	},
	"blue_parcel": {
		"name": "Five red stitches",
		"who": "Tea seller",
		"what": "Father took the blue parcel towards the station steps.",
		"cause": "The tea seller saw the patch with five red stitches.",
		"july": {"time": "On Wednesday morning.", "so": true},
		"august": {"time": "Yesterday morning.", "so": false},
		"was": "The seller saw the patch go by. He could not see the carriage doors.",
	},
	"tea_sighting": {
		"name": "Past the tea stall",
		"who": "Tea seller",
		"what": "Mother and my sister went towards the station.",
		"cause": "He saw my sister counting his cups.",
		"july": {"time": "On Wednesday morning.", "so": true},
		"august": {"time": "Yesterday morning.", "so": false},
		"was": "He saw them pass. He could not see which carriage they took.",
	},
	"meeting": {
		"name": "Under the clock",
		"who": "Mother",
		"what": "If we lose each other: under the station clock, and stand still.",
		"cause": "She was found there herself once.",
		"july": {"time": "When she was as old as I am.", "so": true},
		"august": {"time": "When she was as old as I am.", "so": true},
		"was": "Everybody who had lost somebody looked there first.",
	},
	"aunt_house": {
		"name": "The third door",
		"who": "Mother",
		"what": "My aunt lives in the quilt-makers' lane, at the third door.",
		"cause": "Mother has stood before it. A small tree grows out of the wall.",
		"july": {"time": "In the spring.", "so": true},
		"august": {"time": "In the spring.", "so": true},
		"was": "She still lived there. The tree had grown.",
	},
}
## What can only be heard on 13 August.
const OF_THE_MORNING: Array[String] = ["train_late", "train_lamp", "train_board", "meeting", "aunt_house", "tea_sighting", "blue_parcel"]
const SIGHTINGS := ["tea_sighting", "blue_parcel"]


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
