extends RefCounted
## What the child has done besides listening: what it chose to carry, whom it told what, and the small
## answers that somebody remembers later. The endings and the last pages are told from this.

const Facts := preload("res://scripts/story/facts.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Text := preload("res://scripts/story/script_text.gd")

## So many things fit into the cloth.
const ROOM := 3
const PEOPLE: Array[String] = ["carter", "reader", "neighbour"]

## What is in the bundle, in the order in which it was laid there.
var carried: Array[String] = []
## Whom the child told what on 10 August: person -> {"fact": id, "whole": the child knew how they know}.
var told: Dictionary = {}
## The siblings hid together while Grandfather pretended not to see them.
var hid_together := false
## What became of the small coin at the shop.
var coin := ""
## Even if the child tied the money back into Mother’s original corner.
var retied := false
## Who gets the middle stitch of the courtyard washing.
var middle := ""
## Why the train of 13 August left without them: "late", "half", "knew" or "nobody"; "" if it did not.
var missed := ""
var stepped_off := false
## The rhythm the children taught each other over breakfast.
var signal_game := ""
var taps: Array[float] = []
## What the child answered its sister on the last night, and whether it held her hand.
var answer := ""
var held_hand := false
## The card of 17 August: what it says, how the child says that it knows, and when that was: names from
## Text.CARD, "" for a line left empty. `claimed` if it says "I have seen it" about something only heard.
var card := {}
var claimed := false


func signal_delays() -> Array:
	return taps if signal_game == "ours" else MorningText.SIGNALS[signal_game].delays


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


func to_save() -> Dictionary:
	return {"hid_together": hid_together, "retied": retied, "middle": middle, "carried": carried.duplicate(), "told": told.duplicate(true), "coin": coin, "missed": missed, "stepped_off": stepped_off, "signal_game": signal_game, "taps": taps.duplicate()}


## Reads it back and drops whatever makes no sense. A story kept by an older game has none of it.
func from_save(data: Variant) -> void:
	carried.clear()
	told.clear()
	hid_together = false
	retied = false
	middle = ""
	coin = ""
	missed = ""
	stepped_off = false
	signal_game = ""
	taps.clear()
	answer = ""
	held_hand = false
	card = {}
	claimed = false
	if not (data is Dictionary):
		return
	var hidden: Variant = data.get("hid_together", false)
	hid_together = hidden is bool and hidden
	retied = data.get("retied") == true
	var stitch: Variant = data.get("middle")
	if stitch is String and stitch in ["sister", "grandfather"]:
		middle = stitch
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
	var left: Variant = data.get("coin", "")
	if left is String and left in ["chickpeas", "coin"]:
		coin = left
	var why: Variant = data.get("missed", "")
	if why is String and MorningText.AUGUST.has(why):
		missed = why
		stepped_off = data.get("stepped_off") == true
	var game: Variant = data.get("signal_game")
	if game is String and MorningText.SIGNALS.has(game):
		if game == "ours":
			var saved: Variant = data.get("taps")
			if not valid_taps(saved):
				return
			taps.assign(saved)
		signal_game = game


## Only the train carrying Father can supply this memory. A knock needs its original timing.
static func father_memory(record: Dictionary) -> String:
	if record.get("family") in ["four", "five"] and record.get("middle") in ["sister", "grandfather"]:
		if record.get("father_memory") == "sleeve":
			return "sleeve"
		if record.get("father_memory") == "knock" and valid_taps(record.get("rhythm")):
			return "knock"
	return ""


static func valid_taps(saved: Variant) -> bool:
	if not saved is Array or saved.size() != 4:
		return false
	for i in 4:
		var value: Variant = saved[i]
		if not (value is float or value is int) or not is_finite(float(value)):
			return false
		if (i == 0 and value != 0) or (i > 0 and (value < 0.1 or value > 2.0)):
			return false
	return true


## Only a complete Sunday bundle tells us what stayed behind.
static func left_home(items: Variant, keepsake: Variant = "") -> Array[String]:
	var left: Array[String] = []
	if not items is Array or items.size() != ROOM or (keepsake != "" and not keepsake in items):
		return left
	for id: String in Text.LEFT_BEHIND:
		if id not in items:
			left.append(id)
	if left.size() != Text.THINGS.size() - ROOM:
		left.clear()
	return left
