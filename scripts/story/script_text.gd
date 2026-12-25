extends RefCounted
## Every word that is said or shown in the story. Captions only: no recordings, and no real person
## speaks here. People go by their roles. The radio is described, never quoted.

const Facts := preload("res://scripts/story/facts.gd")
const W := Facts.Part.WHAT
const C := Facts.Part.CAUSE
const T := Facts.Part.TIME

## How each role is named in captions.
const NAMES := {
	"grandfather": "Grandfather",
	"mother": "Mother",
	"father": "Father",
	"sister": "Little sister",
	"neighbour": "Neighbour",
	"keeper": "Shopkeeper",
	"lampman": "Lampman",
	"carter": "Carter",
	"reader": "Man with the newspaper",
	"child": "Me",
	"narrator": "",
}

const PLATES := {
	"july": "JULY 1947, 5:45 PM",
	"august": "14 AUGUST 1947 — LAHORE",
	"preview_july": "PREVIEW: JULY 1947 (F9: back)",
	"preview_august": "PREVIEW: 14 AUGUST 1947 (F9: back)",
}

## The parts of the story, as the cover names the one that is kept.
const PARTS := {
	"radio": "The radio",
	"whisper": "The whisper at the door",
	"handkerchief": "The handkerchief",
	"errand_out": "The errand",
	"errand_back": "The way home",
	"tell": "Father's question",
	"august": "14 August",
}

## What the child has to do, in the child's words.
const AIMS := {
	"radio": "Listen to the family. Look around.",
	"whisper": "Someone is whispering at the lane door. Get close without being seen.",
	"handkerchief": "Go to Mother.",
	"knot": "Tie what you heard into the handkerchief.",
	"errand_out": "Buy salt and matches at the corner shop.",
	"errand_back": "Take the salt and the matches home to Mother.",
	"tell": "Tell Father one thing you heard, or nothing.",
	"show": "Show Father a knot from the handkerchief.",
	"listen_again": "Go out quietly. Listen in the lane, then come back to Father.",
	"path_door": "Go to the neighbour's door. Knock low, twice.",
	"path_gate": "Go to the dyers' gate. Lift the bar.",
	"path_lamp": "Follow the lamp.",
	"path_stay": "Put out the lamp.",
	"path_bar": "Bar the lane door.",
	"path_sit": "Sit down by Grandfather.",
}

