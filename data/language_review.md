# Reading the Punjabi dialogue

**All Punjabi, Urdu and Latin-script readings are UNVERIFIED drafts.** No speaker or historian has signed them off. The family and their words are fictional. A successful font or timing check cannot establish how someone in Lahore or Amritsar spoke in 1947.

The game shows Punjabi above an English reading. Players can choose Gurmukhi, Shahmukhi, a Latin reading or English alone in Settings. The first three are ways of writing the Punjabi line. Shahmukhi must read as Punjabi. The Latin text is a reading aid, with doubled long vowels in many words, without a claim to formal transliteration. English is also the fallback for a line without a draft. The internal narration and the descriptions of sound are in English. There are no recorded performances. The distant wash of voices contains no intelligible dialogue.

The pause menu holds up to 24 captions that reached the screen in this session. A reader can compare the same line in different scripts here. This does not change the family's clock, what Kiran has learned or the main script preference. Leaving the story clears the list.

## What to check aloud

Please read each exchange in sequence, including interruptions. Keep separate notes on the spoken line, each script, the sense of the English reading and whether the speaker would use the words. Please include your preferred wording and the place, social setting and period you are drawing on. If two speakers disagree, keep both readings and the context for each.

- Kiran is eleven. The younger sister calls her Billo, a name that matters later. Does the adult addressing a child as *dhiye* sound right here, and does the younger child give away her age in her jokes? Check the shifts between *tu* and *tusin*, and how the parents speak to their elders and to each other in front of the children.
- Listen for *Baapu*, *Bhaapa ji*, *Masi*, everyday terms of respect and kinship without a direct English equivalent. The line about the carter’s cousin needs a family reading that does not invent which side of the family he is on.
- At the radio, check the period vocabulary for the League, the Unionists, the commission and West Punjab. The small type and the fold in the paper turn on the provisional meaning of “until”. A child needs to hear that distinction more than once.
- Keep the instructions for the neighbour’s knock consistent. The clue is the height of the knock and the number of knocks. Check *aral* for the loose bar at the dyers’ gate, *hatti vadhauni* at closing, *diyaasalaayi* and *teeli* for matches and *gandha* for the small onion. In the tea game, *paise* means money. There is no decimal price.
- At the station, the reader’s watch is twelve minutes slow. The tea seller uses the station clock. Check the local constructions for minutes, half hours, quarters and twenty to nine. Both the wording and the minute determine what a player may believe.
- Kiran can give her name, keep it private, claim a different identity or decline to answer. Check the register of each possible answer, including silence. A name, language, form of dress or choice of script cannot be used to judge a person’s loyalties. The final word *insaan* is written in several hands and scripts.

## Read the two voices together

- Kiran asks Masi to leave an uneven stitch and later asks her sister to leave a line alone. The different forms of *rehn dio* and *rehn de* carry their relationships. Try these beside the bit about Grandfather’s account. Also check whether the children would use *galaas* for the brass drinking cup.
- Sakina calls Bashir *Chaacha ji*. He calls her his *bhateeji*. This draft makes him a younger brother of her father. Check the pair together. Compare *atti* for the loop of yarn in his hands with the word used for the end he gives Kiran.
- Devki and Bimla both say *pul*. A word or gesture that specifies the railway or the water too soon would tell the player something neither sister knows. On another path the two women meet on their own.
- Kiran's sister has a new answer after the height is marked. After a call on the tin telephone she talks about the sparrows. Try these replies after both an immediate return and a long absence.

## Words in the built world

| Word | Intended use | Review question |
| --- | --- | --- |
| kafila | column of people travelling together | Would a family use this term in the circumstances shown? |
| manji | woven rope cot | Does the word match the weaving and frame? |
| ghara | earthen water vessel | Does the shape fit the word and use? |
| mumti | roof stair enclosure | Is this how the household would name it? |
| khes | woven cover | Which of the checked covers would be called this? |
| rumal | cloth with four knotted corners | Is the language of tying a reminder familiar? |
| kara | steel bangle | Do the words around covering or showing it respect the wearer? |
| chakki, puṛ | hand mill and its upper stone | Would the sisters distinguish the whole mill from the moving stone this way? |
| tonga | horse carriage | Which form would a child use on this street? |
| Gurdwara Dera Sahib, Badshahi Mosque, Hazuri Bagh, Shri Durgiana Mandir | places the child can visit | Check names, scripts and local forms of address in each city. |
| Atari, Gurusar Sutlani, Khasa, Chheharta | gazetteer spellings along the railway | How do they compare with station signs and usage at the time? |

## Taking a reading copy

Run `python3 tools/reading_list.py --strict --csv readings.csv` at the project root. The sheet includes repetitions, speakers, the purpose of each line and the passage it came from. For the two clocks, read the time in place of the percent sign and s. Each distinct use gets space for the reader’s name, a suggested change and the place and period behind it. Preserve the source column so a change can be checked in the game. Keep filled sheets private unless the reader agrees to share them.

Run `python3 tools/reading_list.py --list-missing` to look for gaps while drafting. The `--strict` option fails if it finds a gap or an unused reading. These checks cover text that the tool recognises. During playthroughs the test player also checks the words of each speaker and each ordinary dialogue choice against the readings available at that moment. Test new conversations in the game and check that all the expected lines appear on the sheet.

## Files

- `scripts/language/punjabi.gd` keeps the English lookup, three Punjabi readings, town signs and the shop book together.
- `scripts/language/clock_speech.gd` combines number words with the particular speaker’s phrasing. Read the two voices separately.
- `scripts/story/` contains the conversations, optional replies and cues. A clue can appear in a whisper, an interrupted version, the child’s account and a neighbour’s response.
- `data/historical_claims.json` records historical questions separately from this language review.

A change of speaker, timing, spelling or register needs another reading on screen. Test both sides of the dialogue on a small screen. Check connected letters and punctuation in Shahmukhi, marks above and below Gurmukhi, and words carried across a line break. A spoken performance must be cleared with the performer before it can be added.
