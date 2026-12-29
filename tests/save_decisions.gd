extends "res://tests/run_tests.gd"
## Exercise the saved state that controls later conversations and the book.
## The five facts learned at the station cannot exist before that morning.
const Story := preload("res://scripts/story/story.gd")
const Facts := Story.Facts
const Text := Story.Text
const Doings := Story.Doings
const Aftermath := preload("res://scripts/story/aftermath.gd")
const Card := Story.Seventeenth
const Ways := ["door", "gate", "dawn"]
const Effects := {
	"carter": {"road_shut":"waits", "dyers_gate":"wheels", "lamp_man":"wheels", "he_stays":"wheels", "station_road":"road"},
	"reader": {"quiet_door":"door", "dyers_gate":"gate", "lamp_man":"gate", "road_shut":"page", "noise_passes":"sits"},
	"neighbour": {"dyers_gate":"sends", "lamp_man":"sends", "road_shut":"warns", "he_stays":"asks_him"},
}
var summary := {}


func _run() -> void:
	await process_frame
	_group = "chronology"
	_chronology()
	_group = "goodbyes"
	_goodbyes()
	_group = "letters"
	_letters()
	print("DECISION_STATES ", JSON.stringify(summary))
	_report()


func _chronology() -> void:
	var cases := 0
	for beat: String in ["tell", "bundle", "train", "august"]:
		for fact: String in Facts.OF_THE_MORNING:
			var knots := Story.Handkerchief.new()
			for id: String in ["quiet_door", fact]:
				knots.hear(id, Facts.ALL, Facts.JULY)
				knots.tie(id)
			var s := Story.new()
			var data := {"beat":beat, "knots":knots.to_save(), "told":fact}
			check(s.restore(JSON.parse_string(JSON.stringify(data))), "recover an otherwise readable save")
			check(s.told.is_empty(), "a station fact cannot be the report Father heard in July")
			var valid := beat in ["train", "august"]
			check(s.knots.is_tied(fact) == valid and s.knots.heard.has(fact) == valid and s.knots.ever.has(fact) == valid,
				"keep only facts that could belong to " + beat + "/" + fact)
			check(s.knots.corner_of("quiet_door") == 0 and s.knots.parts("quiet_door") == Facts.ALL, "preserve the valid knot")
			if beat == "tell":
				check(s.knots.tied().all(func(id: String) -> bool: return Text.TOLD.has(id)), "every answer to Father exists")
			elif beat == "bundle":
				var packing := Story.Packing.new(s)
				same(packing._worth_telling(), ["quiet_door"], "no missing Sunday reply")
				packing.free()
			cases += 1
			s.free()
	summary.chronology = cases


func _goodbyes() -> void:
	var replies := []
	var endings := {}
	for person: String in Doings.PEOPLE:
		for fact: String in Text.IN_OTHER_WORDS:
			for complete in [true, false]:
				var label := person + "/" + fact + ("/whole" if complete else "/half")
				var s := Story.new()
				s.knots.hear(fact, Facts.ALL if complete else Facts.Part.WHAT, Facts.JULY)
				var d := Doings.new()
				d.carried.assign(["key", "seeds", "doll"])
				d.tell(person, fact, s.knots.knows(fact, Facts.Part.CAUSE))
				s.doings.from_save(JSON.parse_string(JSON.stringify(d.to_save())))
				var pack := Story.Packing.new(s)
				pack._read({"phase":"lane", "who":person, "course":"reply"})
				check(fact in pack._worth_telling() and pack._choice == fact and pack._course == "reply", "resume " + label)
				var expected: String = Effects[person].get(fact, "") if complete else ""
				same(s.doings.outcome(person), expected, label + " remembered")
				same(s.grandfather_settled(), expected == "asks_him", "who persuaded Grandfather")
				for route: String in Ways:
					var page := Aftermath.lines(route, s.doings, s.knots, s.grandfather_settled())
					var lines: Dictionary = Text.AFTER_PEOPLE[person][expected]
					var target: String = lines.get(route, lines.any)
					check(page.count(target) == 1, "one account for " + label + "/" + route)
					endings[target] = true
				replies.append(label)
				pack.free()
				s.free()
	summary.goodbyes = replies.size()
	summary.distinct_accounts = endings.size()


