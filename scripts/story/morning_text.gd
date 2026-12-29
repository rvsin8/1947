extends RefCounted
## Every word of 13 August: the morning on which the family wants to take the train to Mother's sister.
## The same rules hold as in script_text.gd: captions only, people go by their roles. The hints about
## keys are there, with all the others.

const Facts := preload("res://scripts/story/facts.gd")
const W := Facts.Part.WHAT
const C := Facts.Part.CAUSE
const T := Facts.Part.TIME

## What the child has to do, in the child's words.
const AIMS := {
	"mother_first": "Mother has something to tell you.",
	"mother_second": "Mother has one more thing to tell you.",
	"goodbyes": "Say goodbye in the lane. Be home when the clock strikes half past eight.",
	"tell": "The train leaves earlier than Father thinks. Tell him.",
	"find_out": "Father wants to know how the lampman knows. Find out.",
	"train": "The train leaves at twenty to nine. Be on it.",
	"grandfather": "Walk with Grandfather. He is slow.",
	"run": "Run to the train.",
	"aboard": "You are on the train. Stay by the door.",
	"alone_aboard": "You are on the train. Nobody else is here.",
	"get_off": "Father has got off. Get off too.",
	"wait_nearby": "Look for your family or wait on a bench.",
	"find_family": "Look for Mother or Father.",
	"clock": "Under the station clock. Stand there, and stand still.",
	"lost": "The train has gone, and nobody I know is here.",
	"father": "Father stayed behind. Look for him.",
	"go_along": "They are leaving for the station. Go with them.",
}

