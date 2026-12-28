extends RefCounted
## What the child has done besides listening: what it chose to carry, whom it told what, and the small
## answers that somebody remembers later. The endings and the last pages are told from this.

const Reverse := preload("res://scripts/story/card_back.gd")
const Facts := preload("res://scripts/story/facts.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Text := preload("res://scripts/story/script_text.gd")

## So many things fit into the cloth.
const ROOM := 3
const PEOPLE: Array[String] = ["carter", "reader", "neighbour"]

## What is in the bundle, in the order in which it was laid there.
var carried: Array[String] = []
var tea: Array[String] = []
var tap := ""
## Whether the sisters heard the squeak in July and answered it in October.
var mill := ""
## Whom the child told what on 10 August: person -> {"fact": id, "whole": the child knew how they know}.
var told: Dictionary = {}
## What became of the small coin at the shop: "chickpeas", "coin", or "" if it was never offered.
var coin := ""
## Bought in time, borrowed next door, or back with both coins.
var errand := ""
## The report as Kiran last saw it. A pencilled circle is permanent.
var fold := ""
## The number requested of the operator in the green window.
var number := ""
## The length that came down the string from the green window.
var measure := ""
## The two woodcuts, each an irreversible position on the spread cotton.
var impressions := Vector2(-1.,-1.)
## Farida described her daughter’s bird, even if I never used her block.
var farida := false
## Why the train of 13 August left without them: "late", "half", "knew" or "nobody"; "" if it did not.
var missed := ""
## What the child answered its sister on the last night, and whether it held her hand.
var answer := ""
var held_hand := false
## The card of 17 August: what it says, how the child says that it knows, and when that was: names from
## Text.CARD, "" for a line left empty. `claimed` if it says "I have seen it" about something only heard.
var card := {}
var claimed := false
## October. A later line never alters the three lines that travelled.
var pencil := ""
var reading := ""


func tell(person: String, fact: String, whole: bool) -> void:
	told[person] = {"fact": fact, "whole": whole}


## What comes of what somebody was told: a word from Text.PASSED_ON, or "" if nothing does. Nobody
## acts on a thing that the child knows only by half.
func outcome(person: String) -> String:
	if not told.has(person) or not told[person]["whole"]:
		return ""
	var about: Dictionary = Text.PASSED_ON.get(person, {})
	return about[told[person]["fact"]][0] if about.has(told[person]["fact"]) else ""


## How much the card was worth to somebody who had to walk on it. A way that has been shut since then
## helps only if the card says how old it is.
func card_worth() -> String:
	if card.is_empty():
		return ""
	if card["when"] == "" or (card["what"] == "gate" and card["when"] == "today"):
		return "undated"
	if card["how"] == "" and Text.AFTER_CARD[card["what"]].has("bare"):
		return "bare"
	return "whole"


## The first of these things that is in the bundle, or "".
func first_of(things: Array[String]) -> String:
	for thing in things:
		if thing in carried:
			return thing
	return ""


func past_the_fold() -> bool:
	return fold in ["read","until","lahore"]


func to_save() -> Dictionary:
	return {
		"farida":farida, "impressions":[impressions.x,impressions.y], "tea": tea.duplicate(), "tap": tap, "mill":mill, "carried": carried.duplicate(), "told": told.duplicate(true),
		"errand":errand, "fold":fold, "number":number, "measure":measure, "coin": coin, "missed": missed, "answer": answer, "held_hand": held_hand,
		"card": card.duplicate(true), "claimed": claimed, "pencil":pencil, "reading":reading,
	}


## Reads it back and drops whatever makes no sense. A story kept by an older game has none of it.
func from_save(data: Variant) -> void:
	carried.clear()
	tea.clear()
	tap = ""
	mill = ""
	told.clear()
	coin = ""
	errand = ""
	fold = ""
	number = ""
	measure = ""
	farida = false
	impressions = Vector2(-1.,-1.)
	missed = ""
	answer = ""
	held_hand = false
	card = {}
	claimed = false
	reading = ""
	pencil = ""
	if not (data is Dictionary):
		return
	if data.get("mill") in ["mouse","home","again","together"]:
		mill = data.mill
	if data.get("tea") is Array:
		for who: Variant in data.tea:
			if who is String and who in ["mother", "father", "grandfather"] and not who in tea:
				tea.append(who)
	if data.get("tap") in ["one", "two", "three"] and tea.size() == 3:
		tap = data.tap
	var things: Variant = data.get("carried", [])
	if things is Array:
		for thing: Variant in things:
			if thing is String and Text.THINGS.has(thing) and not (thing in carried) and carried.size() < ROOM:
				carried.append(thing)
	var words: Variant = data.get("told", {})
	if words is Dictionary:
		for person: Variant in words:
			var said: Variant = words[person]
			if not (person is String and person in PEOPLE and said is Dictionary):
				continue
			var fact: Variant = said.get("fact", "")
			var whole: Variant = said.get("whole", false)
			if fact is String and Facts.has(fact):
				tell(person, fact, whole is bool and whole)
	if data.get("errand") in ["bought","shut","borrowed","empty"]:
		errand = data.errand
	farida = is_same(data.get("farida"),true)
	var ink: Variant = data.get("impressions")
	if ink is Array and ink.size()==2:
		for i in 2:
			var x: Variant = ink[i]
			if (x is int or x is float) and is_finite(x) and x>=.145 and x<=.855:
				impressions[i] = x
	if data.get("measure") in ["spool","mark","declined","late","east"]:
		measure = data.measure
	if data.get("number") in ["moon","masi","self","late"]:
		number = data.number
	if data.get("fold") in ["seen","read","until","lahore"]:
		fold = data.fold
	var left: Variant = data.get("coin", "")
	if left is String and left in ["chickpeas", "coin"] and errand in ["","bought"]:
		coin = left
	var why: Variant = data.get("missed", "")
	if why is String and MorningText.AUGUST.has(why):
		missed = why
	if data.get("answer") in ["noise", "people", "unknown"]:
		answer = data.answer
	held_hand = data.get("held_hand") is bool and data.held_hand
	var written: Variant = data.get("card")
	if written is Dictionary and written.get("what") is String and Text.AFTER_CARD.has(written.what):
		var how: Variant = written.get("how")
		var when: Variant = written.get("when")
		if not how is String or not Text.CARD.how.has(how) or how not in ["seen", written.what] or written.what == "well":
			how = ""
		if not when is String or not Text.CARD.when.has(when):
			when = ""
		card = {"what": written.what, "how": how, "when": when}
		claimed = how == "seen" and data.get("claimed") is bool and data.claimed
		if data.get("pencil") is String and Reverse.ADDED.has(data.pencil) and (data.pencil!="heard" or claimed):
			pencil = data.pencil
		if data.get("reading") in ["front","back","pencil","show","speak"]:
			reading = data.reading
			if (pencil.is_empty() and reading in ["show","speak"]) or (not pencil.is_empty() and reading=="pencil"):
				reading = "back"