func _letters() -> void:
	var drafts := {}
	var letters := {}
	var results := {}
	for way: String in Ways:
		for looked: Array in [[], ["gate"], ["door"], ["door", "gate"]]:
			if way == "gate" and "door" in looked:
				continue
			var s := Story.new()
			s.way = way
			var c := Card.new(s)
			c.away = way == "gate"
			c.looked.assign(looked)
			# No hearsay or prior information yet.
			var offered := _offered(c)
			check(("shut" in offered) == ("gate" in looked) and ("gate" in offered) == (c.away and not "gate" in looked)
				and ("door" in offered) == (way == "door" or "door" in looked) and ("still" in offered) == (way == "dawn")
				and not "road" in offered and "well" in offered, "only known news at " + way + str(looked))
			for fact: String in ["dyers_gate", "quiet_door", "noise_passes"]:
				s.knots.hear(fact, Facts.Part.WHAT, Facts.JULY)
			c.heard_road = true
			var choices := _offered(c)
			check(choices.size() == 5 and ("gate" in choices) != ("shut" in choices), "a route and a closure cannot both be offered")
			for what: String in choices:
				var hows := [""] if what == "well" else ["", "seen"]
				if Text.CARD.how.has(what):
					hows.append(what)
				var days := ["", "today"]
				if what in ["gate", "door", "still"]:
					days.append("thursday" if c._that_night(what) else "before")
				for how: String in hows:
					var witnessed := (what == "shut" or (what == "gate" and way == "gate")
						or (what == "door" and (way == "door" or "door" in looked))
						or (what == "still" and way == "dawn"))
					var claim := how == "seen" and not witnessed
					for when: String in days:
						var key := "/".join([way, what, how, when, str(claim)])
						if letters.has(key):
							continue
						letters[key] = true
						var writing := {"what":what, "how":how, "when":when}
						var state := {"stage":"write", "writing":{}, "heard":true, "looked":looked}
						for field: String in ["what", "how", "when"]:
							state.writing[field] = writing[field]
							var prefix := way + str(state.writing) + str(claim and state.writing.has("how"))
							if not drafts.has(prefix):
								drafts[prefix] = true
								_restore_line(s, state)
						_account(s, writing, claim, results)
			c.free()
			s.free()
	summary.partial_and_complete_drafts = drafts.size()
	summary.letters = letters.size()
	summary.postmarks = results.size()


func _offered(c: Card) -> Array:
	return c._could_say().map(func(row: Array) -> String: return row[0])


func _restore_line(s: Story, state: Dictionary) -> void:
	s.doings = Doings.new()
	var loaded := Card.new(s)
	loaded.away = s.way == "gate"
	loaded._restore(JSON.parse_string(JSON.stringify(state)))
	var expected: Dictionary = state.writing.duplicate()
	if expected.what == "well":
		expected.how = ""
	check(loaded._draft == expected and loaded._stage == "write", "only dry ink survives " + str(expected))
	check(s.doings.card.is_empty() == (not expected.has("when")), "unfinished letters remain unfinished")
	loaded.free()


func _account(s: Story, writing: Dictionary, claim: bool, results: Dictionary) -> void:
	var read := Doings.new()
	read.from_save(JSON.parse_string(JSON.stringify(s.doings.to_save())))
	check(read.card == writing and read.claimed == claim, "the original testimony survives " + str(writing))
	var worth := "whole"
	if writing.when.is_empty() or (writing.what == "gate" and writing.when == "today"):
		worth = "undated"
	elif writing.how.is_empty() and writing.what in ["shut", "road", "door", "still"]:
		worth = "bare"
	var key: String = writing.what + "/" + worth
	results[key] = true
	check(read.card_worth() == worth and Doings.Reverse.MARKS[writing.what].has(worth), "Masi's annotation for " + key)
	var page := Aftermath.lines(s.way, read, s.knots)
	check(Text.AFTER_CARD[writing.what][worth] in page and (Text.AFTER_CLAIM in page) == claim, "the last page remembers " + key)
	if claim:
		read.pencil = "heard"
		var correction := Aftermath.lines(s.way, read, s.knots)
		check(not Text.AFTER_CLAIM in correction and Doings.Reverse.REMEMBER.heard in correction
			and Text.AFTER_CARD[writing.what][worth] in correction, "the pencil correction preserves the original note")