## Conversations. Each line: who, words, and what it gives away: fact and part.
const TALKS := {
	"radio": {
		"people": ["grandfather", "mother", "father"],
		"open": true,
		"repeats": false,
		"lines": [
			["father", "They have named the day. They have not named the line."],
			["grandfather", "Lines on paper. I have seen four faces on the rupee, and not one of them asked me to leave my house."],
			["grandfather", "Nobody will have to move.", "no_one_moves", W],
			["mother", "How can you know that?"],
			["grandfather", "Because the rulers changed before, and nobody had to.", "no_one_moves", C],
			["mother", "When was that?"],
			["grandfather", "When I was young.", "no_one_moves", T],
			["father", "You are not young now."],
		],
	},
	"whisper": {
		"people": ["neighbour", "mother"],
		"lines": [
			["mother", "I did not hear you come."],
			["neighbour", "Nobody does. That is why I am here."],
			["neighbour", "My door makes no sound now. If you ever need a wall that is not your own, knock low. Twice.", "quiet_door", W],
			["mother", "That door? It used to wake the whole lane."],
			["neighbour", "I oiled the hinge myself.", "quiet_door", C],
			["mother", "When?"],
			["neighbour", "This week, while everyone slept.", "quiet_door", T],
			["mother", "It will not come to that."],
			["neighbour", "No. But low. And twice.", "quiet_door", W],
		],
		"cover": [
			["neighbour", "…and this year the mangoes are sweeter."],
			["mother", "Yes. Much sweeter."],
			["neighbour", "The sweetest in years."],
		],
	},
	"shelter": {
		"people": ["reader", "carter"],
		"lines": [
			["reader", "It says here that the line is already decided.", "line_known", W],
			["carter", "Who says so?"],
			["reader", "The paper says that someone in an office said so.", "line_known", C],
			["carter", "Is that today's paper?"],
			["reader", "Last week's. It has been through four houses.", "line_known", T],
			["carter", "I trust my cousin more. The station road is open, with soldiers all along it.", "station_road", W],
			["reader", "You have seen it?"],
			["carter", "No. He wrote it in a letter.", "station_road", C],
			["reader", "And when did he write?"],
			["carter", "Twelve days ago. The post is slow.", "station_road", T],
			["reader", "Twelve days is a long time this summer."],
		],
		"cover": [
			["carter", "Hot."],
			["reader", "Hot. It will rain before the week is out."],
			["carter", "It said that last week."],
		],
	},
	"shop": {
		"people": ["lampman", "keeper"],
		"lines": [
			["lampman", "They shut the road again last night."],
			["keeper", "And you still got home."],
			["lampman", "By the dyers' lane. When the road is shut, I always go that way.", "lamp_man", W],
			["keeper", "In the dark?"],
			["lampman", "I walk it with my own lamp. The cloth hides the light.", "lamp_man", C],
			["lampman", "Three times this week.", "lamp_man", T],
			["keeper", "And people think that the gate is barred."],
			["lampman", "Do you tell them?"],
			["keeper", "I say nothing. But the bar only rests there. It lifts.", "dyers_gate", W],
			["keeper", "I should know. I put it back behind you with my own hands.", "dyers_gate", C],
			["keeper", "Last night again.", "dyers_gate", T],
			["lampman", "Let them think that it is barred."],
		],
		"cover": [
			["keeper", "Well? What does your mother need?"],
			["lampman", "Two hands, and all ears."],
			["keeper", "Stand where I can see you, child."],
		],
	},
	"evening": {
		"people": ["mother", "father"],
		"lines": [
			["mother", "And if the noise comes into the lane?"],
			["father", "Then we do as we did then. Lamp out, door barred, sit still. It passes before first light.", "noise_passes", W],
			["mother", "You sound very sure."],
			["father", "I sat there. So did you.", "noise_passes", C],
			["mother", "That was in March.", "noise_passes", T],
			["father", "Yes. In March."],
		],
		"cover": [
			["mother", "There you are."],
			["father", "Come in, come in."],
		],
	},
	"doorway": {
		"people": ["neighbour", "reader"],
		"lines": [
			["reader", "You are not leaving?"],
			["neighbour", "This is my door. Where would I take it?"],
			["reader", "Then keep it shut tonight."],
			["neighbour", "Shut, yes. But it makes no sound, and I will be behind it. The family across the lane need only knock low. Twice.", "quiet_door", W],
			["reader", "That old hinge?"],
			["neighbour", "I oil it myself.", "quiet_door", C],
			["neighbour", "I did it again this morning.", "quiet_door", T],
			["reader", "Then somebody in this lane has thought of something."],
		],
		"cover": [
			["neighbour", "Go in, child. It is late."],
			["reader", "Go in. Go in."],
		],
	},
	"shutter": {
		"people": ["lampman", "keeper"],
		"lines": [
			["lampman", "The road is shut. I am going by the dyers' lane.", "lamp_man", W],
			["keeper", "Tonight?"],
			["lampman", "I walk it myself, whenever the road is shut. With this lamp.", "lamp_man", C],
			["lampman", "Last night too.", "lamp_man", T],
			["keeper", "Then lift the bar. Do not drag it. It only rests there.", "dyers_gate", W],
			["lampman", "Nobody has nailed it?"],
			["keeper", "I put it back behind you with my own hands.", "dyers_gate", C],
			["keeper", "That was last night.", "dyers_gate", T],
			["lampman", "I will wait by the gate for a while. Somebody may need a light."],
		],
		"cover": [
			["lampman", "The shop is shut, child."],
			["keeper", "Shut. All shut."],
		],
	},
	"march": {
		"people": ["mother", "father"],
		"lines": [
			["mother", "And if we stay?"],
			["father", "Then it is as it was. Lamp out, door barred, sit still. It passes before first light.", "noise_passes", W],
			["mother", "We sat there ourselves. I remember every hour of it.", "noise_passes", C],
			["father", "That was in March.", "noise_passes", T],
			["mother", "This is not March."],
		],
		"cover": [
			["mother", "Did you hear anything?"],
		],
	},
}

## Things people say when the child walks up and talks to them. One after the other, then the last again.
const CHATS := {
	"radio": {
		"grandfather": ["Sit, child. The radio talks more than it knows."],
		"mother": ["Not now. I want to hear this."],
		"father": ["Somebody in an office is drawing on a map. He has never stood in this courtyard."],
		"sister": ["Is there a man in the radio?", "When I go down low, nobody sees me. Try it."],
	},
	"errand_out": {
		"grandfather": ["Straight there and straight back."],
		"mother": ["Salt and matches. The corner shop."],
		"father": ["Walk. Do not run. People look at a child who runs."],
		"sister": ["Bring me something."],
	},
	"errand_back": {
		"grandfather": ["The light goes early behind that smoke."],
		"sister": ["Did you bring me something?"],
	},
	"tell": {
		"grandfather": ["Tell him, or do not. But do not make things up."],
		"mother": ["Go on. Your father is asking you."],
		"sister": ["I want to hear it too."],
	},
	"august": {
		"grandfather": ["My father planted the tree behind that wall.", "Go to your father, child."],
		"mother": ["Speak quietly.", "One bundle for each of us. No more than that."],
		"sister": ["I am holding my own bundle.", "Is it a noise or is it people?"],
	},
}

