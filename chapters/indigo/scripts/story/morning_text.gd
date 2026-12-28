extends RefCounted
## Every word of 13 August: the morning on which the family wants to take the train to Mother's sister.
## The same rules hold as in script_text.gd: captions only, people go by their roles. The hints about
## keys are there, with all the others.

const Facts := preload("res://scripts/story/facts.gd")
const W := Facts.Part.WHAT
const C := Facts.Part.CAUSE
const T := Facts.Part.TIME

## The search in Amritsar after Father stays behind in Lahore.
const HOUSE_SEARCH := {
	"tied": ["“I had a knot for it. Quilt-makers’ lane, third door. A tree growing out of the wall.”", "September", "“My little sister opened the door.”"],
	"loose": ["“I could remember the tree growing out of the wall. So Father asked for a tree.”", "Eleven days", "“Eleven days of asking. After that I could have shown you every tree in Amritsar.”"],
	"never": ["“I went out before Mother could tell me. Father asked in one lane, then the next.”", "November", "“We’d crossed in September. In November somebody finally said, ‘The one with the tree?’”"],
}

## Father walks back to Lahore after the first halt.
const RETURN := {
	"waited": "“I stood under the clock. When he came back I told him I’d stood still. As if I’d done something very difficult.”\n“Had you?”\n“Yes.”",
	"moved": "“I waited under the clock, then went looking. For years after, I’d turn round to see if the person I wanted was standing where I’d been.”",
	"found": "“He got off at the first halt and walked back along the line. For years he’d wake up at night and count us twice.”",
}

const WATCH_REPLY := ["child", "I thought you might see them first."]

## What the child has to do, in the child's words.
const AIMS := {
	"watch_door": "She’s watching this door. Look towards the other one.",
	"watching": "Watch for your family at the far door.",
	"mother_first": "Mother has something to tell you.",
	"mother_second": "Mother has one more thing to tell you.",
	"goodbyes": "Say goodbye in the lane. Be home when the clock strikes half past eight.",
	"tell": "The train leaves earlier than Father thinks. Tell him.",
	"find_out": "Father wants to know how the lampman knows. Find out.",
	"train": "The train leaves at twenty to nine. Be on it.",
	"grandfather": "Walk with Grandfather. He is slow.",
	"run": "Run to the train.",
	"aboard": "You are on the train. Stay by the door.",
	"alone_aboard": "You are on the train. Can you see your family?",
	"get_off": "Father has got off. Get off too.",
	"gone": "The train has gone.",
	"trail": "Look past the steps, through the hall to the platform.",
	"alongside": "Mother has found you. Walk with her to the train.",
	"clock": "Under the station clock. Stand there, and stand still.",
	"lost": "The train has gone, and nobody I know is here.",
	"father": "The train has gone. Father is still here somewhere.",
	"home": "Go home with them.",
}

## Lines said openly, one after the other: who, words, and what the child learns from them.
## A game with the rims of the two cups. The words let a child play without sound.
const SIGNALS := {
	"ours": {
		"seat": "I played our four taps on the wooden seat. I left the spaces just as long as we had at home.",
		"answer": "I knew it was you before the last one.",
		"night": "Four taps on the inside of my wrist. She remembered the spaces too.",
	},
	"rain": {
		"callout": "Three drops. Then the big one off the roof.",
		"delays": [0.0, 0.17, 0.17, 0.62],
		"seat": "I tapped the rain on the wooden seat. Three drops, then the big one.",
		"answer": "You missed the drop that goes down your neck.",
		"night": "Three quick taps on my wrist. I waited for the big drop, and there it was.",
	},
	"feet": {
		"callout": "Two steps. Wait for Grandfather. Two more.",
		"delays": [0.0, 0.24, 0.82, 0.24],
		"seat": "On the seat I tapped two steps. Wait for Grandfather. Two more.",
		"answer": "Slower. His shoes are loose.",
		"night": "Two steps on my wrist. A long wait for Grandfather. Two more.",
	},
}