## Lines said openly, one after the other: who, words, and what the child learns from them.
const SCENES := {
	"night_before": [
		["narrator", "On Wednesday Mother woke me before the sun had come over the wall."],
	],
	"wake": [
		["mother", "Up, child. Today we go to my sister, until this is over."],
		["sister", "On the train?"],
		["father", "On the train. It leaves at twenty past nine.", "train_late", W],
		["father", "The clerk at the window told me so himself.", "train_late", C],
		["grandfather", "In my day, people went to the station the evening before."],
		["mother", "Say goodbye in the lane. When the clock strikes half past eight, you are back here."],
		["mother", "But come to me first. There are two things that you have to know."],
	],
	# Mother's two things.
	"meeting": [
		["mother", "If we lose each other: go under the station clock. Stand there, and stand still.", "meeting", W],
		["child", "And if nobody comes?"],
		["mother", "Somebody comes. I was lost there myself once, and that is where they found me.", "meeting", C],
		["mother", "I was as old as you are now.", "meeting", T],
	],
	"aunt_house": [
		["mother", "And the other thing: my sister has moved. Quilt-makers' lane, the third door.", "aunt_house", W],
		["mother", "I have stood in front of it myself. A small tree is growing out of the wall.", "aunt_house", C],
		["child", "When was that?"],
		["mother", "In the spring. Your father has never been there. Now two of us know it.", "aunt_house", T],
		["mother", "Tie it in, if you have a corner free."],
	],
	# Father, before he knows better.
	"father_when": [
		["child", "When did the clerk tell you?"],
		["father", "Last Wednesday. Why?", "train_late", T],
	],
	"tell": [
		["child", "The train leaves at twenty to nine."],
		["father", "At twenty past. Who says twenty to?"],
	],
	"tell_lampman": [
		["child", "The lampman. He hung the lamp on its last carriage himself."],
	],
	"tell_board": [
		["child", "I do. I have read it on the board, at the station."],
	],
	"tell_keeper": [
		["child", "The shopkeeper. The lampman told him."],
	],
	"tell_unsure": [
		["child", "The lampman. I did not hear how he knows."],
	],
	"since": [
		["father", "And since when is that so?"],
		["child", "Since Monday."],
		["father", "Mine is a week old."],
	],
	"since_board": [
		["father", "And when was that?"],
		["child", "This morning. Just now."],
		["father", "Mine is a week old."],
	],
	"since_unknown": [
		["father", "And since when is that so?"],
		["child", "I did not hear that."],
	],
	"believed": [
		["father", "If he is wrong, we sit on the platform for an hour. If I am wrong, we sit here."],
	],
	"believed_board": [
		["father", "If the board is wrong, we sit on the platform for an hour. If I am wrong, we sit here."],
	],
	"goes_ahead": [
		["father", "I will go ahead and hold our places. Your mother follows with the little one."],
		["father", "And you? Do you come with me, or with her?"],
	],
	"with_father": [
		["father", "Then stay close to me. I cannot carry this and look round for you."],
	],
	"with_mother": [
		["father", "Good. Then I know where you are."],
	],
	"goes_now": [
		["father", "Then every minute counts. I run ahead and hold the door. Come with your mother!"],
	],
	"too_late_told": [
		["father", "What did it strike last?"],
		["mother", "Half past eight. A while ago."],
		["father", "Then run. All of you, run."],
	],
	"half": [
		["father", "Then it is half a thing."],
		["father", "I cannot chase an old man and a small child through the lane for half a thing."],
	],
	"half_again": [
		["father", "You have told me that. How does he know it, and since when?"],
	],
	"asks_him": [
		["father", "Is he? Then I will."],
	],
	"finds_out": [
		["father", "Do that. And come back before half past eight."],
	],
	"father_asks": [
		["father", "The child says: twenty to nine."],
		["lampman", "Then the child has good ears. I hung the lamp on it myself.", "train_lamp", C],
		["father", "The clerk told me twenty past."],
		["lampman", "The clerk sits at a window. I walk along the train. Since Monday it is twenty to.", "train_lamp", T],
	],
	"tell_mother": [
		["child", "The train leaves at twenty to nine."],
		["mother", "Tell your father. He is the one who stood at that window."],
	],
	"brings_word": [
		["father", "It is twenty to nine, not twenty past. We go."],
	],
	"nobody_there": [
		["father", "There is nobody in the shelter. Now I have been running after half a thing myself."],
	],
	"gives_key": [
		["father", "Here is my key. The water jar is to be filled, even if nobody drinks from it."],
		["neighbour", "And when do I give it back to you?"],
		["father", "When it is over."],
		["neighbour", "I did not ask what for. I asked when."],
	],
	# Grandfather and his shoes.
	"shoes_found": [
		["narrator", "Grandfather's shoes. They stood under the bed, behind the jar, side by side."],
	],
	"shoes": [
		["child", "I have found your shoes, Grandfather."],
		["grandfather", "So you have. Put them down there. I will come."],
	],
	"shoes_known": [
		["child", "I have found your shoes. You put them there yourself. You want to stay."],
		["grandfather", "I walk slowly, child. A train does not wait for somebody like me."],
		["child", "Then we start now, and I walk slowly too."],
		["grandfather", "Give them here."],
	],
	"why_stays": [
		["child", "Do you want to stay here, Grandfather?"],
		["grandfather", "I want to find my shoes. One thing after the other."],
	],
	"sun_on_bed": [
		["grandfather", "We never needed the big clock."],
		["grandfather", "When the sun lies on the whole of your bed, it is half past eight."],
	],
	"rises": [
		["grandfather", "Well. Let us see who gets tired first."],
	],
	# The two ends of the lane.
	"goodbye_neighbour": [
		["neighbour", "So it is today."],
		["neighbour", "Here, bread for the way. Do not open it before the train is moving."],
		["neighbour", "Your grandfather has asked me to look in on him tonight. Why does he ask that, if he is going with you?", "he_stays", W],
	],
	"read_paper": [
		["reader", "Hold that side. We begin at the top."],
	],
	"read_paper_end": [
		["narrator", "We read the whole page, and then the back of it. When I looked up, the shadow had left the wall."],
	],
	"top_end": [
		["narrator", "It hummed, and leaned over, and lay down. I had not heard anything else."],
	],
	"vats_end": [
		["narrator", "Blue comes out of the vat green. It turns blue only in the air. I looked at that for a long time."],
	],
	"engine": [
		["driver", "That rod from the cylinder turns the middle wheel. See the one that joins all three?"],
	],
	"engine_quiet": [
		["narrator", "A drop of oil hung from the rod on the middle wheel. I wanted to see it fall."],
	],
	"engine_end": [
		["narrator", "I counted the spokes of all the wheels. When I looked round, other people were standing there."],
	],
	# The station.
	"board": [
		["narrator", "AMRITSAR 8.40. Somebody had wiped out the old number with a sleeve. One could still see it: 9.20.", "train_board", W],
	],
	"window_shut": [
		["narrator", "The shutter was down. Behind it, somebody was counting, and then counting again."],
	],
	# On the platform.
	"father_in": [
		["father", "Here. Five places, and one bundle to hold them all."],
	],
	"father_in_child": [
		["father", "There you are. Stay here by the door, and keep a foot on the bundle."],
	],
	"mother_in": [
		["mother", "Here we are. The little one gets the window."],
	],
	"father_looks": [
		["mother", "There you are! Your father is out there, looking for you. Stay here now!"],
	],
	"where_child": [
		["mother", "Is the child not with you?"],
		["father", "I thought: with you."],
		["father", "Stay here, both of you. I will look."],
	],
	"no_room": [
		["mother", "There is no room for three here. Your father is one carriage further on. Run!"],
	],
	"grandfather_in": [
		["grandfather", "A bench. Good. I have earned it."],
	],
	"found": [
		["father", "There you are. Do not say anything. Run."],
	],
	"stay_in": [
		["father", "Stay in! If you get out, we lose the places. I will bring the child on the next one."],
	],
	"father_off": [
		["father", "They are not here. Out, child. We do not leave without them."],
	],
	"father_off_alone": [
		["father", "They are not coming. Then I am not going either."],
	],
	# Twenty to nine, on the train.
	"leaves_five": [
		["mother", "One, two, three, four, five."],
		["sister", "The station is going away."],
		["father", "No. We are."],
		["grandfather", "Somebody will have to water that tree."],
	],
	"leaves_four": [
		["father", "Where is he? He said that he would come behind us."],
		["mother", "He was not looking for his shoes."],
		["father", "You knew it?"],
		["mother", "He told me on Sunday. I was to tell you when the train was moving."],
	],
	"leaves_apart": [
		["child", "Where are Mother and the little one?"],
		["father", "One carriage further on. I saw them get in."],
		["child", "And how many are we, then?"],
		["father", "As many as we were at home. I am counting through a wall."],
	],
	"leaves_apart_four": [
		["child", "Where are Mother and the little one?"],
		["father", "One carriage further on. I saw them get in."],
		["child", "And Grandfather?"],
		["father", "He said that he would come behind us."],
		["narrator", "He looked at the platform until there was no platform any more."],
	],
	"woman_asks": [
		["woman", "Who are you with, child?"],
	],
	"leaves_alone": [
		["narrator", "It began so softly that I thought it was the platform that was moving."],
		["woman", "And where do you want to go, all by yourself?"],
	],
	"leaves_with_him": [
		["grandfather", "Where are the others?"],
		["child", "I thought that they were coming."],
		["grandfather", "And I thought that I was staying. Now look at us."],
	],
	"knows_house": [
		["child", "Quilt-makers' lane, the third door. A small tree is growing out of the wall."],
		["woman", "Somebody has taught you that well."],
	],
	"half_knows_house": [
		["child", "To my mother's sister. There is a tree in the wall."],
		["woman", "There are many walls in that town, child."],
	],
	"no_house": [
		["child", "To my mother's sister."],
		["woman", "And where does she live?"],
		["narrator", "I did not know. Mother had wanted to tell me, and I had already been out of the door."],
	],
	"jumped": [
		["narrator", "The platform was harder than it looked. Both my knees had something to say about it."],
	],
	# Nobody got away.
	"missed": [
		["father", "Where is it?"],
		["porter", "Which one? Amritsar? That left at twenty to nine."],
		["father", "The clerk told me twenty past."],
		["porter", "When was that?"],
		["father", "Last Wednesday."],
		["porter", "Since Monday it is twenty to. It is written on the board."],
		["mother", "And the next one?"],
		["porter", "When there is one, it will be written there too."],
	],
	"missed_knew": [
		["child", "I did not tell you."],
		["mother", "What did you not tell us?"],
		["narrator", "I had known it. I had meant to go home at once."],
	],
	"missed_half": [
		["child", "I told you."],
		["father", "Yes. And I asked for the other half of it."],
	],
	"missed_late": [
		["father", "That was it."],
		["mother", "How much was it?"],
		["father", "Three minutes. Perhaps four."],
		["mother", "Then now we know how much that is."],
	],
	"missed_at_home": [
		["father", "It had left before we were out of the door. Since Monday it goes at twenty to nine."],
		["mother", "The clerk was right. He was only right a week ago."],
	],
	"missed_grandfather": [
		["grandfather", "Back already?"],
		["father", "You said that you would come behind us."],
		["grandfather", "I was coming. Slowly."],
	],
	"missed_night": [
		["narrator", "We unpacked the bread, and the blankets. Nobody unpacked the rest."],
	],
	# Father and the child are left.
	"left_two": [
		["father", "There you are."],
		["child", "Where are they?"],
		["father", "On the train. I called to your mother that I had you by the hand."],
		["child", "But you did not."],
		["father", "She would have got off, with the little one, and nobody would sit on that train now."],
		["father", "Here. Give me your hand. Now it is true. I only said it too early."],
	],
	"left_two_beside": [
		["child", "They are going without us."],
		["father", "They are going. That is the part of it that counts."],
		["father", "Your mother has hold of the little one, and I have hold of you. Nobody is alone."],
	],
	"left_house_known": [
		["father", "I know that town. I do not know the house."],
		["child", "Quilt-makers' lane, the third door. A small tree is growing out of the wall."],
		["father", "Then they are not lost. They are only not here."],
	],
	"left_house_half": [
		["father", "I know that town. I do not know the house."],
		["child", "There is a tree in the wall."],
		["father", "A tree is something. A lane would be more."],
	],
	"left_house_never": [
		["father", "I know that town. I do not know the house."],
		["child", "Mother wanted to tell me. I had already gone out."],
		["father", "Then we will ask. We will ask everybody."],
	],
	# The child is left, and nobody has noticed.
	"alone_after": [
		["narrator", "I ran as far as the platform goes. Then I stood there. Everybody whom I knew was on it."],
	],
	"alone_away": [
		["narrator", "I heard it go. I counted who was on it, and I had counted everybody."],
	],
	"he_is_there": [
		["grandfather", "You are here."],
		["child", "They have left without me."],
		["grandfather", "Then somebody has counted wrong. Your father cannot bear that. He will come back."],
		["grandfather", "He will look where it was agreed that he looks. Was something agreed?"],
	],
	"clock_forgotten": [
		["narrator", "Mother had told me what to do if we lost each other. I had been thinking of something else."],
	],
	"found_clock": [
		["father", "There you are. Under the clock."],
		["child", "I stood still."],
		["father", "At the first halt I ran along the train and counted. Your mother had counted too."],
		["father", "Each of us had thought that you were with the other one."],
		["father", "They went on, and I walked back along the line. It is not far. It only takes long."],
	],
	"found_home": [
		["father", "There you are. I was at the station first. Under the clock."],
		["child", "I did not think of the clock."],
		["father", "At the first halt we counted. Each of us had thought that you were with the other one."],
		["father", "They went on, and I walked back along the line. Is there water?"],
	],
	"found_street": [
		["father", "There you are."],
		["father", "I have asked eleven people for a child. All of them had seen one."],
		["father", "Each of us had thought that you were with the other one. Your mother and the little one went on."],
	],
	"found_evening": [
		["father", "There you are. I have been round the whole town, and you were in it all the time."],
		["father", "Each of us had thought that you were with the other one. Your mother and the little one went on."],
	],
}

