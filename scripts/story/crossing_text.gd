extends RefCounted
## Fiction. The slate belongs to Leela and her neighbours. It is not a
## government register. There is no question of faith on it until a man asks.
const ARRIVAL := {
	"five": [["mother","Stand still a minute. One, two, three, four."],["child","You make five."],["mother","Oh. Yes."]],
	"four": [["father","He would have liked this engine."],["mother","Leave word for him. In case he follows."]],
	"alone": [["narrator","I was eleven. I thought I could wait here and get the same train back."],["child","Excuse me. When does it go to Lahore?"]],
	"with_him": [["grandfather","My knees would like to sit down."],["child","And what would you like?"],["grandfather","For once we agree."]],
	"two": [["narrator","Father and I set out in September. At the first halt I washed one foot. At the next, the other."],["father","They've had a month to get here. Ask at the board."]],
	"found": [["narrator","Father took me east in September. At every halt he had a hand on my shoulder."],["child","I'm here."],["father","I know."]],
	"door": [["narrator","In September the neighbour came as far as the bend with us. The last thing she did was to oil our hinge."],["mother","Ask if there's word from your aunt."]],
	"gate": [["narrator","We joined the carts again in September. Our old place had been taken by somebody with a broken arm."],["sister","Are we at my aunt's yet?"]],
	"dawn": [["narrator","All through August we slept dressed. When we went in September nobody could remember where we kept our shoes."],["sister","I've worn a hole in mine. Look."]],
}

const SLATE := [
	["leela","If anyone's looking for you, we put your name here."],
	["child","Who reads it?"],
	["leela","Anyone who comes past. The boy takes a copy to the lanes at the second bell."],
	["leela","You can rub this one out. Once he's gone I can't get his paper back."],
	["narrator","At school I wrote Kiran Kaur. At home my sister had given me a name of her own."],
]
const NAME := [
	["full","Kiran Kaur, from Lahore. Write it all."],
	["first","Just Kiran. Leave the rest off."],
	["pet","Billo. My sister will know."],
	["blank","Leave my line empty."],
]
const CHALK := {
	"full": [["leela","Kiran Kaur. There are two of you on yesterday's sheet. I've added Lahore."]],
	"first": [["leela","Kiran. You'd better tell them what colour you're wearing."]],
	"pet": [["leela","Billo. Have I got it right?"],["child","You'd have to ask my sister."]],
	"blank": [["leela","Here. I won't even put a dash."]],
}
const WATER := [
	["sakina","Leela! On your board. That's our courtyard."],
	["leela","What's happened?"],
	["sakina","Give me a minute. It's a long way round since they blocked the street."],
	["leela","Child, will you fill this for her? The pump under the tree."],
]
const BLUE := [
	["sakina","Thank you. I was beginning to think I could drink through my eyes."],
	["child","My mother makes us drink sitting down."],
	["sakina","Mine too. She and my sister went ahead. I'm waiting for the cart going west."],
	["child","Where?"],
	["sakina","Lahore. Do you know it?"],
	["child","I could draw you the whole lane."],
	["sakina","My sister asked Leela to put up our address. This morning two men were asking which doors were Muslim."],
	["sakina","Take our line off. My uncle's still in there."],
]
const REQUEST := [
	["child","And how will your sister find you?"],
	["sakina","Tell the boy the blue quilt is finished. She'll know. You can tell him quietly."],
]
const MESSAGE := [
	["stitch","Replace the address with “The blue quilt is finished.”"],
	["private","Rub it out. I'll tell him if I can catch him."],
	["refuse","I'll ask Leela to do it. I don't want to touch the board."],
]
const QUICK := [
	["runner","The blue quilt is finished. I can remember that."],
	["child","How?"],
	["runner","I've been carrying the other end of it all week."],
]
const LATE := [
	["leela","He's gone. Shall I call him?"],
	["sakina","No. My name goes far enough as it is."],
	["leela","Then I'll go to your uncle myself."],
]
const INTRODUCE := {
	"full":"It's Kiran. She's looking for her aunt.",
	"first":"It's Kiran. She's looking for her aunt.",
	"pet":"Billo. She's looking for her aunt.",
	"blank":"She's looking for her aunt. Move your elbow.",
}
const ARGUMENT := [
	["baldev","Who's this? Which community?"],
	["baldev","This morning a man stood here and named houses. Her aunt may have him at the door already."],
	["leela","So you're asking the same questions he did?"],
	["baldev","My brother didn't come back. I've got his children inside."],
	["narrator","He was a Sikh, like us. He was looking over my shoulder."],
]
## Leela respects the chalk that remains. Someone else may still read
## a name taken earlier, or call out from the arriving train.
static func at_arch(line: String) -> Array:
	return [ARGUMENT.front(),["leela",INTRODUCE.get(line,INTRODUCE.blank)]]+ARGUMENT.slice(1)


