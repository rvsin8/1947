# Punjabi / Urdu terms needing native-speaker review

All terms below are UNVERIFIED until a native speaker confirms spelling, usage and period fit.
The text includes captioned dialogue and names as well as terms used in assets and code.

| Term | Where used | Meaning intended | Status |
|------|-----------|------------------|--------|
| roti | Breakfast with the little sister | Flatbread. Check family usage. | UNVERIFIED |
| Pehlan tu | Sharing a guava with the little sister | You first, Punjabi. Check sibling register, nasal vowels and transliteration. | UNVERIFIED |
| Darwaza kholo | Train halt, voice at the door | Open the door, Hindustani. Check register and transliteration. | UNVERIFIED |
| Bittu | Train halt | A child’s nickname. Check period and regional fit. | UNVERIFIED |
| kafila | on screen: plate "THE KAFILA CONVOYS" in the intro's split screen | large column of refugees travelling together on foot and by cart | UNVERIFIED |
| manji | `AssetFactory` "manji" (rope-strung cot) | woven rope bed | UNVERIFIED |
| ghara | `AssetFactory` "ghara" | clay water pot | UNVERIFIED |
| mumti | `AssetFactory` rooftop stair-head room | small room atop a stair | UNVERIFIED |
| khes | `AssetFactory` "khes" (checked cotton spread) | thick cotton bedspread woven in checks | UNVERIFIED |

## Also for a native reader

- **How people address each other.** They are only called by their roles (Mother, Grandfather, the
  neighbour across the lane). Would a child in Lahore in 1947 say it like that, and what would each
  adult call the child?
- **The lines in English.** Do the sayings in `scripts/story/script_text.gd` ("Nobody will have to
  move", "Low, and twice") sound like people from this place, or like a translation of somewhere else?
- **What must not show.** Nobody's religion is ever said or meant to be read from clothing, names or
  greetings. Please point out anything that gives it away.
- **Things and food.** The story says “the checked blanket”, “the twist of seeds”, “the rag doll” and
  “roasted chickpeas” in plain English. Is there a word that a child in this lane would have used and
  that an English reader would still understand?
- **The card of 17 August.** The child writes to “Mother's sister”, whom the last pages call “my aunt”.
  Which word would the child have used, and in which language and script would it have written?
- **How the grown-ups talk to each other.** Father calls his own father “Father”, and Grandfather
  speaks of “my son”. Would they have said it like that in front of the children?
- **Spoken lines are captions only** until recordings are supplied. The wordless murmur in the
  distance is generated and is meant to be no language at all.

## Reviewing Punjabi captions offline

From the project root, use Godot 4.8 to build a private review copy outside the project. Choose an unused filename.

```sh
godot --headless --script res://tools/caption_review.gd -- /tmp/crossing-punjabi-review.html
```

Open the HTML file locally. Select a speaker or search the scene references. The radio entries cover family conversation. The station clock inserts a time wherever the text contains `%s`. Search for “indigo parcel” to compare the three packing-day memories.

Record corrections with the intended speaker, script and reason. Choose **Save notes** before leaving the page and check the download. **Open notes** matches each saved entry to its original wording and translations. Keep the same HTML edition alongside the notes. A reviewer’s assessment leaves the game files unchanged.

This tool covers the Punjabi caption dictionaries, address lines and speaker labels. English-only dialogue, separate bilingual artwork and historical claims still need their own reviews.