## What the child can answer or ask: [name of the answer, words].
const REPLIES := {
	"with_whom": [["father", "With you."], ["mother", "With Mother."]],
	"half": [["ask_him", "Ask him yourself. He is in the shelter."], ["find_out", "Then I will find out."]],
	"who_with": [["coming", "They are coming."], ["carriage", "They are in the next carriage."], ["nobody", "With nobody."]],
	"lampman": [["train", "When does the train to Amritsar leave?"], ["bye", "I only want to say goodbye."]],
	"lampman_more": [["how", "How do you know that?"], ["since", "Since when is that so?"], ["thanks", "Thank you."]],
	"keeper": [["train", "When does the train to Amritsar leave?"], ["bye", "I only want to say goodbye."]],
	"reader": [["time", "What time is it?"], ["train", "When does the train to Amritsar leave?"], ["read", "What does it say today?"], ["bye", "I only want to say goodbye."]],
	"teaman": [["time", "What time is it?"], ["train", "When does the train to Amritsar leave?"], ["bye", "Nothing, thank you."]],
	"father": [["train", "The train leaves at twenty to nine."], ["when", "When did the clerk tell you?"], ["nothing", "Nothing, Father."]],
	"grandfather": [["stay", "Do you want to stay here?"], ["shoes", "Where did you last have your shoes?"], ["nothing", "Nothing, Grandfather."]],
}
const SHOES_REPLY: Array = ["found", "I have found your shoes."]

