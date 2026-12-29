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
	"noor": "Noor",
	"shanti": "Shanti",
	"farida": "Farida",
	"devki": "Devki",
	"bimla": "Bimla",
	"neighbour": "Neighbour",
	"keeper": "Shopkeeper",
	"lampman": "Lampman",
	"carter": "Carter",
	"reader": "Man with the newspaper",
	"woman": "Woman with the trunk",
	"teaman": "Tea seller",
	"driver": "Engine driver",
	"porter": "Porter",
	"leela": "Leela",
	"dyer": "Bashir",
	"sakina": "Sakina",
	"baldev": "Baldev",
	"runner": "Runner",
	"naseem": "Naseem",
	"seller": "Fruit seller",
	"runner_far": "A voice in the crowd",
	"aunty": "Masi",
	"voice": "Behind the door",
	"child": "Kiran",
	"narrator": "",
}

const PLATES := {
	"july": "LAHORE   ·   25 JULY 1947, 5:45 PM",
	"bundle": "SUNDAY, 10 AUGUST 1947",
	"train": "WEDNESDAY, 13 AUGUST 1947",
	"august": "14 AUGUST 1947 — LAHORE",
	"line": "SUNDAY, 17 AUGUST 1947",
	"preview_july": "PREVIEW: JULY 1947 (F9: back)",
	"preview_august": "PREVIEW: 14 AUGUST 1947 (F9: back)",
}

## Use the same whole minute as the three clocks at the station.
static func morning_time(minute: float) -> String:
	var elapsed := clampi(floori(minute), 420, 520)
	return "%d:%02d AM" % [elapsed / 60, elapsed % 60]


## The parts of the story, as the cover names the one that is kept.
const PARTS := {
	"radio": "The radio",
	"whisper": "The whisper at the door",
	"handkerchief": "The handkerchief",
	"errand_out": "The errand",
	"errand_back": "The way home",
	"tell": "Father's question",
	"bundle": "Three things",
	"train": "The morning train",
	"august": "14 August",
	"line": "The line",
	"passage": "The canal and the cart road",
	"crossing": "Amritsar • The third door",
	"after": "Amritsar • The shop book",
}

## What the child has to do, in the child's words.
const AIMS := {
	"radio": "Listen to the family. Look around.",
	"whisper": "Someone is whispering at the lane door. Get close without being seen.",
	"handkerchief": "Go to Mother.",
	"knot": "Tie what you heard into the handkerchief.",
	"errand_out": "Buy salt and matches before the shop shuts at half past six.",
	"borrow": "Ask at the door opposite ours, or take the coins home to Mother.",
	"errand_back": "Take the salt and the matches home to Mother.",
	"tell": "Tell Father one thing you heard, or nothing.",
	"pack": "Choose three things and lay them in the cloth. (%d of 3)",
	"packed": "Tell Mother that this is all.",
	"goodbyes": "Go out and say goodbye in the lane, but do not call it that. Then come home.",
	"go_home": "Go home to Mother.",
	"show": "Show Father a knot from the handkerchief.",
	"listen_again": "Go out quietly. Listen in the lane, then come back to Father.",
	"path_door": "Go to the neighbour's door. Knock low, twice.",
	"path_gate": "Go to the dyers' gate. Lift the bar.",
	"path_grandfather": "Grandfather is not coming. Go back to him.",
	"path_lamp": "Follow the lamp.",
	"path_stay": "Put out the lamp.",
	"path_bar": "Bar the lane door.",
	"path_sit": "Sit down by Grandfather.",
	"path_hand": "My little sister is holding out her hand.",
	"path_open": "Somebody knows how to knock. Open the door.",
	"card": "Look round first. Then write Mother's card.",
	"card_give": "Give the card to the lampman. He takes it to the station.",
}

