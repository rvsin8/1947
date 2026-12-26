extends RefCounted
## Save the choices, never free-form text. A blank line is part of the evidence.
const Text := preload("res://scripts/story/script_text.gd")
const Doings := preload("res://scripts/story/doings.gd")

const MISSED := {
	"half": "“I told Father. He wanted to know who’d told me. I couldn’t give him enough to go on.”\n\n“Did he ever believe you?”\n\n“The very next day. He said I’d brought him the right half.”",
	"knew": "“I knew. I kept it to myself.”\n\n“Would you have made it if you’d told him?”\n\n“I asked him that once. He’d been wondering too.”",
	"late": "“We’d found out. We were trying to get there for twenty to nine.”\n\n“Shall I move the hand back again?”\n\n“Just a few minutes. I used to do that in my head.”",
	"nobody": "“We all had the old time. Father had the tickets.”\n\n“Did somebody else get your seats?”\n\n“I used to wonder about that. Five places together.”",
}

const NIGHT := {
	"gate": "I wrote it by the carts. We’d got out through the dyers’ gate. Someone had put a board across it by Sunday.",
	"door": "I wrote it at home. We’d spent Thursday night across the lane. Our neighbour had oiled the hinge so nobody would hear us go in.",
	"dawn": "I wrote it at home. We’d sat in the dark till morning. I remember the noise the bar made when Father took it off.",
}


static func valid(note: Variant) -> bool:
	if not note is Dictionary or not NIGHT.has(note.get("night")) or not Text.CARD.what.has(note.get("what")):
		return false
	var how: Variant = note.get("how")
	var day: Variant = note.get("when")
	if not (note.get("claimed") is bool) or (note.claimed and how != "seen"):
		return false
	if note.what == "well" and how != "":
		return false
	if not how in ["", "seen"] and not (how == note.what and Text.CARD.how.has(how)):
		return false
	return day in ["", "today"] or (note.what in ["gate", "door", "still"] and day in ["thursday", "before"])


static func capture(night: String, deeds: Doings, address := "") -> Dictionary:
	var note := {"night": night, "claimed": deeds.claimed}
	for key: String in ["what", "how", "when"]:
		note[key] = deeds.card.get(key)
	if address in ["known", "told"]:
		note["address"] = address
	if deeds.middle != "":
		note["middle"] = deeds.middle
	if MISSED.has(deeds.missed):
		note["missed"] = deeds.missed
		if deeds.stepped_off:
			note["stepped_off"] = true
	if deeds.signal_game != "":
		note["rhythm"] = deeds.signal_delays().duplicate()
	return note if valid(note) else {}