## What people say to that.
const ANSWERS := {
	"woman_coming": ["woman", "Then they had better come now."],
	"woman_carriage": ["woman", "That is what I would say too, if I were alone."],
	"woman_nobody": ["woman", "Then sit down here by me. That looks better."],
	"lampman_train": ["lampman", "At twenty to nine."],
	"lampman_how": ["lampman", "I hung the lamp on its last carriage myself."],
	"lampman_since": ["lampman", "Since Monday. Before that it was twenty past."],
	"lampman_thanks": ["lampman", "Are your people taking it? Then tell them today, and not tomorrow."],
	"lampman_bye": ["lampman", "Going away? Then I will say good night to you. It is the right hour for me."],
	"keeper_train": ["keeper", "At twenty to nine, the lampman says. I only sell matches."],
	"keeper_ask": ["keeper", "How he knows that? Ask him. He is over in the shelter, with his feet up."],
	"keeper_gone": ["keeper", "How he knows that? Ask him. But he has gone home, and he sleeps like a stone."],
	"keeper_unknown": ["keeper", "In the morning. It always leaves in the morning."],
	"keeper_bye": ["keeper", "Your father paid yesterday what he owed. Everybody is paying what they owe. I do not like it."],
	"reader_time": ["reader", "It is %s. This watch loses a little."],
	"reader_train": ["reader", "At twenty past nine. It is printed here, on the back. This is the paper from the first of the month."],
	"reader_bye": ["reader", "Then read me something out of your letters, when you come back."],
	"teaman_time": ["teaman", "Look up, child. It is hanging over your head. It is %s."],
	"teaman_train": ["teaman", "I sell tea. The board in the hall says when, and the train says whether."],
	"teaman_bye": ["teaman", "Everybody drinks standing today. Nobody wants to be the one who was sitting."],
	"father_nothing": ["father", "There is time. But there is never as much of it as one thinks."],
	"grandfather_shoes": ["grandfather", "On my feet. That was on Sunday."],
	"grandfather_nothing": ["grandfather", "I will come behind you. I only have to find my shoes."],
}