const WINDOW_LINES := {
	"stop": ["narrator", "The wheels stopped. No platform. A hand came up between the bars."],
	"platform": ["passenger", "Someone said we were at Amritsar. Where’s the platform?"],
	"mother": ["father", "Ask if they can see your mother's carriage."],
	"father": ["child", "I keep thinking I can hear my father."],
	"fingers": ["passenger", "Mind your fingers. The bolt sticks."],
	"hand": ["outside", "There’s a little hand at the bars. I can’t see her face."],
	"carriage": ["father", "Tell her we’re one carriage back. Please."],
	"voice": ["narrator", "I heard the woman call down the length of the train."],
	"question": ["outside", "Ask him who pulls the train."],
	"engine": ["child", "The engine?"],
	"buffaloes": ["outside", "Two buffaloes. He’ll tell you one of them stops to eat. That’s why we’re always late."],
	"name": ["child", "What shall I call out?"],
	"bittu": ["outside", "Bittu. Tell him I am going to the front."],
	"crowd": ["narrator", "A woman climbed in. In the crush I lost my place by the window."],
	"boat": ["outside", "A blue shirt. I stitched a little boat on the pocket. Will you look with me?"],
	"windows": ["narrator", "We passed his name from window to window. Then the hand was gone."],
	"moving": ["narrator", "The floor tugged at my feet. We were moving again."],
}

const WINDOW_REQUEST := "Darwaza kholo. Open the door. My boy got in at the front."

