extends RefCounted
## A fictional oral history. The granddaughter can amend her school recording.
## Only the last completed crossing supplies memories. A replay never edits it.

const Doings := preload("res://scripts/story/doings.gd")
const Postcard := preload("res://scripts/story/postcard.gd")
const Words := preload("res://scripts/story/morning_text.gd")
const Text := preload("res://scripts/story/script_text.gd")

## A fictional correspondence. Karnal district is in section 3
## of the Punjab Reorganisation Act 1966.
const LETTERS := {
	"older": ["October 1965", "14, Kikar Lane", "Karnal, Punjab"],
	"newer": ["December 1966", "14, Kikar Lane", "Karnal, Haryana"],
}

const MEMORIES := {
	"buffaloes": ["The train was late because there were buffaloes on the track.", "That was a game his mother played with him. Two buffaloes pulled the train. One kept stopping for grass. That’s how we knew we’d found her boy.", "I put the buffaloes back in. This time I said who told the story."],
	"sail": ["You found a little boy on the platform.", "His mother found him. I found his shirt. There was a little red sail on the pocket.", "My grandparent found a shirt. The boy’s mother had sewn a boat on it."],
	"message": ["You told the clerk about the boy and he got home.", "Did I tell you that? The clerk left half a page empty. For all I know it’s empty still.", "There’s half a page here where I don’t know what happened."],
	"home": ["You drew your house for the man at the station.", "Two houses. Ours and the one across the lane. The doors were open so we could talk while we cooked.", "I drew the other house in. Now the doors face each other."],
	"lane": ["You drew the way to your aunt’s house.", "I drew our lane in Lahore. The clerk put my aunt’s address beside it. You could get from one to the other with a finger.", "On the page it’s this far. You can’t see my fingers. I’ll take a picture."],
}
## The first line belongs to the grandparent. The second is the child's retelling.
const HALT := {
	"search": ["We got the door open. She told us about the boat on her boy’s pocket. My father drew it on his palm. My sister opened his fist at Amritsar.", "My great-grandfather had a boat in his fist. His daughter made him open it."],
	"boat": ["We lifted the bolt. I lost my window seat when she climbed in. She said to look for a little boat on a blue shirt.", "All the way to Amritsar my grandparent was looking at people’s pockets."],
	"window": ["We left it shut. I called Bittu through the bars. Then I saw my sister’s arm out of the next carriage. She was calling him too.", "They couldn’t get to each other. They could hear each other saying the same boy’s name."],
	"address": ["We left it shut. I called Bittu through the bars. In between I said the name of my aunt’s house. I was eleven. I thought one might push the other out.", "My grandparent had two things to remember. Someone else’s child and the way home."],
	"call": ["We left it shut. His mother gave me a name to call through the bars. Bittu. Three people answered.", "One woman asked for her boy and three people answered to his name."],
}

## Her notes distinguish the fictional journey from the publication of the award.
const SCHOOL_DATES := {
	"train_date": ["13 August 1947   ·   Lahore to Amritsar", "17 August 1947   ·   Punjab boundary made public"],
	"july_list": ["18 July   ·   Indian Independence Act, Second Schedule", "West Punjab, provisionally   ·   Lahore and Gurdaspur among the districts listed"],
	"ravi": ["17 August   ·   The Partition Museum, Punjab", "Gurdaspur district   ·   Shakargarh in Pakistan, the three eastern tehsils in India"],
}

## Fictional household sounds in Brampton, prompted by the night on the card.
const NIGHT_SOUNDS := {
	"door": ["Knock low, twice", "Two soft knocks on a cupboard door.", "“And then the door creaks?”\n\n“No. She oiled the hinge. We had to watch for the dark bit getting wider.”", [[0.35, "cabinet_tap"], [0.48, "cabinet_tap"]]],
	"gate": ["Lift the bar", "A chair leg scrapes the floor. A cupboard swings open.", "“Is that how the gate sounded?”\n\n“Your chair’s a little better behaved. Hold it open. My grandfather’s still coming.”", [[0.35, "chair"], [1.10, "cupboard"]]],
	"dawn": ["Blow out the lamp", "A breath against the phone. A wooden spoon slides across a drawer.", "“Then we put the bar across the door.”\n\n“Should I turn the light back on?”\n\n“Wait a minute. I can hear your kitchen clock.”", [[0.35, "puff"], [1.10, "spoon"], [1.4, "clock"], [1.0, "clock"], [1.0, "clock"]]],
}

const FAMILY := {
	"five": "There were five of us. I can still see Grandfather trying to count us without counting himself.",
	"four": "Four of us got down. I counted twice. I knew whose face I was looking for.",
	"alone": "I got down alone. My parents and my sister came on foot in September.",
	"with_him": "Grandfather and I got down together. The others came on foot in September.",
}


static func available(record: Variant) -> bool:
	return record is Dictionary and not options(record).is_empty()


static func railway(record: Dictionary) -> bool:
	return MEMORIES.has(record.get("register")) and FAMILY.has(record.get("family"))


static func opening(record: Dictionary) -> String:
	var routes := options(record)
	return "choose" if routes.size() > 1 else (routes[0][1] if not routes.is_empty() else "end")


static func options(record: Dictionary) -> Array:
	var routes := []
	if railway(record):
		routes.append(["The train to Amritsar", "ring"])
	if Postcard.valid(record.get("postcard")):
		routes.append(["The postcard of 17 August", "envelope"])
	if Words.RETURN.has(record.get("reunion")):
		routes.append(["Father walks back to Lahore", "spoons"])
	if Words.HOUSE_SEARCH.has(record.get("pair")):
		routes.append(["Father stays in Lahore", "pair"])
	return routes


## Only the granddaughter’s draft for this call. A blank caption is a choice.
const ALBUM := {
	"courtyard": ["Amritsar   ·   June 1984", "“Mum’s on a bicycle. Why’s the back covered in writing?”\n\n“I was keeping track of who’d got home. The Indian Army had gone into the Harmandir Sahib complex. Pilgrims were killed there.”\n\n“Did you see it?”\n\n“No. I was here, waiting.”", "Amritsar, June 1984. My grandparent wrote down who came home.", "The bicycle"],
	"veranda": ["Delhi   ·   November 1984", "“Is that the same bicycle?”\n\n“Look at the red bell. This one was my cousin’s in Delhi. After Indira Gandhi was assassinated, mobs killed Sikhs in the city. He slept at a neighbour’s.”\n\n“Is that their house?”\n\n“I never asked.”", "Delhi, November 1984. My grandparent’s cousin slept at a neighbour’s house.", "The bell"],
}


static func album_step(record: Dictionary, step: String) -> String:
	if step == "album":
		record["captions"] = {}
		return "prints"
	for photo: String in ALBUM:
		if step in ["write_" + photo, "blank_" + photo]:
			record.captions[photo] = step == "write_" + photo
			return "proof" if record.captions.size() == ALBUM.size() else "prints"
	return step


