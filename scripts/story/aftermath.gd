extends RefCounted
## The page after an ending: what became of the things that were carried and of the people in the
## lane, and what the card was worth, as far as the child ever learned it.

const Doings := preload("res://scripts/story/doings.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Text := preload("res://scripts/story/script_text.gd")


## The morning can separate the people who packed together. Remember the
## objects without assuming who carried the bundle or who was on the train.
const IN_AMRITSAR := {
	"key":"At Masi's I drew round our key. I knew which tooth caught in the lock.",
	"seeds":"My sister put one seed in a saucer of wet cotton. Every morning she dug it up to see how it was getting on.",
	"pot":"I could tell when Mother was coming up the steps. One of her bangles always struck the brass pot.",
	"blanket":"My sister counted out half the squares on the blanket for me. My feet went over to her side in the night.",
	"papers":"Father let me read one of his letters. It was from Mother. She had drawn a little hand where I had put mine.",
	"doll":"The doll was our first customer in Amritsar. My sister gave her a whole cup and drank it for her.",
}


static func unpack(doings: Doings) -> Array[String]:
	var out: Array[String] = []
	for thing in doings.carried:
		out.append(IN_AMRITSAR[thing])
	return out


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
	out.append_array(shops(doings))
	if not doings.card.is_empty():
		out.append(Text.AFTER_CARD[doings.card["what"]][doings.card_worth()])
		if doings.claimed and doings.pencil!="heard":
			out.append(Text.AFTER_CLAIM)
		if Doings.Reverse.REMEMBER.has(doings.pencil):
			out.append(Doings.Reverse.REMEMBER[doings.pencil])
	return out


static func shops(doings: Doings) -> Array[String]:
	var out: Array[String] = []
	var birds := doings.impressions
	if birds.x>=.0 and birds.y>=.0:
		if absf(birds.x-birds.y)<.22:
			out.append("When the cloth was wet you could hardly make out the two birds. I used to hold it to the light and count their feet.")
		elif birds.x<birds.y:
			out.append("My sister put a crumb between the two birds on Mother's cloth. By morning there were ants all the way down the leg of the bed.")
		else:
			out.append("Shanti's bird looked one way and Farida's the other. If I put a pleat in the cloth I could get them to touch tails.")
	elif birds.x>=.0:
		out.append("I tried to draw another bird beside Shanti's. I could get the beak quite right. The legs were always too long.")
	elif birds.y>=.0:
		out.append("Farida's bird kept its berry. My sister said it was taking the long way home.")
	match doings.number:
		"masi":
			out.append("At the shop in Amritsar I tried saying ‘It's me’ from behind the curtain. Masi knew which niece I was.")
		"moon":
			out.append("For a long time I thought the moon was the only number I could have given Noor that would still work.")
		"self":
			out.append("In Amritsar I taught my sister to be the telephone exchange. When I asked for our roof, she wanted to know which one.")
		"late":
			out.append("I could hear the empty tin knocking on the wood of Noor's window. The thread was still good.")
	match doings.measure:
		"mark":
			out.append("On our door in Lahore there were three of us. I could have picked out Salma's height with my eyes shut. The pencil had caught in a nick in the wood.")
		"spool":
			out.append("I brought Salma's height back to Amritsar in my pocket. A piece of blue thread, with a knot where her feet went.")
		"declined":
			out.append("I always wondered which way Noor opened her shutters. I hoped the mark was on the inside, where Salma could see it.")
	match doings.fold:
		"until":
			out.append("I put a ring round ‘until’. At school in Amritsar I found the same word in the first line of a sum. I drew the ring again.")
		"lahore":
			out.append("For years, whenever I wrote Lahore, I drew a little red circle round it. The name fitted exactly.")
		"read":
			out.append("It was a long time before I could fold a newspaper without first reading all the words along the crease.")
	if doings.errand=="borrowed":
		out.append("In July we owed the woman across the lane a purple onion. We used to send things over in the morning and get them back by supper.")
	elif doings.errand=="empty":
		out.append("My sister made me put a few drops from the pickle jar on her bread. After that she always asked for it.")
	return out


## A page written from the two pieces of paper, once the story has ended.
static func east(j: RefCounted) -> Dictionary:
	var list := {
		"full":"My aunt copied my line into her account book. There were three Kiran Kaurs. One was sixty.",
		"first":"We found a second Kiran in the next lane. For a time we both came running when anybody called.",
		"pet":"In the next lane somebody called me Billo, quite seriously. My sister had given me a name that could travel.",
		"blank":"I never appeared on the list. My aunt wrote the date I came on the back of a flour bill.",
	}
	var paper: String = list.get(j.copied,list.blank)
	if j.copied_early:
		paper = "I came to the board after the boy had made his copy. On that first sheet I wasn't there."
	elif j.copied != j.board:
		paper = "I had changed the chalk. The words on the boy's paper stayed as they were."
	if "found_masi" in j.talked:
		paper += " My aunt and I met halfway. I remember the bit of thread at the corner of her mouth."
	elif "missed_masi" in j.talked:
		paper += " Sometimes when my aunt held me I thought of the girl who had mistaken her for somebody else."
	elif "summoned" in j.talked:
		paper += " I had passed her in the lane. What brought her back was my voice."
	# Sakina and her sister are a different family from the two at the bridges.
	# A late handover can bring news without undoing the runner's copy.
	var blue := "I never learned whether Sakina found her sister."
	if j.road.scrap == "given":
		blue = "Sakina showed me the stitch that went backwards. When I make a quilt now, I turn every fourth one the wrong way."
	elif not j.copied_address and (j.message == "stitch" or "runner" in j.talked or "blue" in j.talked):
		blue = "A corner of blue cloth came back with a carter. I knew the colour. I could not say who had sewn it."
	elif j.message == "private" and not j.copied_address:
		blue = "I practised saying it under my breath all the way to Masi's. The blue quilt is finished. I never told the boy or Leela."
	if j.silk!="":
		var hue: String = {"indigo":"blue","madder":"red","yellow":"yellow"}.get(j.silk,"")
		if j.hem=="":
			blue += " A little of Bashir's "+hue+" thread stayed in the fold of my handkerchief."
		else:
			blue += " My aunt could pick out Bashir's "+hue+" from the back of my work."
	var entries := {
		"human":"My sister wrote the word again on the next page, by herself. She had left room for everyone’s name.",
		"sikh":"She copied my answer down the page. Then she went back with a rubber. Each customer must tell us, she said.",
		"place":"In her best writing the tail of Lahore went right across the line for what I owed.",
		"name":"The schoolmistress called me Kiran. Everyone who bought tea knew me as Billo.",
		"empty":"The page stayed empty for a long time. There is a ring on it where somebody put down a cup.",
	}
	var pages := [paper]
	if j.copied_address:
		pages.append("The boy took the address before we could rub it out. Leela said he tore up his sheet at the bridge. She had only heard it.")
	pages.append(blue)
	if "by_the_bridge" in j.talked:
		if j.sent!="":
			pages.append("When I told my sister how I helped Devki and Bimla find each other, she made me draw both bridges.")
		else:
			pages.append("Devki and Bimla found each other. I drew both bridges for my sister. She put a little cross where we would wait.")
	elif j.sent!="":
		pages.append("I told %s which bridge her sister meant. At home I made my sister promise we would always say which end." % Text.NAMES[j.sent])
	if j.paper.taken>=.0:
		if j.paper.lifted and j.paper.named:
			pages.append("My sister used to open the shop book and check whether Salma had grown.")
		elif j.paper.lifted:
			pages.append("I kept the bit of the door in our book. My sister would ask the children who came for tea if it was theirs.")
		else:
			pages.append("The paper went on leaving a little of the door on the page opposite.")
	pages.append(entries.get(j.entry,entries.empty))
	return {"title":"THE SHOP BOOK","text":"\n\n".join(pages)}