## Sequences of lines said openly, in order.
const SCENES := {
	"sister_low": [
		["sister", "Look. When I go down low, nobody sees me."],
	],
	"knock": [
		["mother", "Somebody is at the lane door."],
	],
	"give": [
		["mother", "Here is my handkerchief. The coins are tied into this corner."],
		["mother", "Salt and matches, from the corner shop. Straight there and straight back."],
		["mother", "Four corners. My mother tied what she must not forget into them. So do I."],
	],
	"give_after": [
		["mother", "The door is open. Go on."],
	],
	"buy": [
		["keeper", "Salt. And matches."],
		["keeper", "Your mother ties a good knot."],
		["keeper", "There. Now you have a corner free."],
	],
	"buy_after": [
		["lampman", "It is getting late. I am going."],
		["keeper", "I am closing too. Go home, child, and do not stop."],
	],
	"deliver": [
		["mother", "Salt. Matches. Good."],
		["father", "You were gone a long time. What does the lane say?"],
	],
	"tell_nothing": [
		["father", "Nothing. That is also an answer."],
	],
	"july_end": [
		["mother", "Enough now. Sleep."],
		["narrator", "I put the handkerchief under my pillow. Whatever was not in a knot, I lost before the month was out."],
	],
	"august_start": [
		["father", "I went as far as the corner. The road is shut."],
		["mother", "Then where do we go?"],
		["grandfather", "Listen. It is closer than before."],
		["father", "Child. You hear everything in this lane. What do you have in that handkerchief?"],
	],
	"august_start_told_road": [
		["father", "I went to the station road, as you told me. It is shut."],
		["mother", "Then where do we go?"],
		["grandfather", "Listen. It is closer than before."],
		["father", "It was not your fault. What else do you have in that handkerchief?"],
	],
	"nothing_left": [
		["father", "Then we do not know enough."],
		["mother", "You are small, and you are quiet. Go as far as the corner, listen, and come back to us."],
	],
	"door_opens": [
		["neighbour", "Low, and twice. Come in. All of you."],
	],
	"door_inside": [
		["neighbour", "Sit. It is only a lamp, nobody sees it from outside."],
		["grandfather", "How long have you been oiling that hinge?"],
		["neighbour", "Since before you needed it."],
		["mother", "It is passing the door."],
		["father", "Let it pass."],
		["narrator", "It passed the door. Nobody knocked, high or low."],
		["neighbour", "Now sleep. I will sit up."],
	],
	"gate_lifts": [
		["father", "It lifts. All these years, I walked past it."],
		["lampman", "Are there many of you? Good. Then nobody has to be last."],
		["lampman", "Walk behind my lamp. Touch the cloth, not the wall."],
	],
	"gate_way": [
		["sister", "It smells of blue."],
		["mother", "Hold on to me."],
		["lampman", "Mind the vats."],
		["grandfather", "I have lived here all my life, and I have never seen the back of my own lane."],
	],
	"gate_end": [
		["lampman", "This is as far as my lamp goes."],
		["mother", "How can we thank you?"],
		["lampman", "Somebody once walked in front of me."],
		["father", "There are others here. We wait for the light with them."],
		["narrator", "He turned round and went back through the cloth. Somebody else might be standing at the gate."],
	],
	"stay_dark": [
		["father", "Now the door."],
	],
	"stay_barred": [
		["grandfather", "Come. Sit here with me."],
	],
	"stay_night": [
		["mother", "Hold my hand. Not a word now."],
		["narrator", "It came up the lane. It stood outside for a time. I counted, and lost count, and counted."],
		["narrator", "Then it was farther away than it had been."],
		["grandfather", "A bird. Did you hear? They do not sing for nothing."],
		["father", "It has passed."],
		["mother", "Tonight it has passed."],
	],
}

## What Father and the others say in July when they are told one thing.
const TOLD := {
	"quiet_door": [["mother", "That was meant for my ears."], ["mother", "But keep it tied."]],
	"dyers_gate": [["father", "The bar lifts? I have walked past it all my life."], ["father", "Keep that one."]],
	"lamp_man": [["father", "A man with his own lamp. It is good to know one."]],
	"station_road": [["father", "Soldiers all along it? Then that is our way, if it comes to that."]],
	"line_known": [["father", "Decided? Then somebody might have told us."], ["grandfather", "Let them decide. The well stays where it is."]],
	"no_one_moves": [["grandfather", "You see? The child listens to me."], ["father", "Yes. We all listened to you."]],
	"noise_passes": [["mother", "You were not meant to hear that."], ["father", "Somebody had to."]],
}

