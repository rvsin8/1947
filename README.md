# Punjab, 1947 · The Crossing

![Kiran carrying her mother’s knotted handkerchief above the fields](assets/cover/knot.png)

A first-person historical adventure about Kiran Kaur (Billo), eleven, travelling from Lahore toward Amritsar during the 1947 Partition. Listen to conversations, keep clues in a knotted handkerchief, choose what to carry and find a way to reach safety.

![Family scene in the Godot build](docs/crossing-dec28/pairs/family_in_play.jpg)

*Recorded December 28, 2026 in a software-rendered build; not a new hardware performance test. [Visual integration record](docs/crossing-dec28/HANDOFF.md).*

Built in Godot 4.8 with GDScript and Jolt; keyboard, controller and touch controls; branching journeys, automatic saves and English/Punjabi captions.

The family, conversations, timetable and routes are fictional. The story includes persecution, bereavement, separation and forced migration, threatening sounds and fires. **Story notes** provides historical context without advancing the story. [Historical evidence](data/historical_notes.md) and [claims register](data/historical_claims.json) distinguish sourced facts from fiction.

[Play the existing browser build](https://rvsin8-punjab-1947.netlify.app/) (may be an earlier revision; use landscape on phones). [The Indigo Cloth](chapters/README.md) is a separate review project, not a replacement for this campaign.

## Start in Lahore

Open `project.godot` in **Godot 4.8 stable** and let it finish importing. Press F5. On a command line with the same editor available as `godot`, run the following from this directory.

```sh
godot --headless --editor --import
godot --path .
```

The default desktop renderer is Forward+. For compatibility on an older graphics card use `godot --path . --rendering-method gl_compatibility`. The project uses GDScript and Jolt. No editor plugin is required.

* Choose **Begin** to meet the family. After the opening, look for the child in green near the radio and talk to her.
* **Continue** opens the last automatic save. There is one saved journey per user profile. Time away from the game does not advance it. A fresh start asks for a second press if a saved story exists.
* **The morning train** starts at a later chapter with its own starting conditions. This also counts as a fresh start.
* **Places of refuge** starts a separate visit to Gurdwara Dera Sahib, Badshahi Mosque and Shri Durgiana Mandir. Your family save stays where it was. You can also reach the three sites on foot during the family story. The train clock keeps running.
* **Settings** offers caption size, Punjabi in Gurmukhi, Shahmukhi or Latin script alongside English, English alone, volume, brightness, view angle, sensitivity, inversion, a steadier view and picture quality. Dialogue is captioned. The Punjabi is a translation draft.
* **Pause → Recent lines** lets you reread up to 24 spoken captions from the current session. You can change the script in the reader without changing the main setting.

Before serving the tea, look down by the kitchen wall. Crouch by the hand mill and hold Use. Letting go partway leaves the handle where it comes to rest.

## Controls

| Action | Keyboard and mouse | Xbox layout | Touch |
| --- | --- | --- | --- |
| Walk and look | WASD or arrows, mouse | Both sticks | Left thumb, drag on the right |
| Hurry | Shift | Press left stick | Push further |
| Crouch | Hold Ctrl or toggle C | LB or B | Low |
| Talk or use something | E | X | Use |
| Listen | Hold E | Hold X | Hold Use |
| Open the handkerchief | Tab | Y | Cloth |
| Tie or untie | R | RB | Tie or Untie |
| Pause or return | Esc | Start | Pause |
| Confirm, skip the opening or turn a page | Enter or Space | A | Tap |
| Change the ink outline | F8 | | |

Listen from a little way off. People may stop talking when they notice you. A corner of the cloth can hold what you heard, how someone knew it and when. Sometimes the missing part matters as much as the words. Read a reply before you give it. A name you speak in public may travel further than you do.

## Check a build

Use the same Godot editor version for import, tests and export. These short checks cover the menus, captions, clock, railway geometry and save path. On macOS, an editor installed as an application may not provide the `godot` shell command. Use `/Applications/Godot.app/Contents/MacOS/Godot` directly, and pass that executable to `python3 tools/check_landmarks.py --godot /Applications/Godot.app/Contents/MacOS/Godot`. [Latest bounded Mac verification](docs/maintenance-dec30.md) records the exact source and remaining release gates.

```sh
godot --headless --fixed-fps 60 --script res://tests/run_tests.gd -- menus story_notes recent_lines spoken_hours clearance country_reload
python3 tools/reading_list.py --strict
python3 tools/check_landmarks.py
```

Omit `--` and the group names on the first line for the full suite. It plays through multiple routes and can take hours on a shared machine. The groups are listed in [tests/checks.gd](tests/checks.gd). The tests use separate save files. The landmark checks start fresh processes. The reading check compares dialogue occurrences to the three written forms. It cannot judge idiom or delivery.

The grip tests check where the family’s hands meet the bundles and the blanket. The newspaper test resumes the July errand and checks both sides of the sheet as the reader folds it and tucks it behind the rail. The sisters’ evening scenes cover an interrupted hold, a completed one and letting the moment pass, both at home and behind the neighbour’s door. Run these against the full checkout, which includes both sets of figures.

```sh
godot --headless --fixed-fps 60 --script res://tests/cast/grips.gd
godot --headless --fixed-fps 60 --script res://tests/cast/newsprint.gd
godot --headless --fixed-fps 60 --script res://tests/character/handclasp.gd
godot --headless --fixed-fps 60 --rendering-method gl_compatibility --script res://tests/character/handclasp.gd
```

Install the Godot 4.8 stable export templates for desktop builds. The editor’s export presets write into `build/`.

```sh
mkdir -p build/linux build/windows
godot --headless --export-release Linux
godot --headless --export-release Windows
python3 tools/pack_tests.py build/linux/Punjab1947.x86_64 menus story_notes recent_lines train_resume
```

The pack test uses Godot’s editor to load the exported game data with separate saves. Running a native executable on its target hardware is a separate check. For a smaller WebGL 2 copy, use the web tools from the imported project.

```sh
mkdir -p build/web
godot --headless --script res://tools/web_copy.gd -- build/web_copy
godot --headless --editor --path build/web_copy --import
godot --headless --path build/web_copy --export-release Web ../web/index.html
godot --headless --script res://tools/web_pack.gd -- build/web
python3 -m http.server --bind 127.0.0.1 --directory build/web 8000
```

Open [the local game](http://127.0.0.1:8000/). Click to capture the pointer and use C to crouch. For the [landmark frame test](http://127.0.0.1:8000/#landmark-test), use a fresh landscape tab and keep it visible.

With Playwright and Chromium installed, the phone-layout check walks into the courtyard, moves the camera and reloads a save.

```sh
python3 tools/test_web_courtyard.py http://127.0.0.1:8000/ --captures build/courtyard
```

## Campaign and browser regression tests

After import, run the campaign in isolated profiles. Use one or two jobs on a shared machine. The report requires all named objectives, each chapter transition, both paths out of the train chapter, four kinds of missed departure, nine routes back to the cover and two complete journeys. The reply test covers each menu choice through both touch and a controller. The save matrix also reopens 1,080 combinations of arrival route, slate, arch and journal entry. It tests individual cases and does not enumerate every order in which a player can act.

```sh
python3 tools/campaign.py --out build/campaign --jobs 2
godot --headless --fixed-fps 60 --script res://tests/reply_matrix.gd
godot --headless --fixed-fps 60 --script res://tests/kept_memories.gd
```

For chapter stills, run [the capture script](tests/campaign_camera.gd) with a display, a writable absolute CAPTURE_DIR and a clean profile. Use the same fixed timestep. The game keeps simulating between samples. Clip timing measures simulated time, so use [matched frames](tools/matched_frames.gd) separately to profile rendering.

On a host with a per-file size limit, split the compressed pack into a fresh directory after web_pack.gd. Keep every applicable third-party notice alongside the export. The WebKit checks require GTK 3, WebKitGTK 4.1, PyGObject, an unobscured display and WebGL 2. Each run uses a new browser profile. The phone check uses synthetic touch and viewport changes. It cannot measure hardware performance or certify Safari on an iPhone.

```sh
python3 tools/split_web.py build/web build/split
python3 tools/test_webkit.py build/split --mode desktop --captures build/desktop
python3 tools/test_webkit.py build/split --mode phone --interrupt-transfer --captures build/phone
```

## Historical and production notes

* [Story audit](docs/1947-story-audit-2026-12-28.md) describes the evidence for the changes to the family story and its journal.

* [The setting and its sources](data/historical_notes.md) explains the dates, the geography and the distinction between historical accounts and the family's story.
* [Historical claims](data/historical_claims.json) records the evidence, where a detail appears and questions for independent review. [Places of refuge](docs/punjab-landmarks.md) describes the three architectural studies.
* [Language review](data/language_review.md) contains questions for Punjabi readers. Run `python3 tools/reading_list.py --strict --csv readings.csv` to make a review sheet.
* [Credits and permissions](assets/CREDITS.md) covers the art, fonts, map, figures, synthetic sound, AI assistance and engine notices. Retired material stays outside builds and review packages.

Historical and language review, rights confirmation, recorded performances and independent playtesting remain open. Earlier browser builds can differ from this branch.