## Said by people who have nothing to ask, one line after the other, then the last again.
const CHATS := {
	"carter": ["Tomorrow I drive. My sister has been ready since Sunday.", "A train goes without you. A bullock waits. That is all that I have to say about trains."],
	"sister": ["Does my aunt know that we are coming?", "I have packed everything. It is one doll."],
	"sister_no_doll": ["Does my aunt know that we are coming?", "I have packed everything. It was not much."],
	"mother": ["Three jars, two quilts, one of you. I am counting.", "Be here when it strikes half past."],
	"mother_knows": ["Twenty to nine. Do not make me count you twice."],
	"father_knows": ["Twenty to nine. I will be at the train."],
	"grandfather": ["I will come behind you. I only have to find my shoes.", "They were here on Sunday."],
	"grandfather_walks": ["I am walking. This is what it looks like.", "I have not come this way since the spring. The road has got longer."],
	"neighbour": ["Go, child. I do not like long goodbyes. I live opposite.", "I will look in on the house. And on whoever is in it."],
	"woman": ["We have been here since yesterday. One does not ask when it leaves. One stands where the door will be.", "Where are your people? Yes. That is what everybody here says."],
	"lampman_walks": ["Not now, child. I have been on my feet all night."],
	"grandfather_left": ["Sit down, or go and look. Both are waiting.", "I have been left behind before. One gets something done."],
	"mother_goes": ["Walk where I can see you.", "Hold on to the bundle, and do not talk."],
	"father_goes": ["Come. Talking can wait. The train cannot."],
	"sister_goes": ["She is holding my hand too tight."],
}

