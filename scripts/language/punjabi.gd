extends RefCounted
## Lines spoken in Punjabi within the English-language telling. These are fictional,
## not oral-history transcripts. The three readings stay together for review.
const FACES := [
	preload("res://assets/fonts/NotoSansGurmukhi.ttf"),
	preload("res://assets/fonts/NotoNaskhArabic.ttf"),
	preload("res://assets/fonts/SourceSans3.ttf"),
]
const SIGNS := {
	"punjab":["ਪੰਜਾਬ", "پنجاب", "Punjab"],
	"city":["ਅੰਮ੍ਰਿਤਸਰ", "امرتسر", "Amritsar"],
	"looking":["ਤਲਾਸ਼", "تلاش", "Talaash"],
}

## One private line on the right of the tea account, in the order of
## Settings.punjabi after its English reading.
const IN_BOOK := {
	"human":["Human","ਇਨਸਾਨ","انسان","Insaan"],
	"sikh":["Sikh","ਸਿੱਖ","سِکھ","Sikh"],
	"place":["Lahore","ਲਾਹੌਰ","لاہور","Lahore"],
	"name":["Billo","ਬਿੱਲੋ","بلّو","Billo"],
	"empty":["","","",""],
}

const LINES := {
	"Billo, come here!": ["ਬਿੱਲੋ, ਐਧਰ ਆ!", "بلّو، ایدھر آ!", "Billo, aidhar aa!"],
	"Who told you my name was Billo?": ["ਤੈਨੂੰ ਕਿਹਨੇ ਆਖਿਆ ਮੇਰਾ ਨਾਂ ਬਿੱਲੋ ਏ?", "تینوں کِہنے آکھیا میرا ناں بلّو اے؟", "Tainu kihne aakhia mera naa Billo ae?"],
	"I did. I'm the shopkeeper. You're Billo. We've got three cups.": ["ਮੈਂ। ਮੈਂ ਦੁਕਾਨਦਾਰ, ਤੂੰ ਬਿੱਲੋ। ਤਿੰਨ ਗਲਾਸ ਨੇ।", "میں۔ میں دکاندار، تُوں بلّو۔ تِن گلاس نیں۔", "Main. Main dukandaar, tu Billo. Tinn galaas ne."],
	"And no tea.": ["ਤੇ ਚਾਹ ਹੈ ਈ ਨਹੀਂ।", "تے چاہ ہے ای نئیں۔", "Te chah hai ee nahin."],
	"Shh. The first customer pays for everybody.": ["ਚੁੱਪ। ਪਹਿਲਾ ਗਾਹਕ ਸਾਰਿਆਂ ਦੇ ਪੈਸੇ ਦੇਊ।", "چُپ۔ پہلا گاہک ساریاں دے پیسے دیؤ۔", "Chupp. Pehla gaahak saareyan de paise deu."],
	"Put it in my account.": ["ਮੇਰੇ ਖਾਤੇ ਲਿਖ ਲੈ।", "میرے کھاتے لکھ لے۔", "Mere khaate likh lai."],
	"You haven't got an account.": ["ਤੁਹਾਡਾ ਤਾਂ ਖਾਤਾ ਈ ਨਹੀਂ।", "تہاڈا تے کھاتا ای نئیں۔", "Tuhaada taan khaata ee nahin."],
	"Then I owe you a ride on my shoulders. All the way to the shop.": ["ਫੇਰ ਤੈਨੂੰ ਮੋਢਿਆਂ ਉੱਤੇ ਬਿਠਾ ਕੇ ਦੁਕਾਨ ਤੱਕ ਲੈ ਜਾਊਂ।", "فیر تینوں موڈھیاں اُتے بٹھا کے دکان تک لے جاؤں۔", "Fer tainu modheyan utte bitha ke dukaan takk lai jaaun."],
	"And back.": ["ਤੇ ਵਾਪਸ ਵੀ।", "تے واپس وی۔", "Te vaapas vi."],
	"How much?": ["ਕਿੰਨੇ ਪੈਸੇ?", "کِنّے پیسے؟", "Kinne paise?"],
	"One story. The one where you cut your own plait.": ["ਇੱਕ ਕਹਾਣੀ। ਜਦੋਂ ਤੁਸੀਂ ਆਪਣੀ ਗੁੱਤ ਆਪ ਈ ਵੱਢ ਲਈ ਸੀ।", "اِک کہانی۔ جدوں تُسیں اپنی گُت آپ ای وڈھ لئی سی۔", "Ikk kahaani. Jadon tusin aapni gutt aap ee vaddh layi si."],
	"After supper. And only if you let me finish it this time.": ["ਰੋਟੀ ਪਿੱਛੋਂ। ਜੇ ਐਤਕੀਂ ਮੈਨੂੰ ਪੂਰੀ ਸੁਣਾਉਣ ਦਏਂ ਤਾਂ।", "روٹی پِچھوں۔ جے ایتکیں مینوں پوری سناؤن دئیں تاں۔", "Roti pichhon. Je aitkin mainu poori sunaaun dayen taan."],
	"I know a better ending.": ["ਮੈਨੂੰ ਹੋਰ ਚੰਗਾ ਅੰਤ ਆਉਂਦਾ ਏ।", "مینوں ہور چنگا انت آؤندا اے۔", "Mainu hor changa ant aaunda ae."],
	"I left my purse in my other shirt.": ["ਮੇਰਾ ਬਟੂਆ ਦੂਜੇ ਕੁੜਤੇ ਵਿਚ ਰਹਿ ਗਿਆ।", "میرا بٹوا دوجے کُڑتے وچ رہ گیا۔", "Mera batua dooje kurte vich reh gaya."],
	"You've only got one shirt.": ["ਤੁਹਾਡੇ ਕੋਲ ਤਾਂ ਇੱਕੋ ਕੁੜਤਾ ਏ।", "تہاڈے کول تے اِکّو کُڑتا اے۔", "Tuhaade kol taan ikko kurta ae."],
	"Will you take a lesson in riding my bicycle?": ["ਫੇਰ ਤੈਨੂੰ ਸਾਈਕਲ ਚਲਾਉਣੀ ਸਿਖਾ ਦਿਆਂ?", "فیر تینوں سائیکل چلاؤنی سِکھا دیاں؟", "Fer tainu cycle chalaauni sikha diaan?"],
	"You have to keep hold of the seat.": ["ਕਾਠੀ ਨਾ ਛੱਡਿਓ।", "کاٹھی نہ چھڈّیو۔", "Kaathi na chhaddio."],
	"Too hot.": ["ਬੜੀ ਤੱਤੀ ਏ।", "بڑی تتّی اے۔", "Bari tatti ae."],
	"You haven't tried it.": ["ਤੁਸੀਂ ਪੀਤੀ ਕਦੋਂ ਏ?", "تُسیں پیتی کدوں اے؟", "Tusin peeti kadon ae?"],
	"I burnt my moustache trying.": ["ਪੀਣ ਲੱਗਿਆਂ ਮੁੱਛਾਂ ਸਾੜ ਲਈਆਂ।", "پین لگّیاں مُچھاں ساڑ لئیاں۔", "Peen laggeyaan muchhaan saar layiaan."],
	"Who put salt in mine?": ["ਮੇਰੀ ਚਾਹ ਵਿਚ ਲੂਣ ਕਿਹਨੇ ਪਾਇਆ?", "میری چاہ وچ لُون کِہنے پایا؟", "Meri chah vich loon kihne paaya?"],
	"It costs extra to take it out.": ["ਕੱਢਣ ਦੇ ਵੱਖਰੇ ਪੈਸੇ ਲੱਗਣਗੇ।", "کڈھن دے وکھرے پیسے لگّن گے۔", "Kaddhan de vakhre paise laggange."],
	"Two sugars, please.": ["ਖੰਡ ਦੋ ਚਮਚੇ ਪਾਈਂ।", "کھنڈ دو چمچے پائیں۔", "Khand do chamche paayin."],
	"One. I've eaten the other.": ["ਇੱਕ। ਦੂਜਾ ਮੈਂ ਖਾ ਲਿਆ।", "اِک۔ دوجا میں کھا لیا۔", "Ikk. Dooja main kha lia."],
	"And if they forget to pay?": ["ਜੇ ਉਹ ਪੈਸੇ ਦੇਣੇ ਭੁੱਲ ਗਏ?", "جے اوہ پیسے دینے بھُل گئے؟", "Je oh paise dene bhull gaye?"],
	"I'll tap the cup. You answer.": ["ਮੈਂ ਗਲਾਸ ਵਜਾਵਾਂਗੀ। ਤੂੰ ਜਵਾਬ ਦੇਈਂ।", "میں گلاس وجاواں گی۔ تُوں جواب دیئیں۔", "Main galaas vajaavaangi. Tu javaab deyin."],
	"Now even if it's dark I'll know it's you.": ["ਹੁਣ ਹਨੇਰੇ ਵਿਚ ਵੀ ਪਤਾ ਲੱਗ ਜਾਊ ਬਈ ਤੂੰ ਏਂ।", "ہُن ہنیرے وچ وی پتا لگ جاؤ بئی تُوں ایں۔", "Hun hanere vich vi pata lagg jaau bai tu ain."],
	"Nobody will have to move.": ["ਕਿਸੇ ਨੂੰ ਵੀ ਘਰ ਨਹੀਂ ਛੱਡਣਾ ਪੈਣਾ।", "کسے نوں وی گھر نئیں چھڈنا پینا۔", "Kise nu vi ghar nahin chhaddna paina."],
	"How can you know that?": ["ਤੁਹਾਨੂੰ ਕਿਵੇਂ ਪਤਾ?", "تہانوں کِویں پتا؟", "Tuhaanu kiven pata?"],
	"When was that?": ["ਇਹ ਕਦੋਂ ਦੀ ਗੱਲ ਏ?", "ایہ کدوں دی گل اے؟", "Eh kadon di gall ae?"],
	"When I was young.": ["ਜਦੋਂ ਮੈਂ ਜਵਾਨ ਸਾਂ।", "جدوں میں جوان ساں۔", "Jadon main javaan saan."],
	"And if nobody comes?": ["ਤੇ ਜੇ ਕੋਈ ਨਾ ਆਇਆ?", "تے جے کوئی نہ آیا؟", "Te je koi na aaya?"],
	"If we lose each other: go under the station clock. Stand there, and stand still.": ["ਜੇ ਵਿਛੜ ਗਏ ਤਾਂ ਸਟੇਸ਼ਨ ਦੀ ਘੜੀ ਥੱਲੇ ਖਲੋ ਜਾਈਂ। ਕਿਤੇ ਜਾਈਂ ਨਾ।", "جے وچھڑ گئے تاں سٹیشن دی گھڑی تھلّے کھلو جائیں۔ کِتے جائیں نہ۔", "Je vichhar gaye taan station di ghari thalle khalo jaayin. Kite jaayin na."],
	"I was as old as you are now.": ["ਮੈਂ ਤੇਰੇ ਜਿੱਡੀ ਸਾਂ।", "میں تیرے جِڈّی ساں۔", "Main tere jiddi saan."],
	"I have found your shoes.": ["ਤੁਹਾਡੀ ਜੁੱਤੀ ਲੱਭ ਗਈ।", "تہاڈی جُتّی لبھ گئی۔", "Tuhaadi jutti labbh gayi."],
	"Somebody is at the lane door.": ["ਬੂਹੇ ਉੱਤੇ ਕੋਈ ਏ।", "بُوہے اُتّے کوئی اے۔", "Boohe utte koi ae."],
	"Your hand is cold.": ["ਤੇਰਾ ਹੱਥ ਠੰਢਾ ਏ।", "تیرا ہتھ ٹھنڈا اے۔", "Tera hath thanda ae."],
	"What's your name?": ["ਤੇਰਾ ਨਾਂ ਕੀ ਏ?", "تیرا ناں کی اے؟", "Tera naa ki ae?"],
	"Water?": ["ਪਾਣੀ?", "پانی؟", "Paani?"],
	"Human.": ["ਇਨਸਾਨ।", "انسان۔", "Insaan."],
}
