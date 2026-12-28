extends RefCounted
## The newspaper man's watch and the clock over the tea stall disagree.
## The English line is already stamped with the minute the speaker saw.
## Match that sentence once, so looking back never consults a live clock.

const Words := preload("res://scripts/story/morning_text.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")

const COUNT := [
	["", "", ""],
	["ਇਕ", "اِک", "ikk"],
	["ਦੋ", "دو", "do"],
	["ਤਿੰਨ", "تِن", "tinn"],
	["ਚਾਰ", "چار", "chaar"],
	["ਪੰਜ", "پنج", "panj"],
	["ਛੇ", "چھے", "chhe"],
	["ਸੱਤ", "ستّ", "satt"],
	["ਅੱਠ", "اٹھّ", "atth"],
	["ਨੌਂ", "نَوں", "naun"],
	["ਦਸ", "دس", "das"],
	["ਗਿਆਰਾਂ", "گیاراں", "giaaraan"],
	["ਬਾਰਾਂ", "باراں", "baaraan"],
	["ਤੇਰਾਂ", "تیراں", "teraan"],
	["ਚੌਦਾਂ", "چوداں", "chaudaan"],
	["ਪੰਦਰਾਂ", "پندراں", "pandraan"],
	["ਸੋਲ਼ਾਂ", "سولہاں", "solaan"],
	["ਸਤਾਰਾਂ", "ستاراں", "sataaraan"],
	["ਅਠਾਰਾਂ", "اٹھاراں", "athaaraan"],
	["ਉੱਨੀ", "اُنّی", "unni"],
	["ਵੀਹ", "ویہہ", "veeh"],
	["ਇੱਕੀ", "اِکّی", "ikki"],
	["ਬਾਈ", "بائی", "baayi"],
	["ਤੇਈ", "تئی", "teyi"],
	["ਚੌਵੀ", "چووی", "chauvi"],
	["ਪੱਚੀ", "پچّی", "pachchi"],
	["ਛੱਬੀ", "چھبّی", "chhabbi"],
	["ਸਤਾਈ", "ستائی", "sataayi"],
	["ਅਠਾਈ", "اٹھائی", "athaayi"],
	["ਉਣੱਤੀ", "اُنَتّی", "unatti"],
]

const DIAL := {
	0: ["%s ਵੱਜੇ ਨੇ", "%s وجّے نیں", "%s vajje ne"],
	15: ["ਸਵਾ %s ਵੱਜੇ ਨੇ", "سوا %s وجّے نیں", "savaa %s vajje ne"],
	30: ["ਸਾਢੇ %s ਵੱਜੇ ਨੇ", "ساڈھے %s وجّے نیں", "saadhe %s vajje ne"],
	45: ["ਪੌਣੇ %s ਵੱਜੇ ਨੇ", "پونے %s وجّے نیں", "paune %s vajje ne"],
}
const AFTER := ["%s ਵੱਜ ਕੇ %s ਮਿੰਟ ਹੋਏ ਨੇ", "%s وجّ کے %s مِنٹ ہوئے نیں", "%s vajj ke %s mint hoye ne"]
const BEFORE := ["%s ਵੱਜਣ ਨੂੰ %s ਮਿੰਟ ਨੇ", "%s وجّن نوں %s مِنٹ نیں", "%s vajjan nu %s mint ne"]
const FIRST := ["%s ਵੱਜ ਕੇ ਇਕ ਮਿੰਟ ਹੋਇਆ ਏ", "%s وجّ کے اِک مِنٹ ہویا اے", "%s vajj ke ikk mint hoya ae"]
const LAST := ["%s ਵੱਜਣ ਨੂੰ ਇਕ ਮਿੰਟ ਏ", "%s وجّن نوں اِک مِنٹ اے", "%s vajjan nu ikk mint ae"]
const LINES := {
	"reader_time": ["%s। ਇਹ ਘੜੀ ਰਤਾ ਪਿੱਛੇ ਰਹਿ ਜਾਂਦੀ ਏ।", "%s۔ ایہ گھڑی رتا پِچھے رہ جاندی اے۔", "%s. Eh ghari rataa pichhe reh jaandi ae."],
	"teaman_time": ["ਉਤਾਂਹ ਵੇਖ ਧੀਏ। ਤੇਰੇ ਸਿਰ ਉੱਤੇ ਈ ਤਾਂ ਟੰਗੀ ਏ। %s।", "اُتاں ویکھ دھیئے۔ تیرے سِر اُتّے ای تے ٹنگی اے۔ %s۔", "Utaanh vekh dhiye. Tere sir utte ee taan tangi ae. %s."],
}

static var _index: Dictionary = {}


## These are the hours of the 13 August episode, including the slow watch.
static func readings(english: String) -> Array:
	if english.is_empty():
		return []
	if _index.is_empty():
		for key: String in LINES:
			for t in range(360, 600):
				_index[Words.ANSWERS[key][1] % TownClock.words(t)] = [key,t]
	if not _index.has(english):
		return []
	var which: Array = _index[english]
	var result := []
	for script in 3:
		var phrase := time_at(which[1],script)
		if script == 2:
			phrase = phrase.left(1).to_upper() + phrase.substr(1)
		result.append(LINES[which[0]][script] % phrase)
	return result


static func time_at(t: int, script: int) -> String:
	var m := t % 60
	var hour := t / 60 + (1 if m > 30 else 0)
	var h: String = COUNT[hour][script]
	if m in DIAL:
		return DIAL[m][script] % h
	if m == 1 or m == 59:
		return (FIRST if m == 1 else LAST)[script] % h
	var n: String = COUNT[mini(m, 60 - m)][script]
	return (AFTER if m < 30 else BEFORE)[script] % [h,n]