## Father's questions in August. `who` and `when` are his; the child's answers come from the knot.
const SHOWN := {
	"ask_cause": ["father", "Who says so? How do they know?"],
	"ask_time": ["father", "And when was that?"],
	"no_cause": ["child", "I did not hear how they know."],
	"no_time": ["child", "I did not hear when."],
	"half": [["father", "Then it is half a thing. I cannot take the children out on half a thing."]],
	"no_what": [["child", "I only heard the end of it."], ["father", "Then we have the end of something."]],
}

## What becomes of each knot in August: "way" opens a way, "gone" unties itself, "needs" waits for another.
const ANSWERS := {
	"quiet_door": [
		["mother", "She said it to me, at our own door. I was ashamed to ask her."],
		["father", "Then we go across. You first, child. You know how to knock."],
	],
	"dyers_gate_alone": [
		["father", "And behind the gate? I have never been in there, and it is dark."],
		["mother", "We would need somebody who has walked it."],
	],
	"lamp_man_alone": [
		["father", "Through a barred gate?"],
		["mother", "Then somebody must know how it opens."],
	],
	"both": [
		["father", "A bar that lifts, and a man who walks there with a lamp."],
		["mother", "He does it himself. That is better than a letter."],
		["father", "Then we go behind him. You lift the bar, child. We are right behind you."],
	],
	"noise_passes": [
		["father", "I said that."],
		["mother", "This is not March."],
		["father", "No. But it is the one thing we have seen with our own eyes."],
		["grandfather", "Then we stay. Put out the lamp, child."],
	],
	"station_road": [
		["father", "I stood there an hour ago. The road is shut."],
		["father", "It was true once. It got old on the way here."],
	],
	"line_known": [
		["father", "Then on which side of it are we standing?"],
		["child", "The paper did not say."],
		["grandfather", "Then the paper does not know either."],
	],
	"no_one_moves": [
		["grandfather", "I said that."],
		["grandfather", "I had never seen it happen. I took that for knowing."],
	],
}

## The last pages.
const ENDINGS := {
	"door": {
		"title": "THE QUIET DOOR",
		"text": "A hinge, a little oil, two knocks. The lane went past her door all night and heard nothing.\n\nIn the morning we were still her neighbours.",
	},
	"gate": {
		"title": "BEHIND THE LAMP",
		"text": "All my life there had been a way through, and a bar that everyone believed in.\n\nWe stood among the carts until it was light. Nobody asked us which side we were from.",
	},
	"dawn": {
		"title": "UNTIL FIRST LIGHT",
		"text": "We did not go anywhere. We sat close together in the dark and kept still, and it went past.\n\nAt first light Father took the bar off the door, and we looked out.",
	},
}
const LAST_WORDS := "The line was shown to the public on 17 August 1947, two days after the new countries began. Millions of people crossed it, in both directions."

const OTHER_WAYS := "There were other ways through that night. “Continue” on the cover goes back to its beginning."

const CREDITS: Array[String] = [
	"A story about what people know, how they know it, and when. The family, the neighbours and the lane are invented.",
	"No real person speaks in it. Every historical claim still waits for a source: data/historical_claims.json",
	"",
	"Cover: after a photograph by Margaret Bourke-White, Delhi, 1947",
	"Painted scenes and reference pictures: supplied by the project owner",
	"Bodies: MakeHuman base mesh, shapes and skeleton (CC0). Clothes, turbans, hair and fabrics made for this game",
	"Map data: Natural Earth (public domain); Terrain Tiles with ETOPO1, GMTED2010 and SRTM (NOAA, U.S. Geological Survey)",
	"Lettering: Crimson Pro, Archivo Narrow, Source Sans 3 (SIL Open Font License)",
	"All sounds are generated while you play. Made with the Godot Engine",
]

## Hints about the controls, shown when they are first needed.
const HINTS := {
	"walk": "W A S D: walk      Mouse: look      Shift: hurry",
	"crouch": "Hold Ctrl, or press C: go down low",
	"listen": "Hold E near people who are talking: listen",
	"stay_hidden": "They stop when they see you. Get out of sight, or go down low and keep still.",
	"open": "Tab: open the handkerchief",
	"counter": "Low down, close under the counter, nobody inside can see you.",
	"show": "Tab: open the handkerchief      E: show the knot",
	"knock": "Go down low (Ctrl or C), then E: knock",
	"wait": "Stay still.",
	"click": "Click into the picture to look about",
	"lighter": "The picture is simpler now, so that it moves more smoothly. (Esc, Settings: Picture)",
}