## Said in passing, to nobody in particular or across the lane.
const CALLS := {
	"look_out": ["mother", "Do not go too far, child!"],
	"time": ["mother", "Child! It is time! Come home!"],
	"time_again": ["mother", "Child! Where are you?"],
	"come": ["mother", "There you are. Take that end of the bundle, and come."],
	"ran_ahead": ["mother", "The child will have run ahead. The child always runs ahead."],
	"behind": ["grandfather", "Go on. I will come behind you. I only have to find my shoes."],
	"silent": ["narrator", "Mother looked at him for a long time. Then she picked up the bundle."],
	"sets_out": ["father", "Half past eight has struck. We go. We will be there in good time."],
	"arrives": ["sister", "Is that ours?"],
	"arrives_father": ["father", "Ours leaves at twenty past nine. It will stand there for an hour yet."],
	"calls_child": ["father", "Have you seen a child? So tall. Barefoot."],
	"hurry": ["father", "Come! Come!", "Quick, child! It will not wait.", "Here! To me!"],
	"waits_for_him": ["grandfather", "Go slowly. I am right behind you, and behind is a long way."],
	"hears_it_go": ["father", "There goes one."],
}

## The town itself, as the child hears it.
const HEARD := {
	"strikes_once": "The station clock strikes. Once.",
	"strikes": "The station clock strikes %s.",
	"train_comes": "A train comes in. One hears it in the whole lane.",
	"handbell": "Down at the station somebody is ringing a handbell.",
	"whistle": "The train whistles, long.",
	"leaves": "It is leaving.",
}

## Talks among others. `open`: nobody minds the child hearing them.
const TALKS := {
	"morning_train": {
		"people": ["lampman", "keeper"],
		"open": true,
		"lines": [
			["keeper", "You look like a man who has not been to bed."],
			["lampman", "The morning train leaves at twenty to nine now.", "train_lamp", W],
			["keeper", "The one to Amritsar? That was twenty past, always."],
			["lampman", "I hung the lamp on its last carriage myself.", "train_lamp", C],
			["keeper", "And since when is that so?"],
			["lampman", "Since Monday.", "train_lamp", T],
			["keeper", "Does anybody know that?"],
			["lampman", "It is written on the board. But who reads a board?"],
		],
	},
}

## What the child thinks once two things have come together.
const THOUGHTS := {
	"two_times": "Father says twenty past nine. The lampman says twenty to. Only one of them was at the train.",
	"board_time": "Father says twenty past nine. The board says 8.40. And the board is right here.",
	"he_stays": "He is not looking for his shoes at all.",
	"train_in": "That is our train. It is standing there already.",
}

## Asked by Father on 14 August, when the train was missed: what is added before the evening begins.
const AUGUST := {
	"nobody": [
		["father", "Yesterday I had the right train and the wrong hour."],
	],
	"knew": [
		["mother", "Yesterday you knew something, child, and did not say it. Do not do that today."],
	],
	"half": [
		["father", "Yesterday you brought me half a thing, child, and it was the right half."],
		["father", "I will not make that mistake twice."],
	],
	"late": [
		["mother", "Yesterday we were three minutes late."],
		["father", "Then we were still thinking in minutes."],
	],
}
## With that, half a thing is enough for him on the last night.
const HALF_WILL_DO := ["father", "Yesterday I sent you away for that. Go on. I am listening."]

## What becomes of the morning's knots on 14 August.
const STILL_TIED := {
	"train_late": [["father", "That was the clerk. Untie it. It has cost us enough."]],
	"train_lamp": [["father", "That was so. Yesterday, at twenty to nine."]],
	"train_board": [["father", "That was so. Yesterday, at twenty to nine."]],
	"meeting": [["mother", "The road there is shut. Tonight we lose nobody, because nobody lets go."]],
	"aunt_house": [["mother", "Leave that one tied. We will need it, once there is a train again."]],
}

