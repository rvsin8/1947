extends RefCounted
## The page after an ending: what became of the things that were carried and of the people in the
## lane, and what the card was worth, as far as the child ever learned it.

const Doings := preload("res://scripts/story/doings.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Text := preload("res://scripts/story/script_text.gd")


## The lines of that page, in order. `ending` is "door", "gate" or "dawn"; `settled` says whether
## somebody had already talked Grandfather out of staying.
static func lines(ending: String, doings: Doings, knots: Handkerchief, settled := false) -> Array[String]:
	var out: Array[String] = []
	for thing in doings.carried:
		out.append(Text.AFTER_THINGS[thing]["gate" if ending == "gate" else "home"])
	for person in Doings.PEOPLE:
		var ways: Dictionary = Text.AFTER_PEOPLE[person][doings.outcome(person)]
		out.append(ways[ending] if ways.has(ending) else ways["any"])
	if ending != "gate" and not settled and knots.ever.has("he_stays"):
		out.append(Text.AFTER_GRANDFATHER)
	if doings.missed != "":
		out.append(MorningText.AFTER_MISSED[doings.missed])
	if not doings.card.is_empty():
		out.append(Text.AFTER_CARD[doings.card["what"]][doings.card_worth()])
		if doings.claimed:
			out.append(Text.AFTER_CLAIM)
	return out