static func lines(note: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["what", "how", "when"]:
		out.append(Text.CARD[key].get(note[key], ""))
	return out


static func consequence(note: Dictionary) -> String:
	var deeds := Doings.new()
	deeds.card = note
	return Text.AFTER_CARD[note.what][deeds.card_worth()]


static func correction(note: Dictionary, language := 0) -> String:
	if note.claimed:
		return CORRECTIONS.claimed[language]
	if note.what == "well":
		return CORRECTIONS.family[language]
	if note.how == "":
		return CORRECTIONS.blank[language]
	if note.how == "seen":
		return CORRECTIONS.seen[language]
	return CORRECTIONS.source[language]


const CORRECTIONS := {
	"claimed": [
		"“My pencil stopped after ‘myself’. I knew I hadn’t seen it. I went on writing anyway. You’re the first person I’ve told.”",
		"“‘ਆਪ’ ਲਿਖ ਕੇ ਪੈਨਸਿਲ ਰੁਕ ਗਈ ਸੀ। ਮੈਨੂੰ ਪਤਾ ਸੀ ਮੈਂ ਨਹੀਂ ਸੀ ਵੇਖਿਆ। ਫੇਰ ਵੀ ਲਿਖ ਦਿੱਤਾ। ਪਹਿਲੀ ਵਾਰ ਤੈਨੂੰ ਦੱਸਿਆ ਏ।”",
		"“‘آپ’ لکھ کے پینسل رک گئی سی۔ مینوں پتہ سی میں نئیں سی ویکھیا۔ فیر وی لکھ دتا۔ پہلی وار تینوں دسیا اے۔”",
		"“‘Aap’ likh ke pencil ruk gai si. Mainu pata si main nahin si vekhia. Fer vi likh ditta. Pehli vaar tainu dassia ae.”"],
	"family": [
		"“I counted us on my fingers before I wrote ‘five’. I folded my thumb down last. That was me.”",
		"“ਪੰਜ ਲਿਖਣ ਤੋਂ ਪਹਿਲਾਂ ਮੈਂ ਉਂਗਲਾਂ ’ਤੇ ਸਾਨੂੰ ਗਿਣਿਆ। ਅਖੀਰ ’ਚ ਅੰਗੂਠਾ ਮੋੜਿਆ। ਉਹ ਮੈਂ ਸੀ।”",
		"“پنج لکھن توں پہلاں میں انگلیاں تے سانوں گنیا۔ اخیر وچ انگوٹھا موڑیا۔ اوہ میں سی۔”",
		"“Panj likhan ton pehlaan main unglaan ’te saanu ginia. Akheer ’ch angootha moria. Oh main si.”"],
	"blank": [
		"“You left a line.”\n\n“I did. Don’t put a name there now just because there’s room.”",
		"“ਇੱਕ ਸਤਰ ਛੱਡ ਦਿੱਤੀ ਸੀ?”\n“ਹਾਂ। ਥਾਂ ਖਾਲੀ ਏ ਤਾਂ ਹੁਣ ਉੱਥੇ ਕਿਸੇ ਦਾ ਨਾਂ ਨਾ ਲਿਖ ਦੇਈਂ।”",
		"“اک سطر چھڈ دتی سی؟”\n“ہاں۔ تھاں خالی اے تاں ہُن اُتھے کسے دا ناں نہ لکھ دیویں۔”",
		"“Ikk satar chhadd ditti si?”\n“Haan. Thaan khaali ae taan hun othe kise da naan na likh deveen.”"],
	"seen": [
		"“I could swear to what I saw. I couldn’t tell her what she’d find by the time the card reached her.”",
		"“ਜੋ ਵੇਖਿਆ ਸੀ ਉਹਦੀ ਸਹੁੰ ਖਾ ਸਕਦਾ ਸੀ। ਕਾਰਡ ਪਹੁੰਚਣ ਤੱਕ ਕੀ ਹੋਣਾ ਸੀ, ਉਹ ਕਿਵੇਂ ਦੱਸਦਾ?”",
		"“جو ویکھیا سی اوہدی سونہہ کھا سکدا سی۔ کارڈ پہنچن تک کی ہونا سی، اوہ کیویں دسدا؟”",
		"“Jo vekhia si ohdi saunh kha sakda si. Card pahunchan takk ki hona si, oh kivein dassda?”"],
	"source": [
		"“Read the second line again. That’s who I trusted. I wanted my aunt to know whose word she was taking.”",
		"“ਦੂਜੀ ਸਤਰ ਫੇਰ ਪੜ੍ਹ। ਮੈਨੂੰ ਉਹਨਾਂ ’ਤੇ ਭਰੋਸਾ ਸੀ। ਮਾਸੀ ਨੂੰ ਵੀ ਪਤਾ ਲੱਗੇ ਕਿ ਗੱਲ ਕਿਹਦੀ ਏ।”",
		"“دوجی سطر فیر پڑھ۔ مینوں اوہناں تے بھروسا سی۔ ماسی نوں وی پتہ لگے کہ گل کیہدی اے۔”",
		"“Dooji satar fer parh. Mainu ohnaan ’te bharosa si. Maasi nu vi pata lagge ki gall kihdi ae.”"],
}


static func caption(note: Dictionary, language := 0) -> String:
	var key := "dated"
	if note.claimed:
		key = "corrected"
	elif note.when == "":
		key = "undated"
	elif note.what == "well":
		key = "five"
	return CAPTIONS[key][language]


const CAPTIONS := {
	"corrected": [
		"A child wrote ‘I have seen it myself.’ Seventy-four years later, on the phone with me, the child took those words back.",
		"ਇੱਕ ਬੱਚੇ ਨੇ ਲਿਖਿਆ ਸੀ ‘ਮੈਂ ਆਪ ਵੇਖਿਆ ਏ।’ ਚੁਹੱਤਰ ਸਾਲਾਂ ਬਾਅਦ ਮੇਰੇ ਨਾਲ ਫ਼ੋਨ ’ਤੇ ਉਹੀ ਬੋਲ ਵਾਪਸ ਲੈ ਲਏ।",
		"اک بچے نے لکھیا سی ‘میں آپ ویکھیا اے۔’ چوہتر سالاں بعد میرے نال فون تے اوہی بول واپس لے لَئے۔",
		"Ikk bachche ne likhia si ‘Maĩ āp vekhiā e.’ Chauhattar saalaan baad mere naal phone ’te ohi bol vaapas lai lae."],
	"undated": [
		"Someone kept this card for seventy-four years. The line for the date is still empty.",
		"ਕਿਸੇ ਨੇ ਚੁਹੱਤਰ ਸਾਲ ਇਹ ਕਾਰਡ ਸਾਂਭ ਕੇ ਰੱਖਿਆ। ਤਾਰੀਖ਼ ਵਾਲੀ ਸਤਰ ਅਜੇ ਵੀ ਖਾਲੀ ਏ।",
		"کسے نے چوہتر سال ایہ کارڈ سانبھ کے رکھیا۔ تاریخ والی سطر اجے وی خالی اے۔",
		"Kise ne chauhattar saal eh card saambh ke rakhia. Taareekh vaali satar aje vi khaali ae."],
	"five": [
		"My grandparent was eleven. On this card, five was a whole family.",
		"ਉਦੋਂ ਉਮਰ ਗਿਆਰਾਂ ਸਾਲ ਸੀ। ਇਸ ਕਾਰਡ ’ਤੇ ਪੰਜ ਦਾ ਮਤਲਬ ਸੀ ਸਾਰਾ ਟੱਬਰ।",
		"اودوں عمر گیاراں سال سی۔ ایس کارڈ تے پنج دا مطلب سی سارا ٹبّر۔",
		"Odon umar giaaraan saal si. Es card ’te panj da matlab si saara tabbar."],
	"dated": [
		"I’m going to read the date first. A road or a door can change while a letter is on its way.",
		"ਪਹਿਲਾਂ ਤਾਰੀਖ਼ ਪੜ੍ਹਾਂਗੀ। ਚਿੱਠੀ ਪਹੁੰਚਣ ਤੱਕ ਰਾਹ ਜਾਂ ਬੂਹਾ ਬਦਲ ਸਕਦਾ ਏ।",
		"پہلاں تاریخ پڑھاں گی۔ چٹھی پہنچن تک راہ یا بوہا بدل سکدا اے۔",
		"Pehlaan taareekh parhaan gi. Chitthi pahunchan takk raah jaan booha badal sakda ae."],
}