## Conversations. Each line: who, words, and what it gives away: fact and part.
const TALKS := {
	"radio": {
		"people": ["grandfather", "mother", "father"],
		"open": true,
		"repeats": false,
		"lines": [
			["father", "They have named the day."],
			["mother", "And the paper put Lahore in West Punjab. I saw it."],
			["father", "Until the commission draws the line. Read the small type too."],
			["mother", "Your brother says the League got what it asked for. He says we should go now."],
			["grandfather", "Your brother used to vote Unionist. He liked a government with room for an argument."],
			["mother", "There was room in this house for one, too."],
			["grandfather", "How many times have they changed the face on the rupee?"],
			["grandfather", "Nobody will have to move.", "no_one_moves", W],
			["mother", "How can you know that?"],
			["grandfather", "The face on the coin changed. Our house stayed ours.", "no_one_moves", C],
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
			["lampman", "They have shut the station road again.", "road_shut", W],
			["keeper", "Who told you that?"],
			["lampman", "Nobody told me. I was turned back there myself.", "road_shut", C],
			["keeper", "When?"],
			["lampman", "Last night.", "road_shut", T],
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
	"stays": {
		"people": ["grandfather", "mother"],
		"lines": [
			["mother", "I have packed your shoes."],
			["grandfather", "Take them out again."],
			["mother", "Why?"],
			["grandfather", "When you go, I stay here.", "he_stays", W],
			["mother", "Who says that?"],
			["grandfather", "I say it. To you, and not to my son.", "he_stays", C],
			["mother", "And since when do you know this?"],
			["grandfather", "Since this morning. Since you laid out that cloth.", "he_stays", T],
			["mother", "Who will bring you water?"],
			["grandfather", "Somebody has to be here when you come back."],
			["mother", "He will never leave without you."],
			["grandfather", "That is why I am telling you."],
		],
		"cover": [
			["mother", "There you are."],
			["grandfather", "We are airing the blankets."],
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
	# 17 August: nobody lowers their voice any more. By the carts it is the carter who asks.
	"road_today": {
		"people": ["lampman", "keeper"],
		"open": true,
		"lines": [
			["lampman", "The station road is open."],
			["keeper", "That is what the letter said, in July."],
			["lampman", "This is not a letter. I walked it myself this morning, there and back."],
			["keeper", "And tonight?"],
			["lampman", "When it gets dark, they shut it. Until then it is open. That is all I know."],
			["keeper", "Then tell people the hour as well."],
		],
	},
}

## What the little operator says after measuring a height or placing a call.
const AFTER_GAME := {
	"sister_mark": ["What shall I do if I grow in the night?", "I think I did. Check again."],
	"sister_wire": ["I spoke to six sparrows. They all wanted to know where we keep the crumbs.", "I told them to come for breakfast."],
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
	"bundle": {
		"grandfather": ["Nobody packs for airing blankets. So nobody is packing."],
		"mother": ["Three. Not four. I have counted what we can carry."],
		"father": ["Think of what we would miss on the second day, not on the first."],
		"sister": ["Are we going on a journey?", "Can a tree go on a journey?"],
	},
	"august": {
		"grandfather": ["My father planted the tree behind that wall.", "Go to your father, child."],
		"mother": ["Speak quietly.", "One bundle for each of us. No more than that."],
		"sister": ["I am holding my own bundle.", "Do I have to be quiet the whole night?"],
	},
	"line": {
		"grandfather": ["I said that nobody would have to move. I say less now."],
		"father": ["On paper a line is thin. I would like to know how wide it is when one stands on it."],
		"sister": ["Can one see it?", "If I stand on it, which side am I on?"],
		"neighbour": ["Nobody knocked on Friday, and nobody on Saturday. I oiled it all the same."],
		"reader": ["This one is from today. I am not used to that."],
		"carter": ["People ask me which side I drive to. I drive to where the road goes."],
	},
}

## Sequences of lines said openly, in order.
const SCENES := {
	"sister_low": [
		["sister", "Look. When I go down low, nobody sees me."],
	],
	"two_hidden": [
		["sister", "Grandfather, where have we gone?"],
		["grandfather", "I’ve no idea. Somebody’s left two pairs of feet here."],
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
		["mother", "He shuts at half past six. Go on."],
		["sister", "Noor's at her window. If you go up the ladder, tell her it's my turn."],
	],
	"buy": [
		["keeper", "Salt. And matches."],
		["keeper", "Your mother ties a good knot."],
		["keeper", "There. Now you have a corner free."],
		["keeper", "And one small coin is left over. She will not have counted it."],
	],
	"buy_chickpeas": [
		["keeper", "Roasted this morning. Do not eat them on the way."],
	],
	"buy_coin": [
		["keeper", "As you like. She will be surprised."],
	],
	"buy_early": [
		["keeper", "Keep the matches out of the salt. Last time your mother sent them back."],
	],
	"buy_after": [
		["keeper", "I am closing too. Go home, child, and do not stop."],
	],
	"deliver": [
		["mother", "Salt. Matches. Good."],
		["father", "You were gone a long time. What does the lane say?"],
	],
	"neighbour_salt": [
		["neighbour", "Low and twice. Your mother showed you."],
		["child", "Have you any salt to spare? And a match?"],
		["neighbour", "Open your palm. Wait. You'll lose it all."],
		["neighbour", "Here. A twist of paper, two matches."],
		["child", "Mother gave me money."],
		["neighbour", "Then you can pay me."],
		["neighbour", "One onion, when you have one. The little purple kind."],
	],
	"deliver_borrowed": [
		["child", "I brought the money back. The salt's from next door."],
		["mother", "What do we owe her?"],
		["child", "A purple onion."],
		["mother", "That's lucky. She's still got my knife."],
	],
	"deliver_empty": [
		["child", "He'd put up the shutter. Here are your coins."],
		["mother", "We'll light the stove from next door. Bring me the pickle jar."],
		["sister", "There's only the water left."],
		["mother", "Taste a drop."],
		["sister", "Salt!"],
	],
	"deliver_chickpeas": [
		["sister", "Are those for me? I will eat half of them. The other half is for when it is needed."],
	],
	"deliver_coin": [
		["mother", "And a coin. You could have kept quiet about it."],
	],
	"tell_paper": [
		["child", "The man said the line was decided."],
		["child", "It did say Lahore. But there was an ‘until’."],
		["father", "Where?"],
		["child", "In the crease."],
		["father", "I read that sheet at breakfast. I never opened it."],
	],
	"old_paper": [
		["child", "He left out a word. Until. Until they decide."],
		["father", "Yes. I went to look at the list again."],
		["father", "I put my finger on our name. As if I could hold it there."],
	],
	"tell_nothing": [
		["father", "Nothing. That is also an answer."],
	],
	"july_end": [
		["mother", "Enough now. Sleep."],
		["narrator", "I put the handkerchief under my pillow. Whatever was not in a knot, I lost before the month was out."],
	],
	"bundle_start": [
		["mother", "One cloth. What is in it comes with us. What is not in it stays."],
		["father", "Three things, besides the clothes. We may have to walk."],
		["grandfather", "We are airing the blankets. That is all we are doing."],
		["mother", "You choose, child. The rest of us would take everything."],
	],
	"bundle_full": [
		["mother", "That is three."],
	],
	"bundle_tied": [
		["mother", "Good. Now go out into the lane for a while, and be seen."],
		["mother", "If anybody asks: we are airing the blankets."],
	],
	"bundle_not_yet": [
		["mother", "Go out for a while. If a child is playing in the lane, nobody looks into the courtyard."],
	],
	"bundle_end": [
		["mother", "Did anybody ask?"],
		["child", "About the blankets."],
		["mother", "Then they know. Come and sleep."],
	],
	"bundle_night": [
		["narrator", "That was on Sunday. By Wednesday nobody asked about blankets any more."],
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
	"august_start_told_shut": [
		["father", "The station road is shut, as you told me. I did not lose an hour on it."],
		["mother", "Then where do we go?"],
		["grandfather", "Listen. It is closer than before."],
		["father", "You hear everything in this lane, child. What else do you have in that handkerchief?"],
	],
	"august_start_told_door": [
		["father", "I went as far as the corner. The road is shut."],
		["mother", "She looked across at our door again today. She did not say anything. She only looked."],
		["grandfather", "Listen. It is closer than before."],
		["father", "You told me about a door once, child. What do you have in that handkerchief now?"],
	],
	"august_start_told_gate": [
		["father", "I went as far as the corner. The road is shut."],
		["father", "I looked at that bar as I passed. It lies loose, as you said. But I do not know what is behind it."],
		["grandfather", "Listen. It is closer than before."],
		["father", "What else do you have in that handkerchief, child?"],
	],
	"august_start_told_lamp": [
		["father", "I went as far as the corner. The road is shut."],
		["father", "Your lampman was standing there. He nodded to me, and I nodded back."],
		["grandfather", "Listen. It is closer than before."],
		["father", "But a man with a lamp still needs a way. What else do you have in that handkerchief?"],
	],
	"august_start_told_line": [
		["father", "I went as far as the corner. The road is shut."],
		["mother", "And the line?"],
		["father", "Every paper has one. No two of them are the same."],
		["grandfather", "Listen. It is closer than before."],
		["father", "Child. You hear everything in this lane. What do you have in that handkerchief?"],
	],
	"august_start_told_nobody": [
		["father", "I went as far as the corner. The road is shut."],
		["grandfather", "I told the child that nobody would have to move."],
		["mother", "You told all of us."],
		["grandfather", "Listen. It is closer than before."],
		["father", "Child. You hear everything in this lane. What do you have in that handkerchief?"],
	],
	"august_start_told_noise": [
		["father", "I went as far as the corner. The road is shut."],
		["mother", "I have filled every jar. If we have to sit still, we will not be thirsty."],
		["grandfather", "Listen. It is closer than before."],
		["father", "Child. You hear everything in this lane. What do you have in that handkerchief?"],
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
	"door_knock": [
		["mother", "Low. And twice."],
		["neighbour", "I told nobody but you."],
	],
	"door_reader": [
		["reader", "The child said that it makes no sound."],
		["neighbour", "Then the child told the right man. Come in, and sit where there is room."],
		["narrator", "It had passed the door. One more of us was behind it."],
	],
	"door_reader_late": [
		["neighbour", "I will do it, then. A door like this is no use if it stays shut."],
	],
	"gate_he_stops": [
		["grandfather", "Go on. I will put the bar back behind you."],
		["father", "Not now, Father. Come."],
		["grandfather", "Somebody has to be here when you come back."],
	],
	"gate_he_comes": [
		["grandfather", "Well. Somebody has to walk behind you."],
	],
	"gate_he_is_fetched": [
		["mother", "Give me your arm. The child is waiting, and so is the lamp."],
	],
	"gate_he_was_shown": [
		["grandfather", "I am here. You can stop counting. Five."],
	],
	"gate_he_was_asked": [
		["grandfather", "She talked to me, across the lane. She said that an empty house does not need a guard."],
	],
	"gate_sent": [
		["lampman", "I have walked this three times tonight. Somebody in your lane keeps sending people."],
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
	"line_home": [
		["narrator", "I could hear the radio through the wall. Father kept reading the newspaper aloud, louder and louder."],
		["father", "Now it is public. Lahore in Pakistan. Amritsar in India."],
		["sister", "On which side of it are we?"],
		["father", "On this one."],
		["mother", "My sister is on the other. She is one train away."],
		["grandfather", "She was one train away last week, too."],
		["mother", "She'll be asking about us at the station. I have one card. Three lines."],
	],
	"line_carts": [
		["narrator", "There was no radio by the carts. The names came from mouth to mouth, and some of them were lost on the way."],
		["father", "Now it is public. Lahore in Pakistan. Amritsar in India."],
		["sister", "On which side of it are we?"],
		["father", "That depends on where this cart stops."],
		["mother", "My sister will be asking for us by the name of our lane. How will anybody find us here?"],
		["mother", "I have one card, and it has room for three lines."],
	],
	"line_card": [
		["mother", "You write it, child. Nobody has listened to this lane as you have."],
		["mother", "Look round first. Somebody might act on what you write."],
	],
	"card_what": [
		["mother", "What does she have to know first?"],
	],
	"card_how": [
		["mother", "And how do we know that? She will ask."],
	],
	"card_when": [
		["mother", "And the day. The post is slow this summer."],
	],
	"card_you_saw": [
		["mother", "You saw it yourself?"],
		["narrator", "It was already written."],
	],
	"card_full": [
		["mother", "Three lines. Now it is as good as we can make it."],
	],
	"card_short": [
		["mother", "There is still room on it. But she will be glad of any card."],
	],
	"kerchief_empty": [
		["mother", "And my handkerchief?"],
		["child", "There is nothing in it any more."],
		["mother", "Then it can be washed."],
	],
	"kerchief_knots": [
		["mother", "And my handkerchief?"],
		["child", "There are still knots in it."],
		["mother", "Then keep it. One does not wash such things out."],
	],
	"card_given": [
		["lampman", "For the other side? Then it has to wait at the station until somebody takes it across."],
		["child", "How long will that take?"],
		["lampman", "Twelve days, if it is lucky."],
	],
	"card_as_old": [
		["narrator", "Twelve days. The carter's letter had been as old as that."],
	],
	"line_end_home": [
		["narrator", "My sister looked for the line all afternoon. She did not find it."],
		["narrator", "In the evening I looked for it from the roof. I could see a long way, and there was nothing there."],
	],
	"line_end_carts": [
		["narrator", "My sister looked for the line all afternoon. She did not find it."],
		["narrator", "In the evening I climbed onto a cart and looked for it. I could see a long way, and there was nothing there."],
	],
}

## What the child sees with its own eyes on 17 August, if it goes and looks.
const LOOKS := {
	"gate": "Three new nails, and a board. This bar does not lift for anybody.",
	"gate_known": "Three new nails, and a board. On Thursday that bar still lifted.",
	"gate_behind": "The points of three nails have come through the wood. On Thursday I lifted that bar myself.",
	"door": "It moves under one finger. By day it makes no sound either.",
}

## The card to Mother's sister. The first line says something, the second how the child knows it, the
## third when that was. The names are used by doings.gd and seventeenth.gd.
const CARD := {
	"what": {
		"gate": "There is a way through the dyers' lane. The bar only rests there. It lifts.",
		"shut": "The dyers' gate is nailed shut. Do not count on it.",
		"door": "The door across from ours makes no sound. Knock low, twice.",
		"road": "The station road is open by day. When it gets dark, they shut it.",
		"still": "If the noise comes, put out the lamp and bar the door. Sit still.",
		"well": "We are well. All five of us.",
	},
	"how": {
		"seen": "I have seen it myself.",
		"gate": "The shopkeeper puts the bar back himself, every time.",
		"door": "The neighbour oils the hinge herself.",
		"road": "The lampman walked it himself.",
		"still": "My mother and father have sat through it.",
	},
	"when": {
		"today": "Today, Sunday, 17 August.",
		"thursday": "That was on Thursday night, 14 August.",
		"before": "That was before last Thursday.",
	},
}
const LEAVE_OUT := "(Leave this line empty.)"

## What became of the card: with all that it needed ("whole"), without the day ("undated"), or without
## a word about how the child knew ("bare").
const AFTER_CARD := {
	"gate": {
		"whole": "Masi read the date and asked a man who'd left after us. He drew the gate for her on a flour sack and put in all three nails.",
		"undated": "Masi showed a carter the line about the bar. He'd been there on Sunday. For a long time neither of them could make out which news was the older.",
	},
	"shut": {
		"whole": "Masi crossed the dyers' gate off her list. She had made a list of all the places where somebody might have seen us.",
		"undated": "Masi knew the gate was nailed shut. She went on asking which side of it we had been on.",
		"bare": "Masi had written a question in the margin. Who saw the nails?",
	},
	"door": {
		"whole": "When Masi found someone who knew our lane, she asked about the woman across from us. He knew the door by its colour.",
		"undated": "Masi tried two low knocks on her own door, to find out if you could hear them from the back room.",
		"bare": "Masi remembered the neighbour as a girl who used to come for buttermilk. She asked me whether it was the same girl.",
	},
	"road": {
		"whole": "Masi counted the days since the lampman had walked to the station. Every time she met a train she had to add another day.",
		"undated": "The card said the road was open. Masi was at the station before the first train. She came home with the same two tiffins she'd taken.",
		"bare": "The card didn't say who had walked that road. Masi went on asking until she found somebody who had.",
	},
	"still": {
		"whole": "Masi told me she'd done the same in Amritsar. We compared the little noises you could hear in a house once the lamp went out.",
		"undated": "Masi counted back to the last night she'd sat with her lamp out. She wondered if we had all been awake together.",
		"bare": "There was no name beside the advice about the lamp. Masi knew her sister.",
	},
	"well": {
		"whole": "There was a soft place in the card where my aunt had run a finger over the word “five”.",
		"undated": "Masi knew that we were well. She didn't know when that had been. She kept the card with that day's paper.",
	},
}
const AFTER_CLAIM := "I had written that I had seen it myself. That was the line Masi trusted. I let her go on trusting it."


## Three of these fit into the cloth: what each is called, and what is said when the child picks it up.
const THINGS := {
	"key": ["the house key", ["grandfather", "That key is older than your father. Somebody always has to know where it is."]],
	"seeds": ["the twist of seeds", ["grandfather", "From my father's tree. They weigh nothing. That is what is good about them."]],
	"pot": ["the brass pot", ["mother", "It came into this house with me, on the day I was married."]],
	"blanket": ["the checked blanket", ["mother", "Nights outside are long. Even in August."]],
	"papers": ["the papers", ["father", "The deed to this house, and the letters. That is how somebody will know who we are."]],
	"doll": ["the rag doll", ["sister", "She does not take up any room. She can sit on top."]],
}

## What is said about each thing that did not find room.
const LEFT_BEHIND := {
	"key": ["grandfather", "Then leave it in the door. Whoever comes will not have to break it."],
	"seeds": ["grandfather", "The tree can look after itself. It always has."],
	"pot": ["mother", "The pot stays. I have two hands. I can drink out of those."],
	"blanket": ["mother", "Then we will sit closer together."],
	"papers": ["father", "I know by heart what they say. Let us hope that somebody believes me."],
	"doll": ["sister", "Then I will tell her that we are coming back."],
}

## The same things later that night, each once: what the hands do with them, and what is in the pockets.
const IN_THE_NIGHT := {
	"doll": [["sister", "She is not afraid. She only wants me to hold her."]],
	"blanket": [["mother", "Put the blanket round all of us. There. Now we are one thing."]],
	"pot": [["mother", "The pot is full. Drink, and pass it on."]],
	"key": [["grandfather", "I can feel the key through the cloth. It is colder than I am."]],
	"papers": [["father", "The papers are inside my shirt. I can hear them when I breathe."]],
	"seeds": [["grandfather", "The seeds are rattling. They must think that it is spring."]],
}

## What brings Grandfather through the gate: something of the house, or only the child.
const FOR_GRANDFATHER := {
	"key": [["child", "I have the key, Grandfather. The house is coming with us."], ["grandfather", "So that is where it was."]],
	"seeds": [["child", "I have the seeds from the tree."], ["grandfather", "Then somebody will have to show you how deep they go."]],
	"": [["child", "If you stay, I stay."], ["grandfather", "That is not fair, child."], ["child", "No."]],
}

## What the child can answer when somebody asks: [name of the answer, words].
const REPLIES := {
	"coin": [
		["chickpeas", "Roasted chickpeas. For my sister."],
		["coin", "I will take it home to my mother."],
	],
	"sister": [
		["people", "It is people."],
		["noise", "It is only a noise."],
		["unknown", "I do not know."],
	],
}
## Said in the lane by somebody who tells nothing.
const BLANKETS := "We are airing the blankets."

const SISTER := {
	"ask": [["sister", "Is it a noise, or is it people?"]],
	# What she says to each answer, and once it is over.
	"people": [["sister", "Do we know them?"], ["child", "Some of them. Maybe."]],
	"noise": [["sister", "Then it cannot come in."]],
	"unknown": [["sister", "You always know."], ["child", "Not tonight."]],
	"after_people": [["sister", "They have gone home. People have to go home some time."]],
	"after_noise": [["sister", "I knew that it was people. I did not want you to be frightened."]],
	"after_unknown": [["sister", "Do you know now?"], ["child", "Yes."]],
	"held": [["sister", "Your hand is cold."]],
	"not_held": [["narrator", "She had taken hold of my hand. I noticed it only when it was over."]],
	"chickpeas": [["sister", "Here. This is the other half. Now it is needed."]],
}

## People in the lane on 10 August: what they ask, what they say to the blankets, what they make of
## something that the child knows only by half, and what they say afterwards.
const IN_THE_MARGIN := {
	"until": [
		["neighbour","Was that your red pencil round ‘until’?"],
		["child","I borrowed it."],
		["neighbour","I've a whole shelf of those. Until it rains. Until your uncle comes back."],
		["neighbour","Until we need the good flour."],
		["child","And when is that?"],
		["neighbour","Today. Come over when you smell it."],
	],
	"lahore": [
		["neighbour","Somebody put a little red fence round Lahore."],
		["child","It was me."],
		["neighbour","Where have you put the gate? My sister has to come in from Amritsar."],
		["child","Give it back. I'll rub a bit out."],
		["neighbour","Just the width of a tonga. She brings a great deal of luggage."],
	],
	"secret": [
		["neighbour","Come the way your mother does. Knock low, twice."],
		["neighbour","I oiled that hinge myself. You won't hear a sound."],
	],
}

const GOODBYES := {
	"carter": {
		"asks": [
			["carter", "On Thursday I take my sister and her children out by the station road. My cousin wrote that it is open."],
			["carter", "And your people? What do they say?"],
		],
		"nothing": [["carter", "Blankets. Yes. The whole lane is airing its blankets this week."]],
		"half": [["carter", "Then you have only heard it, and I have only read it. That is no better."]],
		"after": "On Thursday, child.",
	},
	"reader": {
		"asks": [
			["reader", "My room has one window, and it looks out on the lane. Where does a man sit, when the noise comes?"],
			["reader", "You hear things, child. My newspaper does not know."],
		],
		"nothing": [["reader", "So I see. It is a good week for blankets."]],
		"half": [["reader", "Then it is something that somebody said. I have a whole newspaper of that."]],
		"after": "Mind how you go.",
	},
	"neighbour": {
		"asks": [
			["neighbour", "Everybody tells me to lock my door. Nobody tells me anything else."],
			["neighbour", "What is your mother doing with all that cloth?"],
		],
		"nothing": [["neighbour", "Of course. It is good weather for it."], ["neighbour", "Then I will say good night to you now, and not later."]],
		"half": [["neighbour", "Next time, ask them how they know. It is the better half."]],
		"after": "Go home now, child. Your mother will be counting.",
	},
}

## How the child puts each thing to somebody who was not there: what is said, and how they know.
const IN_OTHER_WORDS := {
	"quiet_door": ["The neighbour's door makes no sound. Knock low, twice.", "She oiled the hinge herself."],
	"dyers_gate": ["The dyers' gate only looks barred. The bar lifts.", "The shopkeeper puts it back himself, every time."],
	"lamp_man": ["When the road is shut, the lampman goes by the dyers' lane.", "He walks it himself, with his own lamp."],
	"station_road": ["The station road is open, with soldiers along it.", "The carter's cousin wrote it in a letter."],
	"road_shut": ["The station road is shut at night.", "The lampman was turned back there himself."],
	"line_known": ["The line is already decided.", "The newspaper said that someone in an office had said so."],
	"no_one_moves": ["Nobody will have to move.", "The face on the rupee changed. His house stayed his."],
	"noise_passes": ["Lamp out, door barred, sit still. It passes before first light.", "My mother and father sat through it themselves."],
	"he_stays": ["Grandfather means to stay behind when we go.", "He told Mother so himself."],
}
const TO_HER_FACE := "Your door makes no sound. Knock low, twice."

## Asked by everybody who is told something, unless they said it themselves or sat beside it.
const HOW := "How do you know?"
const HEARD_BEFORE := {
	"carter": ["station_road", "line_known"],
	"reader": ["station_road", "line_known"],
	"neighbour": ["quiet_door"],
}

## What each of them makes of each thing: [what comes of it, or "", lines]. See doings.gd.
const PASSED_ON := {
	"carter": {
		"road_shut": ["waits", [["carter", "Turned back himself? My cousin only wrote a letter."], ["carter", "Then I wait until I have seen it open. My sister can be angry with me for a week."]]],
		"dyers_gate": ["wheels", [["carter", "My cart is wider than any gate."], ["carter", "But people on foot… That lane comes out on the open ground. There should be something with wheels there on Thursday."]]],
		"lamp_man": ["wheels", [["carter", "So people come out there at night, on foot, behind a lamp?"], ["carter", "Then there should be something with wheels at the other end."]]],
		"he_stays": ["wheels", [["carter", "Tell him that there is room on my cart. I will bring it round to the open ground on Thursday."], ["carter", "Nobody has to walk out of his own lane at that age."]]],
		"station_road": ["road", [["carter", "You see? Now I have it from two sides."], ["narrator", "Both sides were his own letter. I did not say so."]]],
		"line_known": ["", [["carter", "He reads that to me every week, child. It is decided every week."]]],
		"quiet_door": ["", [["carter", "That is a good door. But I have eight people and a bullock."]]],
		"no_one_moves": ["", [["carter", "Your grandfather has a house, and I have a cart. We do not see the same road."]]],
		"noise_passes": ["", [["carter", "In a house you can sit still. A bullock does not sit still."]]],
	},
	"reader": {
		"quiet_door": ["door", [["reader", "Low. And twice."], ["reader", "That is not in any newspaper. Thank you, child."]]],
		"dyers_gate": ["gate", [["reader", "That bar? I have leaned on it while I was reading."], ["reader", "Then I have had a way out all this time."]]],
		"lamp_man": ["gate", [["reader", "A man who has walked it himself. I will look out for his lamp."]]],
		"road_shut": ["page", [["reader", "He was there himself? That is more than my newspaper can say."], ["reader", "I will write it across the front page, in pencil, and leave it here for whoever comes next."]]],
		"noise_passes": ["sits", [["reader", "Lamp out, door barred, sit still. I can do that alone."], ["reader", "It will be easier if I know that you are doing it too."]]],
		"he_stays": ["", [["reader", "He means to sit there alone? Tell him from me that it is not a thing to choose."]]],
		"station_road": ["", [["reader", "The letter? I was sitting beside him when he told it, child."]]],
		"line_known": ["", [["reader", "That is my own newspaper, coming back to me."]]],
		"no_one_moves": ["", [["reader", "I would like to live in the house where he heard that."]]],
	},
	"neighbour": {
		"quiet_door": ["", [["neighbour", "That is my own door, child."], ["neighbour", "I told it to your mother. A thing like that is only good for something if it is told to the right people."]]],
		"dyers_gate": ["sends", [["neighbour", "It lifts? Then this lane has two ends, and they are only watching one of them."], ["neighbour", "I will know where to send people."]]],
		"lamp_man": ["sends", [["neighbour", "I have seen a light go by behind that cloth. I never asked whose it was."], ["neighbour", "Then I will know where to send people."]]],
		"road_shut": ["warns", [["neighbour", "He was there himself? Then it is so."], ["neighbour", "I will tell it to everybody who passes with a bundle."]]],
		"he_stays": ["asks_him", [["neighbour", "Does he."], ["neighbour", "Leave that to me. Nobody should have to be brave in an empty house."]]],
		"noise_passes": ["", [["neighbour", "I know. I sat through it too, across the lane from you."]]],
		"station_road": ["", [["neighbour", "A letter is a kind thing, child. But it cannot look round the corner for you."]]],
		"line_known": ["", [["neighbour", "Let them decide. My door is where it is."]]],
		"no_one_moves": ["", [["neighbour", "He says that to my wall every evening. The wall believes him."]]],
	},
}

## What the people by the carts say at first light, after what the child told them on Sunday.
const AT_THE_CARTS := {
	"carter": {
		"wheels": [["carter", "You said that there would be people on foot. So I brought something with wheels."], ["grandfather", "Is there room for an old man?"], ["carter", "I kept it for one."]],
		"waits": [["carter", "I have not seen that road open yet. I can wait here as well as anywhere."]],
		"road": [["carter", "They turned me back at the station road. So much for the letter."]],
		"": [["carter", "They turned me back at the station road. It cost me half the night."]],
	},
	"reader": {
		"gate": [["reader", "I came through an hour before you. I put the bar back, so that nobody would see."]],
		"page": [["reader", "They read it, child. I saw them stop and read it, and turn round."]],
		"": [["reader", "I walked behind some people, who walked behind some people. And here we are."]],
	},
}

## What the child thinks once two things have come together.
const THOUGHTS := {
	"two_roads": "The carter says that the road is open. The lampman says that it is shut. Only one of them was there.",
	"gate_and_lamp": "A bar that lifts, and a man who walks there with a lamp. Neither is much use without the other.",
	"not_for_him": "Grandfather told Mother, so that Father would not hear it. Nobody thought of me.",
}

## The page after the ending: what became of what was carried. "home" if nobody left the lane that night.
const AFTER_THINGS := {
	"key": {
		"gate": "The key hung on a nail in every house we lived in after that. It never fitted any of them.",
		"home": "The key went back onto its nail. I looked at it more often than before."},
	"seeds": {
		"gate": "One of the seeds came up. Nobody can say yet whether it will be a tree.",
		"home": "Grandfather planted one of the seeds beside the old tree. One never knows, he said."},
	"pot": {
		"gate": "Mother carried the pot on her hip the whole way. There were always people round it.",
		"home": "Mother filled the pot again before she did anything else."},
	"blanket": {
		"gate": "The five of us slept under that blanket until the winter.",
		"home": "The blanket went back onto the bed. For a long time we all slept in one room."},
	"papers": {
		"gate": "Wherever somebody sat at a table and wrote, Father laid his papers down. Sometimes they were read.",
		"home": "Father put the papers back into the trunk. Not at the bottom any more."},
	"doll": {
		"gate": "The doll sat on top the whole way. She did not take up any room.",
		"home": "My sister told the doll everything that had happened. The way she told it, it was shorter."},
}

## What became of the people, as far as the child ever knew, and how it knew. First by what came of the
## child's words to them, then by where the child was. "any" stands for every ending.
const AFTER_PEOPLE := {
	"carter": {
		"wheels": {
			"gate": "The carter drove back and forth all day. I know it, because I sat beside him for a part of the way.",
			"any": "The carter waited on the open ground until it was light. The lampman told us who got on."},
		"waits": {"any": "The carter did not take the station road that Thursday. His sister was angry for a week. She told us so herself."},
		"road": {
			"gate": "The carter had been turned back at the station road. I had let him believe his own letter.",
			"any": "The carter set out by the station road. I had let him believe that it was open. I never heard how far he got."},
		"": {
			"gate": "The carter had been turned back at the station road. I could have asked the lampman for him.",
			"any": "The carter set out by the station road with the letter in his shirt. Nobody could tell me how far he got."},
	},
	"reader": {
		"door": {
			"door": "The man with the newspaper slept sitting up, behind her door. In the morning he read to us from last week.",
			"gate": "The man with the newspaper knocked at her door that night, low, and twice. She wrote it to Mother. The letter took months.",
			"any": "The man with the newspaper knocked at her door that night, low, and twice. We heard it from across the lane."},
		"gate": {
			"gate": "The man with the newspaper had come through an hour before us. He told me so by the carts.",
			"any": "The man with the newspaper was gone in the morning. The bar at the dyers' gate lay a little crooked."},
		"page": {"any": "On the bed in the shelter lay a front page with pencil across it: the road is shut, seen by a man who was there. People stopped and read it."},
		"sits": {
			"gate": "The man with the newspaper meant to sit still with his lamp out. I do not know whether he did.",
			"any": "The man with the newspaper sat alone with his lamp out. At first light we heard him cough."},
		"": {
			"gate": "The man with the newspaper had walked behind other people, and came out where we did.",
			"any": "I do not know where the man with the newspaper was that night. I had not told him anything that helped."},
	},
	"neighbour": {
		"sends": {"any": "The neighbour sent people to the dyers' gate all that week. She never said who had told her about it."},
		"warns": {"any": "The neighbour told everybody with a bundle that the road was shut. Some of them believed her."},
		"asks_him": {"any": "The neighbour had talked to Grandfather. Neither of them ever told us what she said."},
		"": {
			"door": "The neighbour oiled her hinge again the next morning.",
			"any": "The neighbour stood behind her door the whole night, in case somebody knocked low."},
	},
}
const AFTER_GRANDFATHER := "Grandfather had made up his mind to stay behind. That night nobody had to go, so he never had to say it aloud."

## How the last evening begins, after what Father was told in July.
const AUGUST_BEGINS := {
	"": "august_start",
	"station_road": "august_start_told_road",
	"road_shut": "august_start_told_shut",
	"quiet_door": "august_start_told_door",
	"dyers_gate": "august_start_told_gate",
	"lamp_man": "august_start_told_lamp",
	"line_known": "august_start_told_line",
	"no_one_moves": "august_start_told_nobody",
	"noise_passes": "august_start_told_noise",
}

## What Father and the others say in July when they are told one thing.
const TOLD := {
	"quiet_door": [["mother", "That was meant for my ears."], ["mother", "But keep it tied."]],
	"dyers_gate": [["father", "The bar lifts? I have walked past it all my life."], ["father", "Keep that one."]],
	"lamp_man": [["father", "A man with his own lamp. It is good to know one."]],
	"station_road": [["father", "Soldiers all along it? Then that is our way, if it comes to that."]],
	"line_known": [["father", "Decided? Then somebody might have told us."], ["grandfather", "Let them decide. The well stays where it is."]],
	"road_shut": [["father", "He was turned back himself? Then he is somebody who was there."], ["father", "I will not count on that road."]],
	"he_stays": [["father", "Is that so?"], ["grandfather", "We will talk about it when it is time."]],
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
	# Half of it was told to Father in July. He has kept it better than a knot.
	"dyers_gate_told": [
		["father", "You told me about that gate in July. I have not walked past it since without looking."],
	],
	"lamp_man_told": [
		["father", "You told me about that man in July. I know his face by now."],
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
	"station_road_told_shut": [
		["father", "You told me yourself that the lampman was turned back there."],
		["father", "The letter was true once. It got old on the way here."],
	],
	"road_shut": [
		["father", "That is true. And it is still true."],
		["father", "But a shut road is not a way out. It only saves us an hour."],
	],
	"he_stays": [
		["father", "Is that so?"],
		["grandfather", "I told her. I did not tell the child."],
		["father", "You taught me to count on the rows of these bricks. And now I am to count heads, and stop at four?"],
		["grandfather", "Somebody has to be here when you come back."],
		["father", "If we come back, we come back together."],
		["grandfather", "Then somebody else will have to carry my shoes. I took them out again."],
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
const LAST_WORDS := "The Punjab boundary was published on 17 August 1947. Lahore was in Pakistan. Amritsar was in India. Millions crossed in both directions."

const CROSSINGS := "Muslim families travelled west from East Punjab. Hindu and Sikh families travelled east from West Punjab. People were driven out of homes on both sides. Some of their neighbours helped them leave safely. Others took part in the violence."
const OTHER_WAYS := "The family, the two neighbourhoods and their registers are fictional. The times and distances of the journey are compressed. These are imagined memories."

const CREDITS: Array[String] = [
	"For the people who left, the people who stayed, and the people who kept their stories.",
	"The train timetable and individual journeys are fictional. Historical notes accompany the game.",
	"",
	"Cover illustration made with OpenAI image generation for this edition",
	"Background reading includes the Partition Museum, Amritsar and Delhi",
	"The figures use MakeHuman meshes, shapes and skeleton (CC0). The clothing, hair and fabrics were made for this game.",
	"The map uses Natural Earth data and Terrain Tiles with ETOPO1, GMTED2010 and SRTM (NOAA and U.S. Geological Survey).",
	"Set in Crimson Pro, Archivo Narrow, Source Sans 3, Noto Sans Gurmukhi and Noto Naskh Arabic (SIL Open Font License).",
	"“Four Knots” and “On the Parapet” made with OpenAI Sound. Built with Godot Engine.",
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
	"knock": "Go down low (Ctrl or C), then E: knock twice",
	"wait": "Stay still.",
	"pack": "E: take something, then lay it in the cloth on the bed",
	"passing_on": "You can tell each of them one thing that you have heard. They will ask how you know.",
	"keep": "Only what is tied into the handkerchief will still be there on the last night. (Tab)",
	"hour": "Nobody waits for you today. Listen for the station clock, look at it, or ask people.",
	"tie_in": "Tab: tie what you must not forget into the handkerchief",
	"sit": "E: sit down and wait. The time goes by faster than you think.",
	"click": "Look around with I J K L or click to use the mouse",
	"lighter": "The picture is simpler now, so that it moves more smoothly. (Esc, Settings: Picture)",
}