const IDENTITY := [
	["sikh","I'm Sikh. My name is Kiran Kaur."],
	["hindu","Hindu. I'm going to my aunt's."],
	["muslim","I'm Muslim. What would you do then?"],
	["aunt","My aunt makes quilts. That's who I belong to."],
	["quiet","Say nothing."],
]
const AT_GATE := {
	"sikh": [["baldev","You say it as if that settles it."],["child","You were the one who asked."]],
	"hindu": [["leela","I'm Hindu too. He made me wait outside all morning."],["baldev","It was you who told me to stand here."]],
	"muslim": [["baldev","Keep your voice down. There's a way in by the washing."],["child","I've been talking this loud all my life."]],
	"aunt": [["baldev","Half this street makes quilts."],["child","Then I haven't far to go."]],
	"quiet": [["leela","She heard you. Leave a little room."],["baldev","There's another door behind the washing."]],
}
const WATCHED := [
	["baldev","When you carried the water I saw the steel on your wrist. I thought I knew."],
	["leela","You thought you knew about me too."],
	["baldev","Other eyes than mine. Go round by the washing. I'll stand here."],
]
const SAW_STEEL := [
	["baldev","I saw your kara when you carried the water."],
	["child","Then why ask me?"],
	["baldev","My brother gave one to every child in the lane."],
]
const CONTRADICTION := [
	["runner_far","Kiran Kaur? Somebody's asking for Kiran Kaur."],
	["child","Don't call out."],
	["baldev","Behind the washing, quick. I'll speak to them."],
]
const SHORTCUT := [
	["sakina","I used to slide under there and take the short cut to school."],
	["child","Will the man see me?"],
	["sakina","He knows the way. He showed it to me."],
]
const FOUND_MASI := [
	["child","It's me, Masi."],
	["aunty","Tell me one thing about my sister. Something only her daughter would know."],
	["child","She holds the thread between her teeth like that. Just like you."],
	["aunty","Come with me."],
]
const SUMMONED := [
	["child","Masi?"],
	["aunty","Behind you, child. I've been asking at both the arches."],
	["child","I was asking at doors."],
	["aunty","Come in before we lose each other again."],
]
const MISSED_MASI := [
	["aunty","The boy brought my list. I went as far as the washing to look for you."],
	["child","Was I there?"],
	["aunty","I asked a girl your height. She turned round and put her arms round me."],
	["child","What did you do?"],
	["aunty","I put mine round her."],
]
const FIRST_DOOR := [
	["voice","Turn round."],
	["child","Why?"],
	["voice","So I can see the back of your head. No, you're the wrong one. Sorry, love."],
]
const SECOND_DOOR := [
	["voice","Does your aunt sew the border on first or last?"],
	["child","She picks it off and does it again."],
	["voice","That's next door. Look up."],
]
const HEM := [
	["aunty","This side is yours. Four stitches along the edge."],
	["child","Which way do they go?"],
	["aunty","Whichever way your hand remembers."],
]
const FOURTH := [
	["aunty","Where did you learn to turn the fourth one back?"],
	["child","A woman called Sakina showed me. That's how she knew her mother's work."],
	["aunty","Here. Leave the needle in. I'll do the next four."],
]
const STITCHED := [
	["aunty","What shall I do when I get to your bit?"],
	["child","Leave it, Masi."],
	["aunty","Even if I can do it neater?"],
	["child","Especially then."],
]
const CUFF := [
	["sister","I couldn't hear your kara."],
	["child","I pulled my sleeve over it. Like this."],
	["mother","I used to do that in school."],
]
const LOOSE := [
	["sister","I can hear your kara again."],
	["child","I had my sleeve over it for a bit."],
	["mother","So did I. At school."],
]
const AS_SMALL := [
	["mother","Otherwise the teacher could hear me turning the page."],
	["sister","Were you really that small?"],
	["mother","Smaller."],
]
const MEMORY := {
	"mother": [["sister","Mother owes us the story of her plait."],["mother","Your aunt cut it. I paid her a whole mango."],["sister","That's a much better ending."]],
	"father": [["sister","He's still got to teach you to ride."],["father","Tomorrow. We'll borrow your aunt's bicycle."],["child","Keep hold of the seat."],["father","Till you tell me to let go."]],
	"grandfather": [["sister","A ride on your shoulders. There and back."],["grandfather","The shop is right here."],["sister","You don't get off that easily."]],
	"away": [["sister","What do I put down for Grandfather?"],["child","A ride, there and back."],["sister","Do I cross it out?"],["child","Leave it."]],
	"": [["sister","This is our shop. You can be Billo."],["child","Do I get wages?"],["sister","You get the biggest cup."]],
}
const BOOK := [
	["sister","I'll write down the customers. Full name, where from, what they owe."],
	["child","And the people who can't pay?"],
	["sister","They pay tomorrow."],
	["sister","Here, you write. That man at the arch, what did he want to know?"],
	["child","Which people I belonged to."],
	["sister","And which ones do you want me to write?"],
]
const BOOK_QUIET := [
	["sister","When you came in by the washing, did anyone ask your name?"],
	["child","Even my shoes kept quiet."],
	["sister","Then you can tell me. Who do you belong to?"],
]
const LAST := [
	["human","Human."],
	["sikh","Sikh. Like Bapu."],
	["place","Put Lahore. In the very best writing."],
	["name","Billo. In your handwriting."],
	["empty","Leave me a line to fill in later."],
]
const ANSWER := {
	"human":[["child","Human."],["sister","How do you spell it?"],["child","Give me the pencil."]],
	"sikh":[["child","Sikh. Like Bapu."],["sister","That's what he told me."],["child","You asked him first?"]],
	"place":[["child","Lahore."],["sister","I know how to write that."]],
	"name":[["child","Billo."],["sister","That was my idea."]],
	"empty":[["child","Leave it."],["sister","I'll save you a whole page."]],
}
const SEND := [
	["sister","Is the shop open?"],
	["child","It is now."],
	["sister","What about the ones who didn't tell us their names?"],
	["child","Put them on my line."],
]

const FIRST_HERE := [
	["child","I got here first."],
	["narrator","I could wait under the station sign. Or I could find out where the others should come."],
	["leela","Come to the red awning. When that bell rings twice the boy takes his copy."],
]
const WAIT := [
	["father","Have you been waiting long?"],
	["child","The man under the sign has tied his shoe four times."],
	["father","I've forgotten how often I stopped to look for you."],
]
const BEHIND := [
	["father","I was going to walk all the way back."],
	["child","Who stopped you?"],
	["father","A woman with a piece of chalk. She said you might come to her first."],
]
const SLATE_LATE := [
	["leela","The boy has gone round with the list."],
	["child","What about me?"],
	["leela","I can write your name for whoever comes here. Anyone walking past can see it."],
	["narrator","At school I wrote Kiran Kaur. At home my sister had given me a name of her own."],
]
const LEFT_WORD := [
	["child","If my father comes, the woman with the chalk knows I'm here."],
	["aunty","Then we'll send someone to her."],
]
const LEFT_NO_WORD := [
	["child","My father doesn't know which door."],
	["aunty","Did you leave word?"],
	["child","No."],
	["aunty","Get me my shoes."],
]