const SCENES := {
	"breakfast": [
		["sister", "Don't eat that bit. It's got a face."],
		["narrator", "Two burnt spots and a blister. I ate the nose."],
		["sister", "Now he can't smell his breakfast."],
		["mother", "If you're going to drum on the cups, at least finish the roti."],
	],
	"crumbs": [
		["narrator", "She picked up the last crumb with a wet finger."],
		["sister", "If I do that and you can't see me, you'll know it's me."],
	],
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
	"clock_reunion": [
		["sister", "I counted seven cups. Then he poured another."],
		["mother", "Let me feel your hand a minute. There. Come."],
	],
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
	"tell_both": [
		["child", "The shopkeeper told me the time. I heard the lampman say he hung the lamp himself."],
	],
	"date_keeper": [
		["child", "The shopkeeper told me the time. I heard the lampman say since Monday."],
	],
	"date_lampman": [
		["child", "The lampman said twenty to nine. Since Monday."],
	],
	"missing_reason": [
		["father", "Monday. That’s after I spoke to the clerk. How does he know?"],
		["child", "That part I missed."],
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
		["child", "This morning. I could still see the old time underneath."],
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
	"shelter_confirmed": [
		["father", "He said twenty to nine. Since Monday. He hung the lamp himself."],
		["child", "Did you tell him I had it right?"],
		["father", "He told me."],
	],
	"tea_skin": [
		["narrator", "I held my breath. The skin on the tea moved again."],
	],
	"shelter_shared": [
		["father", "His cup was there. A skin on the tea."],
		["child", "I saw it move too."],
		["father", "For a moment I thought he was blowing on it."],
	],
	"shelter_empty": [
		["father", "His cup was there. A skin on the tea."],
		["child", "Did you wait?"],
		["father", "Long enough to see it wrinkle in the wind."],
	],
	"nobody_there": [
		["father", "There is nobody in the shelter. Now I have been running after half a thing myself."],
	],
	"gives_key": [
		["father", "Here is the key. The water jar is to be filled, even if nobody drinks from it."],
		["neighbour", "And when do I give it back to you?"],
		["father", "When it is over."],
		["neighbour", "I did not ask what for. I asked when."],
	],
	# Grandfather and his shoes.
	"hide_again": [
		["sister", "Come down low. Like when we hid from Grandfather."],
	],
	"feet_again": [
		["child", "He found us by our feet."],
		["sister", "Now I’ve found his."],
	],
	"point_shoes": [
		["sister", "Under his bed. Look behind the jar."],
	],
	"platform_feet": [
		["sister", "Put your feet next to mine."],
		["child", "Like when we hid?"],
		["sister", "Leave them sticking out. Then we’re easy to find."],
	],
	"feet_aboard": [
		["sister", "I can’t see your face when everybody stands up."],
		["child", "How did you find me?"],
		["sister", "You’ve got one little toe that sits on top of the next one."],
	],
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
		["driver", "That rod pulls. The other one only goes along with it."],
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
	"watched_both_ends": [
		["woman", "I watched right to the end of the platform."],
		["child", "So did I."],
		["woman", "Come sit on my trunk. Where shall we go when we get down?"],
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
		["father", "I was the one who bought the tickets. I could have looked again."],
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
	"ask_house": [
		["father", "I know that town. I do not know the house."],
	],
	"hand_house": [
		["narrator", "I put the knot between his finger and thumb."],
		["child", "Quilt-makers’ lane. Count the doors."],
		["father", "One. Two."],
		["child", "Three. With a tree growing out of the wall."],
		["father", "Keep your hand there. Let me say it back to you."],
		["father", "Quilt-makers’ lane. Third door. A tree in the wall."],
	],
	"left_house_known": [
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
	],
	"passing_clock": [
		["child", "I knew your shoes."],
	],
	"left_clock": [
		["child", "I waited. Then I thought you might be looking for me."],
		["father", "I was."],
	],
	"kept_waiting": [
		["child", "I stood still."],
	],
	"father_counted": [
		["father", "At the first halt I ran along the train and counted. Your mother had counted too."],
		["father", "Each of us had thought that you were with the other one."],
		["father", "They went on, and I walked back along the line. It is not far. It only takes long."],
	],
	"found_home": [
		["father", "There you are. I was at the station first. Under the clock."],
	],
	"came_home": [
		["child", "I thought you’d come home."],
	],
	"father_thirsty": [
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
	"breakfast": [["rain", "Tap the rain on the roof."], ["feet", "Tap the way Grandfather walks."], ["ours", "Make up our own four taps."]],
	"with_whom": [["father", "With you."], ["mother", "With Mother."]],
	"half": [["ask_him", "Ask him yourself. He is in the shelter."], ["find_out", "Then I will find out."]],
	"trunk_seat": [["sit", "Can I sit by the window?"], ["stand", "I want to keep looking."]],
	"who_with": [["coming", "They are coming."], ["carriage", "They are in the next carriage."], ["nobody", "With nobody."], ["watch", "Will you watch the door with me?"]],
	"lampman": [["train", "When does the train to Amritsar leave?"], ["bye", "I only want to say goodbye."]],
	"lampman_more": [["how", "How do you know that?"], ["since", "Since when is that so?"], ["thanks", "Thank you."]],
	"keeper": [["train", "When does the train to Amritsar leave?"], ["bye", "I only want to say goodbye."]],
	"reader": [["time", "What time is it?"], ["train", "When does the train to Amritsar leave?"], ["read", "What does it say today?"], ["bye", "I only want to say goodbye."]],
	"teaman": [["time", "What time is it?"], ["train", "When does the train to Amritsar leave?"], ["bye", "Nothing, thank you."]],
	"shelter": [["shelter", "Did you find him under the shelter?"]],
	"father": [["train", "The train leaves at twenty to nine."], ["when", "When did the clerk tell you?"], ["nothing", "Nothing, Father."]],
	"grandfather": [["stay", "Do you want to stay here?"], ["shoes", "Where did you last have your shoes?"], ["nothing", "Nothing, Grandfather."]],
}
const SHOES_REPLY: Array = ["found", "I have found your shoes."]

## What people say to that.
const ANSWERS := {
	"woman_sit": ["woman", "Keep the quilt under you."],
	"woman_stand": ["woman", "I’ll save you a place."],
	"woman_watch": ["woman", "I’ll take this end. You look out the other way."],
	"woman_points": ["woman", "Look. There, by the step. Is that one of yours?"],
	"woman_sister": ["woman", "Slide my trunk under the seat. There’s room for both of you."],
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
	"hurry": ["father", "Come! Come!"],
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
const KNEES := [
	["mother", "Let me see your knees."],
	["child", "It only hurts when I bend them."],
	["mother", "Then stand still. I’ll tie your shoes."],
]

const AUGUST := {
	"nobody": [
		["father", "Yesterday I had the right train and the wrong hour."],
	],
	"knew": [
		["mother", "If you heard something, tell us. You needn’t work it out on your own."],
	],
	"half": [
		["father", "Yesterday you brought me half a thing, child, and it was the right half."],
		["father", "I will not make that mistake twice."],
	],
	"late": [
		["mother", "Yesterday we were counting the minutes."],
		["father", "Today I keep counting us."],
	],
}
## With that, half a thing is enough for him on the last night.
const HALF_WILL_DO := ["father", "Yesterday I sent you away for that. Go on. I am listening."]

## What becomes of the morning's knots on 14 August.
const STILL_TIED := {
	"blue_parcel": [["father", "You found me by the patch? I nearly turned it to the inside."]],
	"tea_sighting": [["father", "That was yesterday. Today she is here beside you."]],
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
	"alone_family": "Mother, Father and my sister came in September, on foot. Mother did not say anything. She went on counting for years.",
	"him_family": "The others came in September, on foot. Grandfather asked them what had kept them.",
	"him_house_loose": "I knew that there was a tree. He knew how to ask. On the second evening we stood in front of it.",
	"him_house_never": "Grandfather did not know the house either. But he sat down on the steps of the station, and told everybody whose father he was. On the third day somebody knew us.",
	"him_house_tied": "I knew the way, and he knew how to knock.",
	"stayed_seen": "The neighbour had looked in on Grandfather that evening, and on the next, when it was loud. She wrote it to us in October. He had come through, behind her door.",
	"stayed_unseen": "We wrote four cards to Grandfather. In November one of them came back. Somebody had written on it: not here.",
	"stayed_with_us": "Grandfather had found his shoes when we came home. They were on his feet. Nobody said anything about it.",
	"walked": "Grandfather wore those shoes until there was nothing left of them. Then he put them under his bed.",
	"nearly": "Grandfather had got as far as the road. He heard it leave, he told us later, and he was not even angry.",
	"bread": "The bread was still warm in the middle. We ate it after the first bridge, when the train was moving, as she had said.",
	"bread_alone": "When I opened the neighbour’s parcel I counted five pieces. I wrapped four of them up again.",
	"bread_pair": "Grandfather tore off a corner of the neighbour’s bread. He always took the burnt part for himself.",
	"bread_left": "Father and I ate the neighbour's bread on the steps of the station. It had been meant for five.",
	"clock": "Under the clock somebody was always standing. I have seen that ever since, in every station.",
	"clerk": "Father never again asked anybody for the time without asking when they had last looked.",
	"walked_on": "For years, when I went to meet somebody, I would walk a little way, then turn back to see if they were where I had been.",
	"last_halt": "For years Father woke at night and counted us. He was satisfied only when he had done it twice.",
	"lost_time": "I can still account for %s minutes of that morning. It is the rest I have trouble putting in order.",
}

## The line about the train in "Afterwards", when it was missed and the story went on.
const AFTER_MISSED := {
	"nobody": "The train of Wednesday had left at twenty to nine. We never found out who sat in our places.",
	"knew": "Years later I asked Father if we would have got there in time. He said he had asked himself that too.",
	"half": "Father told everybody that I had known the time of that train. He never said that he had not believed me.",
	"late": "For a long time, I kept moving the hands of the station clock back a little in my head.",
}

const OTHER_MORNINGS := "This morning can go in seven ways. You have seen %s of them. “Continue” on the cover goes back to its beginning."


const CROSSING := {
	"search": "Father drew a boat on his palm. When my sister found us at Amritsar she opened his fist to see what he had brought her.",
	"boat": "At Amritsar I looked at every pocket. The woman went ahead to ask at the desk.",
	"window": "From my place at the bars I saw my sister reach out of the next carriage. She was calling Bittu too.",
	"address": "I held the knot for the house and said Bittu under my breath. At Amritsar I could still say both names.",
	"call": "Three people answered to Bittu. I could still hear them calling when I got down at Amritsar.",
}


## What was actually stitched on the strip, and what is remembered in Canada.
const DAUGHTER := {
	"height": "Wait. I’ve got my shoes on.",
	"door": "A crack. I can find it in the dark.",
}
const WAKE_SOUND := {
	"bell": ["The station bell. Twice.", "I’ll listen for the bit in between.", "She wanted to hear the gap between the bells. She made me do it again, slower."],
	"feet": ["My sister’s feet on the stairs.", "I go up on my toes. Nobody hears me.", "She showed me how she went up the stairs on her toes. I couldn’t hear a thing."],
}

const STITCH := {
	"height": ["I held the strip flat. He put a red stitch where the top of her head came to.", "She made him measure her twice. The second time she took her shoes off. He left both stitches in."],
	"door": ["He put a cross where the wood had split. She guided my thumb over it.", "She could find the split in their door with her eyes shut. That’s what she wanted to keep."],
}

## A token from the July errand and the place the child took it on the drawing.
const LANE_GAME := {
	"coin_door": "Mother tapped my coin against the paper door. I knocked back from underneath.",
	"coin_tree": "We rubbed the edge of that coin on the paper till the tree had a little ring round it.",
	"chickpeas_door": "We pushed a chickpea through the door. It rolled back out. Mother said we’d drawn the floor crooked.",
	"chickpeas_tree": "Mother picked the chickpea off the tree and ate it. I told her that was the first fruit we’d had off it in years.",
}

const REGISTER := {
	"buffaloes": "His mother ran the last few yards. He had saved her a cup of water. She drank it sitting down on the platform, with him on her lap.",
	"sail": "The next time I saw the little boy, he was wearing the blue shirt. His mother had fixed the sail.",
	"message": "For a long time I wondered who had filled in the other half of that page, and what they had written.",
	"home": "The clerk kept my drawing of our lane. I had drawn both doors open.",
	"lane": "The clerk wrote my aunt’s address beside my drawing. Two houses on one page. I could put a finger on each.",
}


## One object out of Sunday's cloth. The last line belongs to the call in 2021.
const UNWRAP := {
	"key": ["The key, please.", "Father held out his little finger. I slipped it through the ring.", "You’re the one who knows where it is now.", "For thirty years that key hung by our new door. When we moved again I took it off the nail. There was a key on the wall underneath it, in the clean paint."],
	"seeds": ["Let me feel the seeds.", "One was stuck in the fold. I pressed my thumb against it.", "Hold still. I’ll get a bit of paper.", "We tried all three seeds. One came up. Your mother used to swing on a low branch until the day her feet touched the ground."],
	"pot": ["Can I have the brass pot?", "There was a little water left. When I tipped it, I could see one eye in the bottom.", "Give me the last mouthful. I’ll fill it again.", "That dent in the brass pot was there before I was born. Your mother turned it to the back every time she took a photograph. I used to turn it round again."],
	"blanket": ["The blanket. My knees are cold.", "We each took a corner. A little cloud of dust came up between us.", "There goes a good handful of Lahore.", "Your mother cut the blanket in two for you and your brother. She matched the checks so if you pushed your beds together the lines would meet."],
	"papers": ["Show me the letters.", "The paper was damp. Father eased two pages apart with his thumbnail.", "That’s your mother’s writing. Look how she used to make her sevens.", "Your mother learned her numbers on the backs of those letters. Now when I look for my mother’s writing I find my daughter’s on the other side."],
	"doll": ["Is the doll all right?", "Her cheek had gone flat against the knot. I pushed the stuffing back with my thumb.", "Do the other cheek too. She looks as though she’s hiding a sweet.", "Your great-aunt kept making that doll new dresses. When her hands got stiff I undid the last seam for her. There were six dresses underneath."],
}

## What the family can say about Grandfather after the crossing.
const NEWS := {
	"burnt": "Our neighbour wrote in October. He’d eaten the burnt piece first. He said I was getting too old to tell him what to eat.",
	"lamp": "Our neighbour wrote in October. He’d sat by her lamp till the oil ran out. Then he’d stayed to help her fill it.",
	"letter": "Our neighbour wrote in October. She’d taken him in. He was safe with her those first two nights.",
	"returned": "We sent him four cards. One came back in November. Somebody had written two words on it. Not here.",
	"road": "He got as far as the road. He told us later he could hear the train pulling away.",
}