## The last pages, by what became of the family at twenty to nine.
const ENDS := {
	"five": {
		"title": "FIVE",
		"text": "Mother counted us at every halt. It always came out the same.\n\nIn an open field the train stood still for two hours, and nobody said why. In the evening there were lamps, and a platform, and five of us on it.",
	},
	"four": {
		"title": "FOUR",
		"text": "Mother counted us at every halt. It always came out the same, and it was always one too few.\n\nHe had said that he would come behind us. Father stood at the window until it was dark, and looked back.",
	},
	"two": {
		"title": "TWO AND TWO",
		"text": "Two of us were on the train, and two of us stood on the platform. Nobody had chosen it. There had only been a time, and it was over.\n\nOn Sunday there was a line between them and us.",
	},
	"found": {
		"title": "COUNTED TWICE",
		"text": "Father had counted, and Mother had counted, and both had come out right, because each of them had counted me for the other.\n\nOn Sunday there was a line between them and us.",
	},
	"alone": {
		"title": "ONE",
		"text": "Nobody had taken me by the hand and put me on that train. I had only wanted to look inside.\n\nIn the evening it stopped, and everybody got off, and everybody was met by somebody, or said so.",
	},
	"with_him": {
		"title": "THE OLDEST AND THE CHILD",
		"text": "The two of us who should have been last were the first to arrive.\n\nHe told everybody in the carriage that he was looking after me. I told them that I was looking after him.",
	},
	"missed": {
		"title": "THE EMPTY PLATFORM",
		"text": "",
	},
}
## In this order they are counted.
const ALL_ENDS: Array[String] = ["five", "four", "two", "found", "alone", "with_him", "missed"]

## The page after it: how it went on for everybody, by what the child knew and had done.
const AFTER := {
	"house_told": "Quilt-makers' lane, the third door. The tree in the wall had grown. My aunt said that we must have smelled the bread.",
	"house_never": "Mother knew the way to the third door in her sleep. She said afterwards that she had wanted to teach it to me.",
	"left_house_tied": "I was the only one of us who knew the lane, the door and the tree. In September we stood in front of it, and my sister opened.",
	"left_house_loose": "In September we crossed. I knew that there was a tree in the wall, and Father asked for a tree. It took us eleven days.",
	"left_house_never": "In September we crossed. Neither of us knew the house. Father asked in every lane, until somebody said: the one with the tree? It was November.",
	"alone_tied": "I said the lane, the door and the tree to everybody who asked, until somebody took me there. My aunt counted me, and looked behind me for the others.",
	"alone_loose": "I looked for a tree in a wall for nine days. The woman with the trunk looked with me. Then we found it.",
	"alone_never": "I could not say where I belonged. I was put on a list. Somebody read the lists aloud, every evening. On the nineteenth evening it was me.",
	"alone_family": "The others came in September, on foot. For a time Mother counted us every evening before she put out the light.",
	"him_family": "The others came in September, on foot. When Grandfather made room for them on the cot, his feet were shaking.",
	"him_house_loose": "I knew that there was a tree. He knew how to ask. On the second evening we stood in front of it.",
	"him_house_never": "Grandfather did not know the house either. But he sat down on the steps of the station, and told everybody whose father he was. On the third day somebody knew us.",
	"him_house_tied": "I knew the way, and he knew how to knock.",
	"stayed_seen": "The neighbour had looked in on Grandfather that evening, and on the next, when it was loud. She wrote it to us in October. He had come through, behind her door.",
	"stayed_unseen": "We wrote four cards to Grandfather. In November one of them came back. Somebody had written on it: not here.",
	"stayed_with_us": "Grandfather had found his shoes when we came home. They were on his feet. Nobody said anything about it.",
	"walked": "Grandfather wore those shoes until there was nothing left of them. Then he put them under his bed.",
	"nearly": "Grandfather had got as far as the road. He heard it leave, he told us later, and he was not even angry.",
	"bread": "The bread was still warm in the middle. We ate it after the first bridge, when the train was moving, as she had said.",
	"bread_apart": "There had been bread for all five of us. On the train I kept thinking how it must be going cold.",
	"bread_left": "Father and I ate the neighbour's bread on the steps of the station. It had been meant for five.",
	"clock": "Under the clock somebody was always standing. I have seen that ever since, in every station.",
	"clerk": "Father never again asked anybody for the time without asking when they had last looked.",
	"last_halt": "For years Father woke at night and counted us. He was satisfied only when he had done it twice.",
	"lost_time": "I have worked it out since. %s minutes of that morning went into looking at things that turn.",
}

## The line about the train in "Afterwards", when it was missed and the story went on.
const AFTER_MISSED := {
	"nobody": "The train of Wednesday had left at twenty to nine. We never found out who sat in our places.",
	"knew": "I had known when that train would leave, and I had not said it. I say it now, whenever I know something.",
	"half": "Father told everybody that I had known the time of that train. He never said that he had not believed me.",
	"late": "We had missed that train by three minutes. For a long time I was angry with them, one after the other.",
}

const OTHER_MORNINGS := "A morning can go in seven ways. You have lived through %s of them."