static func _prints(record: Dictionary, step: String) -> Array:
	var captions: Dictionary = record.get("captions", {})
	if ALBUM.has(step):
		var print_data: Array = ALBUM[step]
		return [print_data[0], print_data[1], [["Draft a family caption", "write_" + step], ["Leave the caption blank", "blank_" + step]]]
	if step == "prints":
		var choices := []
		for photo: String in ALBUM:
			if not captions.has(photo):
				choices.append(["Turn over the print with " + ("Mum" if photo == "courtyard" else "the bell"), photo])
		return ["Two prints   ·   Fiction", "“Two bicycles. Someone’s written 1984 on both. Were they taken the same day?”" if captions.is_empty() else "I hear the album rings snap open. “What about the other one?”", choices]
	return ["Her album   ·   Off the record", "“Those stay here. What can I say at school?”", [["Explain the two dates", "dates"], ["Start the album again", "album"], ["Stay with the station", "station"]]]


static func album_lines(captions: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for photo: String in ALBUM:
		lines.append(ALBUM[photo][2] if captions[photo] else ALBUM[photo][3] + "   ·   [left blank]")
	return lines


## A reconstruction in a school notebook. Never fill a gap in an older save.
static func register_notes(record: Dictionary) -> Array:
	if record.get("register") != "message" or not Words.CROSSING.has(record.get("route")):
		return []
	var boat: bool = record.route in ["boat", "search"]
	var mother := "His mother described a boat sewn on a blue shirt." if boat else "His mother asked us to call out Bittu."
	match record.get("source"):
		"train":
			return [mother, "At the desk I had only her words."]
		"bench":
			return [mother, "I saw a boat on a shirt on the bench." if boat else "I saw a shirt on the bench. Whose?"]
		"jars":
			return [mother, "At the jars a woman said a boy called Bittu was with her brother."]
	return []


## Her question belongs to the recording, never to the clerk’s original entry.
static func register_question(record: Dictionary) -> String:
	if register_notes(record).is_empty():
		return ""
	var boat: bool = record.route in ["boat", "search"]
	match record.source:
		"bench":
			return "Did his mother recognise the stitching?" if boat else "Was that Bittu’s shirt on the bench?"
		"jars":
			return "Did the boy by the jars have a boat on his shirt?" if boat else "Was it the same Bittu?"
	return "Did anyone see a boy with a boat on his pocket?" if boat else "Did Bittu hear his mother calling?"


static func page(record: Dictionary, step: String) -> Array:
	if step in ["proof", "prints"] or ALBUM.has(step):
		return _prints(record, step)
	var source: Dictionary = record if railway(record) or not Postcard.valid(record.get("postcard")) else record.postcard
	var watched: bool = railway(record) and record.get("family") == "alone" and record.get("watched_both_ends") == true
	var tea: bool = Words.CROSSING.has(record.get("route")) and record.get("tea") in ["saw", "shared"]
	if tea:
		match step:
			"cup":
				var reply := "“I held my breath. It moved again.”"
				if record.tea == "shared":
					reply = "“Father told me he thought the lampman was still there, blowing on it.”"
				return ["The lampman’s cup", "“There was a charpai at the shelter. I remember the skin moving on a cup of tea.”\n\n“Were you blowing on it?”\n\n" + reply, [["Let her record the cup", "cup_take"], ["Keep it between us", "cup_private"]]]
			"cup_take":
				return ["Take two", "“On the morning of the thirteenth, the lampman left a cup of tea.”\n\nShe stops. “Did you see him leave it?”\n\n“Start with the cup.”\n\n“On the morning of the thirteenth there was a cup of tea on a charpai.”", [["Return to the ticket", "ticket_words"], ["Read the July list", "july_list"]]]
			"cup_private":
				return ["Off the tape", "She switches off the recorder.\n\n“Can we stay on a bit? I’ve got a cup here too.”\n\nWe wait for hers to cool.", [["Return to the ticket", "ticket_words"], ["Go back to her first line", "detail"]]]
	if watched:
		match step:
			"trunk":
				var memory := "A woman offered me a seat on her trunk."
				match record.get("trunk_place"):
					"sit": memory = "I sat on a woman’s trunk. I remember the quilt under me."
					"stand": memory = "I stayed on my feet. A woman kept a place for me on her trunk."
				var watch := "We watched opposite ends of the platform." if record.get("other_door") == true else "She kept watch for my family."
				return ["The passenger list", "“You said you got down alone.”\n\n“I did. " + memory + " " + watch + "”\n\n“Did she have a name?”", [["Tell her the words you remember", "we_go"], ["Leave a line for her name", "blank_name"]]]
			"we_go":
				return ["On the recording", "“She asked, ‘Where shall we go when we get down?’”\n\nMy granddaughter plays it back twice.\n\n“She said we.”", [["Hear the new beginning", "detail"]]]
			"blank_name":
				var note := "she watched the other end" if record.get("other_door") == true else "she kept a place for you"
				return ["In the margin", "I hear the pencil scratching.\n\n“Don’t make up a name for her.”\n\n“I didn’t. I wrote that " + note + ".”", [["Hear the new beginning", "detail"]]]
	var feet: bool = railway(record) and record.get("family") in ["four", "five"] and record.get("platform_feet") == true
	if feet:
		match step:
			"hall":
				return ["Two pairs", "“Back in Lahore we hid from my grandfather. He found us by our feet.”\n\n“Did you get better at hiding?”\n\n“At Amritsar station your great-aunt made me leave my feet sticking out.”", [["Tell her why", "find_us"], ["Let her work it out", "curtain"]]]
			"find_us":
				return ["On the platform", "“Then we’re easy to find. That’s what she said.”\n\nThere’s a scuffle in the hall. Her brother wants the phone.\n\n“Can you count to ten in Punjabi? Slowly?”", [["Start counting", "count_hall"]]]
			"curtain":
				return ["In the hall", "“Wait. My brother does that.”\n\nShe lowers her voice. “He sticks one sock out from under the curtain if I take too long.”", [["Ask her to go and look", "count_hall"]]]
			"count_hall":
				return ["Brampton", "“Ikk. Do. Tinn…”\n\n“Is that a foot I see?”\n\nFrom behind the curtain, very softly, “No.”", [["Let him hide a little longer", "together"]]]
	var middle: Variant = source.get("middle")
	if middle in ["sister", "grandfather"]:
		match step:
			"patch":
				var line := "Your great-aunt went in the middle to hold both our hands." if middle == "sister" else "My grandfather had the middle one. My sister said his feet would stick out."
				if source.get("finger") == "thumb":
					line += " In Amritsar she made my thumb kiss each finger goodnight."
				elif source.get("finger") == "little":
					line += " In Amritsar we hooked our little fingers. I can still feel her nail."
				return ["Five red stitches", "“Draw our blue cloth. Five stitches, one each. %s”\n\n“My brother wants to know where we go.”" % line, [["One at each end", "ends"], ["Start another row", "row"]]]
			"ends":
				return ["At the edges", "“We’re off the patch.”\n\n“Yes. You’re the ones holding it on.”\n\nShe asks him to hold the page still while she colours in the blue.", [["Hang up", "end"]]]
			"row":
				return ["The second row", "“He put us right under the middle one. There’s a lot of room left.”\n\n“Good.”\n\n“Can I ring you tomorrow? I don’t know all their names.”", [["Hang up", "end"]]]
	var left := Doings.left_home(record.get("packed"), record.get("keepsake", ""))
	if not left.is_empty() and step != "ring":
		var kitchen := _kitchen_page(left, step)
		if not kitchen.is_empty():
			return kitchen
	var memory: Array = MEMORIES.get(record.get("register"), [])
	if Words.LANE_GAME.has(record.get("lane_game")) and record.get("register") in ["home", "lane"]:
		memory = memory.duplicate()
		memory[1] = "My mother drew it. Two houses, ours and the one across the lane. I showed the clerk both doors." if record.register == "home" else "My mother drew our lane in Lahore. The clerk put my aunt’s address beside it. You could get from one to the other with a finger."
	var note: Dictionary = record.postcard if Postcard.valid(record.get("postcard")) else {}
	if not note.is_empty() and not railway(record):
		var night: Array = NIGHT_SOUNDS[note.night]
		match step:
			"us":
				return ["The first word", "“Me and Mum. She says it when we get in from school.”\n\n“Who does she say it to?”\n\n“Usually nobody. Just the empty house. Where were you that Thursday night?”", [["Tell her about the night", "first_night"], ["Ask her to try it now", "together"]]]
			"first_night":
				return ["Thursday in Lahore", "“%s”\n\n“Hang on. I can make that sound here. Tell me what to do.”" % Postcard.NIGHT[note.night], [[night[0], "echo"], ["Stay with the words", "together"]]]
			"echo":
				return ["Her kitchen in Brampton", "%s\n\n%s" % [night[1], night[2]], [["Ask her to try the sentence", "together"], ["Hear it again", "echo"]]]
	if step == "choose":
		return ["A call from Canada", "Choose the ending to revisit with your granddaughter.", options(record)]
	if Words.HOUSE_SEARCH.has(record.get("pair")):
		var account: Array = Words.HOUSE_SEARCH[record.pair]
		match step:
			"pair":
				return ["Brampton   ·   2021   ·   Fiction", "“Two big spoons for your parents, two little ones for you and your sister. Which ones go on the train?”", [["Move Mother and my sister", "two_aboard"]]]
			"two_aboard":
				return ["Lahore   ·   13 August 1947", "“Father and I stayed in Lahore. We crossed in September.”\n“Did he know where to find them?”\n“He knew the town.”", [["Tell her about the house", "tree"], ["Let her count the months", "months"]]]
			"tree":
				return ["My aunt’s house", account[0], [["Follow the search", "months"]]]
			"months":
				return [account[1], account[2] + "\n“Can I move you and your dad now?”", [["Bring us to their side", "across"], ["Leave the spoons for a moment", "pause_pair"]]]
			"pause_pair":
				return ["The waiting", "She lays her finger across the fold.\n“I keep thinking about your sister. How many times did she get up to answer the door?”", [["Bring us to their side", "across"]]]
			"across":
				return ["Amritsar", "She slides us across. I hear two small clinks.\n“Your brother’s home.”\n“How did you know?”\n“He always knocks twice.”", [["Hang up", "end"]]]
	if Words.RETURN.has(record.get("reunion")):
		match step:
			"spoons":
				return ["Brampton   ·   2021   ·   Fiction", "“I’ve got four spoons. Two big ones for your mum and dad, two little ones for you and your sister. This fold is the edge of the platform.”", [["Show her who got aboard", "count_train"]]]
			"count_train":
				return ["Lahore   ·   13 August 1947", "“Why didn’t they count before they went?”\n\n“Father thought I was with Mother. She thought I was with him.”\n\n“Which one came back?”", [["Bring Father back on foot", "walk_back"], ["Set the spoons out again", "spoons"]]]
			"walk_back":
				return ["The first halt", "%s\n“Can I put you all back together?”" % Words.RETURN[record.reunion], [["Let her move the spoons", "count_again"], ["Leave them where they were", "keep_places"]]]
			"count_again":
				return ["At her kitchen table", "“One, two, three, four.”\n\nShe counts again. This time she says our names.", [["Hang up", "end"]]]
			"keep_places":
				return ["Across the fold", "“Mum wants to set the table.”\n\n“Go on, then.”\n\n“I’ll get the other spoons.”", [["Hang up", "end"]]]
	if step == "envelope":
		return ["Brampton   ·   2021   ·   Fiction", "“Mum sent me a picture of your card. Can I read it at school?”", [["Ask what she thinks it says", "reading"], ["Tell her where you wrote it", "night"]]]
	var read := ["Ask her to read the card", "reading"]
	var remembered := Postcard.MISSED.has(note.get("missed"))
	if step == "night":
		var replies := [read]
		if remembered:
			replies.append(["Go back to Wednesday’s train", "clock"])
		return ["The night of 14 August", "“%s”" % Postcard.NIGHT[note.night], replies]
	if remembered:
		match step:
			"clock":
				return ["Wednesday, 13 August", "“I’ve got my brother’s paper clock. Where do I put the hands?”\n\n“Start with the time Father was given. Nine twenty.”", [["Turn it back forty minutes", "departure"], read]]
			"departure":
				return ["The train to Amritsar", "“Eight forty. That’s when it left. The time had changed.”\n\n“Did you know?”", [["Tell her what you remember", "minutes"], ["Keep that between you and Father", "private_clock"]]]
			"minutes":
				var answers := [read]
				if note.get("stepped_off") == true:
					answers.push_front(["Tell her you were on it", "knees"])
				elif note.missed == "late":
					answers.append(["Give us four more minutes", "four_minutes"])
				return ["What we knew", Postcard.MISSED[note.missed], answers]
			"knees":
				if note.get("stepped_off") == true:
					return ["The platform", "“But you said you missed it.”\n\n“We did. I was on it for a little while. Then I jumped down.”\n\n“Did you hurt yourself?”", [["Tell her about the next morning", "laces"], read]]
			"laces":
				if note.get("stepped_off") == true:
					return ["Thursday, 14 August", "“My mother tied my shoes. I was eleven.”\n\n“Both of them?”\n\n“Both. She made a double knot on the second one. I could stand up all right. I couldn’t bend my knees.”", [["Go back to the clock", "clock"], read]]
			"four_minutes", "hold_hand", "take_bundle":
				if note.missed == "late":
					if step == "four_minutes":
						return ["Eight thirty-six", "“There. You’ve got four minutes.”\n\n“Where are we?”\n\n“Outside the station. Your sister’s shoe has come off.”", [["Take your sister’s hand", "hold_hand"], ["Take Father’s bundle", "take_bundle"]]]
					if step == "hold_hand":
						return ["On her paper clock", "“I’d take her hand and run.”\n\n“With one shoe?”\n\n“She’d have made me stop.”\n\n“For the shoe?”\n\n“To take the other one off.”", [read]]
					return ["On her paper clock", "“I’d take Father’s bundle so he could tie her shoe.”\n\n“Could you lift it?”\n\n“Just off the ground.”\n\n“Did you make it?”\n\n“He’s still doing the laces.”", [read]]
			"private_clock":
				return ["The paper clock", "“Leave the hands there a minute, will you?”\n\nI hear her tell her brother he can have it back when we’re done.", [read]]
	if step == "reading":
		return ["Three lines", "“I thought if you wrote it down, you must have seen it.”", [["Tell her how you knew", "witness"], ["Tell her what happened next", "aunt"], ["Look at the date", "date"]]]
	if step == "date":
		var question: String = {
			"": "“There’s no date. Shall I put the fourteenth? That’s the night you told me about.”",
			"thursday": "“It says Thursday, the fourteenth. Is that when you wrote it?”",
			"before": "“Before Thursday. Does that mean you wrote it on Wednesday?”",
			"today": "“Sunday, the seventeenth. I thought you said it happened on Thursday.”",
		}[note.when]
		return ["The third line", question, [["Explain what changed on Sunday", "boundary"], ["Leave the card as it is", "aunt"]]]
	# The photo shows the message. The second side is a recollection.
	if note.get("address") in ["known", "told"]:
		if step == "boundary":
			return ["17 August 1947", "“That Sunday they made the Punjab boundary public. Lahore was in Pakistan. Amritsar was in India.”\n\n“Did you put a country under her address?”\n\n“Get a pencil. I’ll tell you what I wrote.”", [["Copy the address from memory", "address_copy"], ["Tell her what happened next", "aunt"], ["Talk about the second line", "witness"]]]
		if step == "address_copy":
			var first := "“I knew the lane and the door. I’d tied them in my handkerchief.”" if note.address == "known" else "“Mother had to say the address twice. Once for me and once for the pencil.”"
			return ["From memory", first + "\n\n“Was that last line always there?”", [["Tell her what Mother said", "last_line"], ["Read the message again", "reading"]]]
		if step == "last_line":
			return ["Under Amritsar", "“Mother said it was the first time she’d put India on a letter to her sister.”\n\n“I’ll write that underneath.”\n\n“Put her name beside it. Those were her words.”", [["Tell her what happened next", "aunt"], ["Read the message again", "reading"]]]
	if step == "boundary":
		return ["17 August 1947", "“That Sunday they made the Punjab boundary public. Lahore was in Pakistan. Amritsar was in India. I wrote the card that day.”\n\n“Did you have to put a different country under her address?”\n\n“I can’t remember. I wish you could turn the picture over.”", [["Tell her what happened next", "aunt"], ["Talk about the second line", "witness"]]]
	if step == "witness":
		return ["The second line", Postcard.correction(note), [["Ask her to add a note", "draft"], ["Keep the conversation private", "unrecorded"]]]
	if step == "aunt":
		return ["On the other side", "“%s”" % Postcard.consequence(note), [["Talk about the second line", "witness"], ["Keep the conversation private", "unrecorded"]]]
	if step == "draft":
		return ["For school?   ·   Draft", "“%s”" % Postcard.caption(note), [["Let her read it at school", "annotation"], ["Keep the conversation private", "unrecorded"]]]
	if step in ["annotation", "unrecorded"]:
		var line := "I’ll read it just like that. Can I ask you something just for me?" if step == "annotation" else "I’ve put the card away. Can I ask you something just for me?"
		return ["In the margin" if step == "annotation" else "After school", "“%s”\n\n“When Mum says ghar, how do you know which home she means?”" % line, [["Show her how to write ghar", "write"], ["Ask where her shoes are", "shoes"]]]
	match step:
		"ring":
			var choices := [["Tell her what you remember", "detail"], ["Ask who else is on the train", "family"]]
			if HALT.has(record.get("route")):
				choices.append(["Go back to the carriage door", "halt"])
			if not left.is_empty():
				choices.append(["Remember what stayed in Lahore", "unpacked"])
			return ["Brampton to Amritsar   ·   2021   ·   Fiction", "“Can you hear me? I have to make a recording for school. I wrote the beginning. Tell me if I got it right.”\n\n“%s”" % memory[0], choices]
		"halt":
			var account: String = HALT[record.route][0]
			if record.route == "boat" and record.get("trunk_place") == "stand":
				account = "We lifted the bolt. The crowd pushed me away from the window. She said to look for a little boat on a blue shirt."
			return ["Between stations", "“Listen. I made a train.”\n\nA teaspoon on two mugs. Then a knock.\n\n“Wait. The train had stopped when she knocked. %s”" % account, [["Ask her to tell it back", "retell"], ["Keep the stop off the tape", "silence"]]]
		"retell":
			return ["In her own words", "“%s”\n\n“Is that how you’d say it?”\n\n“No. Let me hear you say it again.”" % HALT[record.route][1], [["Go back to her first line", "detail"], ["Check the date on her map", "train_date"]]]
		"silence":
			return ["Room tone", "“How long should I leave it quiet?”\n\nWe sit on the phone. In her kitchen somebody opens a drawer and drops in the spoons.\n\n“That long.”", [["Go back to her first line", "detail"], ["Check the date on her map", "train_date"]]]
		"train_date":
			return ["The map for school", "“I drew the border first. Then I drew your train.”\n\n“Read me those dates again.”\n\nThere’s a squeak as she rubs out the line. “But what did you know on the thirteenth?”", [["Read the July list with her", "july_list"], ["Tell her what the ticket said", "ticket_words"]]]
		"july_list":
			return ["A word in the heading", "“Provisionally. Does that mean it could still change?”\n\n“Find Gurdaspur. Put your finger on it. Now turn to Sunday’s map.”", [["Follow the Ravi on Sunday", "ravi"], ["Go back to the ticket", "ticket_words"]]]
		"ravi":
			return ["Two banks of the Ravi", "“Hold the page flat,” she tells her brother. “One district in July. Two countries on Sunday. I need both hands.”", [["Record what changed", "map_take"], ["Record what the child knew", "ticket_words"], ["Compare with July", "july_list"]]]
		"ticket_words":
			var answers := [["Hear her first line again", "detail"], ["Look at the July list", "july_list"]]
			if tea:
				answers.push_front(["Tell her about the tea", "cup"])
			return ["The journey first", "“Lahore to Amritsar. That’s what the ticket said.”\n\nShe starts the recording again. “On Wednesday my grandparent knew the name of the next city. On Sunday the Punjab boundary was made public.”", answers]
		"map_take":
			return ["The map first", "“On 17 August 1947 people learned where the line ran through Punjab. My grandparent had taken the train four days earlier.”\n\n“Leave those four days in.”", [["Hear her first line again", "detail"], ["Try the journey first", "ticket_words"]]]
		"family":
			var line: String = FAMILY[record.family]
			if record.family in ["five", "four"] and record.get("apart") == true:
				line += " Your great-aunt was in another carriage."
			var replies := [["Go back to her first line", "detail"]]
			if watched:
				replies.push_front(["Tell her about the woman with the trunk", "trunk"])
			if Words.UNWRAP.has(record.get("keepsake")):
				replies.push_front(["Tell her about " + Text.THINGS[record.keepsake][0], "object"])
			elif Doings.father_memory(record) != "":
				replies.push_front(["Tell her about Father’s hands", "cuff"])
			if Words.NEWS.has(record.get("news")):
				replies.append(["Ask about Grandfather", "news"])
			if Words.STITCH.has(record.get("stitch")):
				replies.append(["Tell her who was going to Lahore", "strip"])
			if Words.LANE_GAME.has(record.get("lane_game")):
				replies.append(["Help her draw the lane", "drawing"])
			if replies.size() > 4:
				return ["The passenger list", "“%s”" % line, replies]
			return ["The passenger list", "“I only put you in it. I thought it was supposed to be about one person.”\n\n“%s”" % line, replies]
		"news":
			var ask := "“Was he on the next train?”" if record.news == "road" else "“Did he ever write back?”"
			return ["The fifth passenger", "%s\n\n“%s”\n\n“I’ve drawn him on the platform. Where should I put him?”" % [ask, Words.NEWS[record.news]], [["Tell her what you know", "place"], ["Leave room for him", "space"]]]
		"place":
			var location := "“On the road. Near enough to hear the whistle.”"
			if record.news == "returned":
				location = "“I can show you our house. I can’t tell you if he was still there.”"
			elif record.news != "road":
				location = "“Across the lane. In the house opposite ours. That’s where she said he was.”"
			return ["The edge of the page", location + "\n\n“Wait. I need another sheet for Lahore.”\n\nI hear her tear a strip of tape with her teeth.", [["Go back to her first line", "detail"]]]
		"space":
			return ["A space on the page", "“Leave a space beside me.”\n\n“How much?”\n\n“He used to sit with one leg straight out. Give him a bit extra.”", [["Go back to her first line", "detail"]]]
		"drawing":
			return ["The way back", "“Draw two doors opposite each other. Leave a gap in the wall for the tree.”\n\n“Is this how you did it?”\n\n“%s”" % Words.LANE_GAME[record.lane_game], [["Ask where she would go", "her_lane"], ["Go back to her first line", "detail"]]]
		"her_lane":
			return ["Across the lane", "“I’d go across first.”\n\n“Why?”\n\n“To see if anybody’s still there.”\n\nI hear her turn the pencil round. “I’ll rub out the bit where I shut the door.”", [["Go back to her first line", "detail"]]]
		"her_morning":
			return ["Before breakfast", "“She asked what woke me up in Lahore. %s”\n\n“Can I try?”" % Words.WAKE_SOUND[record.wake_sound][2], [["Listen to her try", "her_try"], ["Go back to the map", "other_way"]]]
		"her_try":
			var heard := "Two taps on a mug. Between them I hear her brother whisper, “Now?”" if record.wake_sound == "bell" else "A long pause. Then, from upstairs, “Did you hear me?”"
			return ["In Brampton", heard, [["Listen again", "her_try"], ["Go back to the map", "other_way"]]]
		"strip":
			var routes := [["Help her draw the other journey", "other_way"], ["Go back to her first line", "detail"]]
			if Words.WAKE_SOUND.has(record.get("wake_sound")):
				routes.insert(1, ["Tell her what the girl asked", "her_morning"])
			return ["The kitchen door", "“A tailor and his little girl. They were leaving Amritsar. He’d sewn the marks from their door onto a strip of cloth. %s”\n\n“Did they get to Lahore?”\n\n“I never found out.”" % Words.STITCH[record.stitch][1], routes]
		"other_way":
			return ["Her school map", "“The blue line is your train. I was going to draw hers underneath.”\n\n“Her uncle was looking for a cart.”\n\n“Oh. What do I put there?”", [["Keep her question", "cart_question"], ["Use the girl’s own words", "cart_words"]]]
		"cart_question":
			return ["The last sound on the tape", "“Did she get to Lahore?”\n\nHer brother whispers, “You forgot the answer.”\n\nShe leaves his voice in.", [["Try the other ending", "cart_words"], ["Go back to her first line", "detail"]]]
		"cart_words":
			var quote: String = Words.DAUGHTER[record.stitch]
			return ["At the microphone", "“She said, ‘%s’”\n\nMy granddaughter says it back. Then she starts again. “A girl in Amritsar told my grandparent…”" % quote, [["Try the other ending", "cart_question"], ["Go back to her first line", "detail"]]]
		"object":
			var options := [["Go back to her first line", "detail"]]
			if Doings.father_memory(record) != "":
				options.push_front(["Tell her about Father’s hands", "cuff"])
			return ["Sunday’s bundle", "“Did you keep it?”\n\n“%s”" % Words.UNWRAP[record.keepsake][3], options]
		"cuff":
			if Doings.father_memory(record) == "knock":
				return ["Four taps", "“I knew his bundle by the five stitches. He wanted to know how he’d find me.”\n\n“Did you teach him the knock?”\n\n“He nearly came in too soon.”", [["Try it with her", "pass_knock"], ["Go back to the passengers", "family"]]]
			return ["Two fingers", "“In Amritsar I asked my father to hold my sleeve. Just here, where you turn the cuff back.”\n\n“That’s what you did at the airport. I was trying to get my suitcase off the belt.”", [["Ask what she remembers", "airport"], ["Go back to the passengers", "family"]]]
		"pass_knock":
			return ["Across the kitchen", "“Your turn.”\n\n“Wait. I’m putting you on speaker so my brother can hear.”", [["Let him try alone", "little_hands"], ["Play it again", "pass_knock"]]]
		"little_hands":
			return ["His turn", "Three taps. A long silence. I draw breath to help him.\n\nThere’s the fourth.\n\n“See? You nearly came in too soon.”", [["Go back to the passengers", "family"]]]
		"airport":
			return ["Arrivals", "“You said, ‘A little looser. I need that hand.’”\n\n“No, that’s what I said to my father.”\n\n“I know what I said. I was there.”", [["Let her tell it her way", "her_cuff"], ["Ask her to keep both voices", "two_cuffs"]]]
		"her_cuff":
			return ["Her first line", "She starts again.\n\n“At Pearson you held on to my sleeve. I was eleven. Our suitcase had gone round twice.”", [["Go back to the passengers", "family"]]]
		"two_cuffs":
			return ["Two arrivals", "“You say Amritsar. I’ll say Toronto.”\n\nWe speak the next line together. She plays it back and I can’t tell where my voice ends.", [["Go back to the passengers", "family"]]]
		"blank_page":
			return ["Her notebook   ·   Amritsar", "“What did he put on the other side?”\n\n“When I left, nothing.”", [["Let her leave it empty", "empty_line"], ["Give her a question", "pencil_line"]]]
		"empty_line":
			return ["Room for an answer", "The pencil rolls off the table. Neither of us says anything till it stops.\n\n“I’ll keep that bit.”", [["Hear her second take", "take_empty"], ["Try the page again", "blank_page"]]]
		"pencil_line":
			return ["In pencil", "“%s”\n\nI hear her read it twice. The second time she leaves a little longer at the end." % register_question(record), [["Hear her second take", "take_pencil"], ["Try the page again", "blank_page"]]]
		"detail":
			var replies := [["Ask about the disappearance", "photo"], ["Stay with the station", "station"]]
			if not register_notes(record).is_empty():
				replies.append(["Rebuild the clerk’s page", "blank_page"])
			return ["The first take", "“%s”\n\nThere’s a scrape. She’s rubbing something out.\n\n“Can I ask about a name? Mum keeps a photo in her passport. She says he went missing.”" % memory[1], replies]
		"photo":
			return ["Amritsar   ·   1992", "“It says Gurdeep Singh. Is he the one who went to Canada first?”\n\n“No, put your pencil down a minute. He lived upstairs. The police took him away. His mother went to ask for him and they said they never had him.”", [["Tell her about his mother", "mother"], ["Ask her to stop recording", "private"]]]
		"mother":
			return ["The upstairs room", "“She used to come down to use our phone. She’d get through to somebody and forget the date. So she wrote it on the wall above the phone. We painted round it twice.”\n\n“Do you want me to leave that in?”", [["Keep it in the family", "private"], ["Ask his family first", "permission"]]]
		"permission":
			return ["A number in the margin", "“His sister lives in Ludhiana. I’ll ring her tomorrow.”\n\n“Okay. I’ll leave a space.”", [["Hear the new beginning", "station"], ["Look at the space she left", "margin"]]]
		"margin":
			return ["Her exercise book", "“I put a line where his name goes.”\n\n“Who’s the line for?”\n\n“His sister. What if she wants me to write something different?”", [["Use the published report for school", "public_note"], ["Leave a question for his sister", "private_note"]]]
		"public_note":
			return ["For school", "“In Punjab, families went to the police to ask where their relatives were. Police denied holding people they had taken away.”\n\n“Where did you find that?”\n\n“Ensaaf and Human Rights Watch. I left our neighbour’s name out.”", [["Hear the new beginning", "station"], ["Try the other page", "margin"]]]
		"private_note":
			return ["Inside the back cover", "“What would you like me to remember about your brother?”\n\n“Leave room for her answer.”\n\nShe turns a page. Then another. “She can have the whole book.”", [["Hear the new beginning", "station"], ["Try the other page", "margin"]]]
		"private":
			return ["Off the record", "A click. I can hear her little brother trying to get in.\n\n“Just us now. You can keep talking.”\n\nFor a while neither of us does.", [["Hear the new beginning", "station"], ["Look through the family album", "album"]]]
		"dates":
			return ["Her notes for school", "“In June the army attacked the Golden Temple complex in Amritsar, where Sikh militants had taken up positions. In November mobs attacked Sikhs in Delhi and other cities.”\n\n“Where will you check that?”\n\n“I’ll put the report beside it. The pictures stay in the album.”", [["Read the report reference", "source"], ["Hear the new beginning", "station"]]]
		"source":
			return ["Ensaaf and Human Rights Watch   ·   2007", "Protecting the Killers, printed pages 10–11. See HISTORY.txt for the report.\n\nThe photographs and family memories in this conversation are fictional. The report documents the historical events.", [["Hear the new beginning", "station"]]]
		"station", "take_empty", "take_pencil":
			var second: String = memory[2]
			if step == "take_empty":
				second = "This is how long we waited on the phone. We still don’t know what happened to the boy."
			elif step == "take_pencil":
				second = "%s That’s my question. The clerk left that line empty." % register_question(record)
			return ["The second take", "“%s”\n\n“Now I need the word for home. Mum says ghar. But she says that about here too.”" % second, [["Ask where her shoes are", "shoes"], ["Ask where she was born", "born"], ["Show her how to write ghar", "write"]]]
		"write":
			return ["Ghar   ·   Home", "“Which side of the page do I start on?”", [["Start from the left", "left"], ["Start from the right", "right"], ["Find two old envelopes", "letters"]]]
		"letters":
			return ["The address book   ·   Fiction", "“Look inside the back cover.”\n\n“Two envelopes. Same handwriting. One’s got a little wheel in the corner.”\n\n“My cousin drew that. He mended bicycles.”", [["Read the one with the wheel", "older"], ["Read the newer one", "newer"]]]
		"older", "newer":
			var other := "newer" if step == "older" else "older"
			return ["The return address", "“He used to send me a pressed flower. Feel along the fold.”\n\n“There’s a stem.”", [["Lay the other one beside it", "compare_" + other]]]
		"compare_older", "compare_newer":
			return ["Two return addresses", "“Which bit do I copy into the book?”", [["Keep both dates", "dates_kept"], ["Use the newer address", "latest"]]]
		"dates_kept":
			return ["A line for each year", "“I’ve put them one under the other. Did he move?”\n\n“No. That neem tree outside his door grew right through the spokes of an old wheel.”", [["Ask why the state changed", "karnal"]]]
		"latest":
			return ["A new address", "“I’ve rubbed out Punjab.”\n\n“Put the old envelope back in the book, then. He lived in Punjab too.”\n\n“At the same house?”", [["Ask why the state changed", "karnal"]]]
		"karnal":
			return ["1 November 1966", "“People had campaigned for a Punjabi-speaking state. India redrew Punjab’s boundaries. Karnal became part of the new state of Haryana.”\n\n“Did he still write to you in Punjabi?”\n\n“Every month.”", [["Go back to the word ghar", "write"]]]
		"left":
			return ["Ghar   ·   Home", "“That’s how Mum writes it. What goes on the other line?”", [["Write from the right", "both"]]]
		"right":
			return ["Ghar   ·   Home", "“That’s how my friend in Lahore writes it. What goes on the other line?”", [["Write from the left", "both"]]]
		"both":
			return ["We’re home", "“Can you find ghar on both lines?”", [["Point to ‘home’", "find_home"], ["Ask where she was born", "born"]]]
		"find_home":
			return ["Ghar   ·   Home", "“There. Now where’s the word for ‘we’?”", [["Point to ‘we’", "find_we"], ["Ask where her shoes are", "shoes"]]]
		"find_we":
			return ["Asī̃   ·   We", "“I know who I meant when I wrote that.”", [["Ask who she meant", "us"], ["Ask where her shoes are", "shoes"]]]
		"us":
			return ["The first word", "“Me and Mum. She says it when we get in from school.”\n\n“Who does she say it to?”\n\n“Usually nobody. Just the empty house.”\n\nThere’s a rustle of paper. “Did you say it the first night away from Lahore?”", [["Tell her about the first night", "first_night"], ["Ask her to try it now", "together"]]]
		"first_night":
			return ["A place to sleep", "“I remember taking my shoes off and putting them under my head.”\n\n“For a pillow?”\n\n“So I’d know where they were if we had to go again.”\n\nI hear her pencil roll across the table.", [["Ask her to try it now", "together"], ["Ask where her shoes are", "shoes"]]]
		"together":
			return ["Brampton   ·   Amritsar", "“Asī̃ ghar ā gae ā̃.”\n\nI say it back. Her little brother calls from the hall.\n\n“Who’s there?”\n\nShe carries the phone to the front door. “Here. You tell him.”", [["Answer in Punjabi", "answer"], ["Let her answer", "her_answer"]]]
		"answer":
			return ["At the door", "“Asī̃ ghar ā gae ā̃. We’re home.”\n\nHe takes the phone from her. “How long are you staying?”", [["Hang up", "end"]]]
		"her_answer":
			return ["At the door", "“Asī̃ ghar ā gae ā̃.”\n\nHe tries to say it with her and comes in a word late. She starts again. This time she waits for him.", [["Hang up", "end"]]]
		"knock":
			return ["The spaces between", "“Wait. Let me get a cup. Your great-aunt and I used to do this at breakfast.”\n\n“Let me try it on the door. Don’t help.”", [["Play it again", "knock"]]]
		"shoes":
			var options := [["Hang up", "end"]]
			if middle in ["sister", "grandfather"]:
				options = [["Ask her to draw the blue cloth", "patch"]]
			if feet:
				options.push_front(["Tell her about our feet", "hall"])
			return ["Ghar", "“By the front door. Why?”\n\n“Go and put them on. Now knock.”\n\nI hear her brother shout through the door in Punjabi. She answers him so fast I miss half of it.", options]
		_:
			return ["Ghar", "“Brampton. You know that. You were here.”\n\n“I was. And when your mother brought you back from the hospital I rang your great-aunt in Amritsar. I told her we’d got home.”", [["Hang up", "end"]]]


const KITCHEN := {
	"key": ["My grandfather", "I tried our front door. Can you hear the hinge?", "door", "Did anybody find the key in the door?"],
	"seeds": ["My grandfather", "I dropped an apple pip in an empty cup. Wait, I’ll do it closer.", "cup_tap", "How tall was the tree by then?"],
	"pot": ["My mother", "I tapped a spoon on Mum’s pot. She knew which pot from upstairs.", "spoon", "Did she cup her hands like this?"],
	"blanket": ["My mother", "My brother pulled the quilt up over both our heads. You can hear him breathing.", "cloth", "Who got the edge of the blanket on cold nights?"],
	"papers": ["My father", "I tried writing our address with my eyes shut. I ran off the page.", "stroke", "Could he remember a whole letter?"],
	"doll": ["My sister", "I pulled out the little chair next to me. That’s where I’d have put her.", "chair", "Did she whisper it or say it out loud?"],
}


static func _kitchen_page(left: Array[String], step: String) -> Array:
	if step == "unpacked":
		var objects := []
		for id in left:
			objects.append(["Ask about " + Text.THINGS[id][0], "left_" + id])
		objects.append(["Go back to the train", "ring"])
		return ["Sunday in Lahore", "“Three things in the bundle. I’ve got those.”\n\n“Turn the page over. There were three more.”", objects]
	var item := step.get_slice("_", 1)
	if not item in left:
		return []
	var row: Array = KITCHEN[item]
	var again := [["Turn the page over", "unpacked"], ["Go back to the train", "ring"]]
	match step.get_slice("_", 0):
		"left":
			return [Text.THINGS[item][0].capitalize(), "“%s said, ‘%s’”\n\n“Can I put that in?”" % [row[0], Text.LEFT_BEHIND[item][1]], [["Let her make the sound", "sound_" + item], ["Ask her to record a question", "ask_" + item]]]
		"sound":
			return ["Brampton   ·   Her kitchen", "“%s”\n\n“Tell them where you made that sound.”\n\n“Here. In our kitchen. Today.”" % row[1], again]
		"ask":
			return ["At the microphone", "“%s”\n\nShe waits. I can hear her brother counting under his breath.\n\n“Are you waiting for me?”\n\n“No. I’m leaving you room.”" % row[3], again]
	return []


# Draft Punjabi for the photographed message and the remembered address.
const CARD_TALK := {
	"boundary_unknown": [
		"“ਉਸ ਐਤਵਾਰ ਪੰਜਾਬ ਦੀ ਹੱਦ ਦਾ ਐਲਾਨ ਹੋਇਆ। ਲਾਹੌਰ ਪਾਕਿਸਤਾਨ ’ਚ ਸੀ। ਅੰਮ੍ਰਿਤਸਰ ਹਿੰਦੁਸਤਾਨ ’ਚ। ਮੈਂ ਉਸੇ ਦਿਨ ਕਾਰਡ ਲਿਖਿਆ ਸੀ।”\n“ਪਤੇ ਹੇਠਾਂ ਹੋਰ ਦੇਸ਼ ਲਿਖਣਾ ਪਿਆ?”\n“ਯਾਦ ਨਹੀਂ। ਕਾਸ਼ ਤੂੰ ਫ਼ੋਟੋ ਪਲਟ ਕੇ ਵੇਖ ਸਕਦੀ।”",
		"“اُس ایتوار پنجاب دی حد دا اعلان ہویا۔ لاہور پاکستان وچ سی۔ امرتسر ہندوستان وچ۔ میں اوسے دن کارڈ لکھیا سی۔”\n“پتے ہیٹھاں ہور دیش لکھنا پیا؟”\n“یاد نئیں۔ کاش تُوں فوٹو پلٹ کے ویکھ سکدی۔”",
		"“Us aitvaar Punjab di hadd da ailaan hoia. Lahore Pakistan ’ch si. Amritsar Hindustan ’ch. Main ose din card likhia si.”\n“Pate hethaan hor desh likhna pia?”\n“Yaad nahin. Kaash tu photo palat ke vekh sakdi.”"],
	"envelope": [
		"“ਮੰਮੀ ਨੇ ਤੁਹਾਡੇ ਕਾਰਡ ਦੀ ਫ਼ੋਟੋ ਭੇਜੀ ਏ। ਸਕੂਲੇ ਪੜ੍ਹ ਸੁਣਾਵਾਂ?”",
		"“ممی نے تہاڈے کارڈ دی فوٹو بھیجی اے۔ سکولے پڑھ سناواں؟”",
		"“Mummy ne tuhaade card di photo bheji ae. Schoole parh sunaavaan?”"],
	"reading": [
		"“ਮੈਂ ਸੋਚਿਆ, ਤੁਸੀਂ ਲਿਖਿਆ ਏ ਤਾਂ ਆਪ ਵੇਖਿਆ ਹੋਊ।”",
		"“میں سوچیا، تسیں لکھیا اے تاں آپ ویکھیا ہوؤ۔”",
		"“Main sochia, tusi likhia ae taan aap vekhia hou.”"],
	"date_": [
		"“ਤਾਰੀਖ਼ ਤਾਂ ਹੈ ਨਹੀਂ। ਚੌਦਾਂ ਲਿਖ ਦਿਆਂ? ਤੁਸੀਂ ਉਸੇ ਰਾਤ ਦੀ ਗੱਲ ਦੱਸੀ ਸੀ।”",
		"“تاریخ تاں ہے نئیں۔ چوداں لکھ دیاں؟ تسیں اوسے رات دی گل دسی سی۔”",
		"“Taareekh taan hai nahin. Chaudaan likh diaan? Tusi ose raat di gall dassi si.”"],
	"date_thursday": [
		"“ਵੀਰਵਾਰ, ਚੌਦਾਂ ਤਾਰੀਖ਼। ਤੁਸੀਂ ਓਦੋਂ ਲਿਖਿਆ ਸੀ?”",
		"“ویروار، چوداں تاریخ۔ تسیں اودوں لکھیا سی؟”",
		"“Veervaar, chaudaan taareekh. Tusi odon likhia si?”"],
	"date_before": [
		"“ਵੀਰਵਾਰ ਤੋਂ ਪਹਿਲਾਂ। ਮਤਲਬ ਬੁੱਧਵਾਰ ਨੂੰ ਲਿਖਿਆ ਸੀ?”",
		"“ویروار توں پہلاں۔ مطلب بدھ وار نوں لکھیا سی؟”",
		"“Veervaar ton pehlaan. Matlab buddhvaar nu likhia si?”"],
	"date_today": [
		"“ਐਤਵਾਰ, ਸਤਾਰਾਂ ਤਾਰੀਖ਼। ਮੈਨੂੰ ਲੱਗਿਆ ਤੁਸੀਂ ਕਿਹਾ ਸੀ ਵੀਰਵਾਰ ਨੂੰ ਹੋਇਆ ਸੀ।”",
		"“ایتوار، ستاراں تاریخ۔ مینوں لگیا تسیں کہا سی ویروار نوں ہویا سی۔”",
		"“Aitvaar, sataaraan taareekh. Mainu laggia tusi keha si veervaar nu hoia si.”"],
	"boundary": [
		"“ਉਸ ਐਤਵਾਰ ਪੰਜਾਬ ਦੀ ਹੱਦ ਦਾ ਐਲਾਨ ਹੋਇਆ। ਲਾਹੌਰ ਪਾਕਿਸਤਾਨ ’ਚ ਸੀ। ਅੰਮ੍ਰਿਤਸਰ ਹਿੰਦੁਸਤਾਨ ’ਚ।”\n“ਪਤੇ ਹੇਠਾਂ ਦੇਸ਼ ਦਾ ਨਾਂ ਲਿਖਿਆ ਸੀ?”\n“ਪੈਨਸਿਲ ਲਿਆ। ਦੱਸਾਂ ਕੀ ਲਿਖਿਆ ਸੀ।”",
		"“اُس ایتوار پنجاب دی حد دا اعلان ہویا۔ لاہور پاکستان وچ سی۔ امرتسر ہندوستان وچ۔”\n“پتے ہیٹھاں دیش دا ناں لکھیا سی؟”\n“پینسل لیا۔ دساں کی لکھیا سی۔”",
		"“Us aitvaar Punjab di hadd da ailaan hoia. Lahore Pakistan ’ch si. Amritsar Hindustan ’ch.”\n“Pate hethaan desh da naan likhia si?”\n“Pencil lia. Dassaan ki likhia si.”"],
	"address_copy_known": [
		"“ਗਲੀ ਤੇ ਬੂਹਾ ਯਾਦ ਸੀ। ਦੋਵੇਂ ਰੁਮਾਲ ’ਚ ਬੰਨ੍ਹ ਲਏ ਸਨ।”\n“ਆਖ਼ਰੀ ਸਤਰ ਹਮੇਸ਼ਾ ਹੁੰਦੀ ਸੀ?”",
		"“گلی تے بوہا یاد سی۔ دوویں رومال وچ بنھ لَئے سن۔”\n“آخری سطر ہمیشہ ہوندی سی؟”",
		"“Gali te booha yaad si. Dovein rumaal ’ch bannh lae san.”\n“Aakhri satar hamesha hundi si?”"],
	"address_copy_told": [
		"“ਮਾਂ ਨੇ ਪਤਾ ਦੋ ਵਾਰ ਦੱਸਿਆ। ਇੱਕ ਵਾਰ ਮੇਰੇ ਲਈ, ਇੱਕ ਵਾਰ ਪੈਨਸਿਲ ਲਈ।”\n“ਆਖ਼ਰੀ ਸਤਰ ਹਮੇਸ਼ਾ ਹੁੰਦੀ ਸੀ?”",
		"“ماں نے پتہ دو وار دسیا۔ اک وار میرے لئی، اک وار پینسل لئی۔”\n“آخری سطر ہمیشہ ہوندی سی؟”",
		"“Maan ne pata do vaar dassia. Ikk vaar mere lai, ikk vaar pencil lai.”\n“Aakhri satar hamesha hundi si?”"],
	"last_line": [
		"“ਮਾਂ ਨੇ ਕਿਹਾ, ਪਹਿਲੀ ਵਾਰ ਭੈਣ ਦੀ ਚਿੱਠੀ ’ਤੇ ਹਿੰਦੁਸਤਾਨ ਲਿਖਿਆ ਏ।”\n“ਮੈਂ ਹੇਠਾਂ ਲਿਖ ਦਿੰਦੀ ਆਂ।”\n“ਨਾਲ ਮਾਂ ਦਾ ਨਾਂ ਲਿਖੀਂ। ਬੋਲ ਉਹਦੇ ਸਨ।”",
		"“ماں نے کہا، پہلی وار بھین دی چٹھی تے ہندوستان لکھیا اے۔”\n“میں ہیٹھاں لکھ دیندی آں۔”\n“نال ماں دا ناں لکھیں۔ بول اوہدے سن۔”",
		"“Maan ne keha, pehli vaar bhain di chitthi ’te Hindustan likhia ae.”\n“Main hethaan likh dindi aan.”\n“Naal maan da naan likheen. Bol ohde san.”"],
}


static func card_talk(step: String, note: Dictionary, language: int) -> String:
	if language < 1 or language > 3 or note.is_empty():
		return ""
	if step == "witness":
		return Postcard.correction(note, language)
	if step == "draft":
		return "“%s”" % Postcard.caption(note, language)
	if step == "date":
		step += "_" + note.when
	if step == "address_copy":
		step += "_" + note.get("address", "")
	if step == "boundary" and note.get("address") not in ["known", "told"]:
		step = "boundary_unknown"
	return CARD_TALK[step][language - 1] if CARD_TALK.has(step) else ""
