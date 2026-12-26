# Punjab, 1947: The Crossing

![Cover: a boy sits on a wall above a crowded refugee camp](assets/cover/cover.webp)

*After a photograph by Margaret Bourke-White, Delhi, 1947. Permission to use it has not been confirmed: see `assets/CREDITS.md`.*

A first-person story in Godot 4.8 (Forward+, GDScript, Jolt). Lahore, summer of 1947: you are eleven
years old, small and quiet, and you hear what the adults in your lane tell each other. What you tie
into the corners of your mother's handkerchief is all that your family has to go by on the night of
14 August. Project rules: `.github/copilot-instructions.md`.

## Play
**In a browser:** https://rvsin8-punjab-1947.netlify.app, on a computer or on a telephone held sideways.
About 44 MB are loaded the first time.

Choose **Places of refuge** on the cover to explore Gurdwara Dera Sahib, Badshahi Mosque
and Shri Durgiana Mandir. Walk between the Lahore sites or take the cart and train to
Amritsar. The visit has its own clock and leaves the family story save untouched.
To check rendering speed, open the [landmark frame test](https://rvsin8-punjab-1947.netlify.app/#landmark-test)
in a fresh landscape tab. Keep the tab visible through six short camera passes.
The results stay on the device.

The [research dossier and walkthroughs](docs/punjab-landmarks.md) identify which parts
of the buildings, streets and journey are conjectural.

**From this project:** open the folder in Godot 4.8 and press F5. The first start takes a while, because Godot imports the
pictures and figures. The story is kept at the beginning of each part, and "Continue" on the cover goes
on from there. After an ending it leads back to the beginning of the night, so that another way can be
taken.

It needs a graphics card with Vulkan (on a Mac, Metal). On a computer that cannot keep up, the picture
becomes simpler by itself, until you choose one under Settings, "Picture". Without Vulkan, Godot falls
back to OpenGL, where sunlit walls are a little harder.

| Key | Gamepad | On the glass | |
|---|---|---|---|
| W A S D, arrows | left stick | left thumb, from wherever it comes down | walk |
| Mouse | right stick | a finger on the right | look |
| Shift | press left stick | push the thumb further | hurry |
| Ctrl (hold) or C (on and off) | LB or B | Low | go down low |
| E | X | Use | talk, do; hold it near people who are talking to listen |
| Tab | Y | Cloth | open the handkerchief |
| R | RB | Tie, Untie | tie a knot, or untie it |
| Esc | Start | Pause | pause, settings, back to the cover |
| Space, Enter | A | tap | choose in the menus, skip the intro, turn the last pages |
| F8 | | | ink outline |
| F9 | | | look at the same place in the other month |
| F10 | | | what is believed next to what is so; 1 to 9 start at any part, 0 hears everything |

In a browser, only C goes down low, because Ctrl together with W would close the game. A click hands the
mouse to the game, and Esc takes it back. On a telephone, hold it sideways; on an iPhone, "Add to Home
Screen" in the share menu gives the game the whole screen.

- **Listening.** People go on talking while they feel alone. If they see you, or hear you run, they
  say something harmless and wait. Get out of sight, or go down low and keep still.
- **The handkerchief.** Every belief has three parts: what is said, how they know, and when that was.
  Four corners hold four knots, and one corner is taken by the coins until you have paid. By August
  only the knots are left.
- **10 August.** One cloth, and room for three of six things. Each belongs to somebody, and each comes
  back later. Then the child says goodbye in the lane and can tell the carter, the man with the
  newspaper and the neighbour one thing each. They ask how it knows; on half a thing nobody acts.
- **14 August.** Father asks how somebody knows a thing, and when. There are three ways through the
  night, and none is the right one. A child with an empty handkerchief is sent out to listen again.
- **17 August.** The line is made public, and Mother's sister lives on the other side of it. The child
  writes her a card with three lines: what, how we know it, and when that was. What was so on Thursday
  may have changed since, and only a child that goes and looks finds that out. It can also write that it
  has seen what it only heard. The day is spent at home or by the carts, after the way taken in the night.
- **What comes of it.** What Father was told in July, what lies in the bundle, who was told what, how
  the child answers its sister, and what stands on the card change who knocks, who waits by the carts, whether Grandfather
  comes along, and the page “Afterwards”. No choice is marked as right.

## Status
All five phases are built: the intro, the world, the story with its three endings, listening and the
handkerchief, and sound, saving, menus and tests. A version for browsers and telephones is built from the
same project.

- **Checked** on Linux with Godot 4.8-stable: every way through the story, played by a robot that
  presses the real keys, and the scenes looked at in pictures from a software renderer. In the browser
  version, in Chromium, the same robot played every part of the story and each of the three endings, from
  the cover to the last page. Inside the exported builds for Linux, and for Windows under Wine, it played
  the story as it was before 10 and 17 August were added. The public page was tried in parts, with
  fingers on a screen of an iPhone's shape.
- **Not checked yet:** 10 August, 17 August and what comes of them, and the finer courtyard and lanes, in
  the exported builds (they came later); a real graphics card and its frame rate, an iPhone, Safari or
  any other real telephone, Windows itself, macOS, a gamepad in the hand (only its buttons were
  simulated), and any of the sound by ear (only its levels were measured).
- **Waiting for people:** permission for the cover and the painted scenes (`assets/CREDITS.md`),
  sources for every historical claim (`data/historical_claims.json`), and a reader who speaks Punjabi
  and Urdu (`data/language_review.md`). Spoken lines are captions until there are recordings.

## Tests
```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd
```
About two minutes. Add `-- july` or other group names to run only a part; the names are at the top of
`tests/checks.gd`. The tests keep their own files and leave your story and settings alone. With
`--rendering-method gl_compatibility` as well, they run in the world as a browser gets it, with its
scenery joined into large pieces.

Run `python3 tools/check_landmarks.py` after import for the thirteen separate landmark checks.
Use `--godot /path/to/godot` to select the editor and `--project build/web_copy` to check the
imported browser assets. Rendering checks need a display and are documented in the dossier.

## Export
Install the export templates of Godot 4.8-stable (Editor, "Manage Export Templates"), then use
Project, "Export", or:
```
mkdir -p build/windows build/linux build/macos
godot --headless --path . --export-release Windows
godot --headless --path . --export-release Linux
godot --headless --path . --export-release macOS
```
The builds land in `build/`, which Git leaves alone. The one for macOS is not notarized by Apple: macOS
refuses a downloaded copy until it is allowed under System Settings, "Privacy & Security".

## The browser version
It plays on computers and telephones with WebGL 2. The project is copied first, with smaller pictures
and ready-made sounds, and the copy is what gets exported:
```
mkdir -p build/web
godot --headless --path . --script res://tools/web_copy.gd -- build/web_copy
godot --headless --path build/web_copy --export-release Web ../web/index.html
godot --headless --path . --script res://tools/web_pack.gd -- build/web
```
`build/web` then holds about 43 MB that any web server can serve; `web/page.html` unpacks the two large
files itself. To try it here, run `python3 -m http.server --directory build/web 8000` and open
http://localhost:8000.

The public page is the Netlify project `rvsin8-punjab-1947`. For a new version, upload the folder
`build/web` there, under "Deploys". `web/_headers` goes with it and asks search engines to stay away, as
long as permission for the cover and the painted scenes is missing. Netlify's free plan lays a sign of its
own over the lower right corner; the game notices and keeps clear of it. It can be switched off in the
project's settings, under "General", if the team is older than 30 October 2026 or on a paid plan.

## Layout
- `scenes/main.tscn` minimal root; `scripts/main.gd` leads from the cover to the intro, the story, the last pages and back.
- `scripts/intro/` cover and menu, director (timeline), map, split screen of painted scenes, Lahore rooftops shot.
- `scripts/story/` the parts of the story (`story.gd`), the Sunday of the bundle (`packing.gd`), its three endings, the card of 17 August (`seventeenth.gd`), every word (`script_text.gd`), beliefs and truth (`facts.gd`), what the child has done (`doings.gd`) and what became of it (`aftermath.gd`), the handkerchief, overheard talk, places and paths.
- `scripts/world/` courtyard and streets, the lane, light and air of each hour, the child, people, doors, collision. `gather.gd` joins scenery that never moves, for OpenGL.
- `scripts/ui/` captions and prompts, answers to choose from, the card, what fingers need on the glass, handkerchief, pause, settings, last pages, F8 and F10.
- `scripts/core/` AssetFactory (loads `assets/meshes/<name>.glb` or builds the mesh), the mesh kit it builds with, controls, saving, settings, lettering.
- `scripts/audio/` generated air, radio and city; steps, doors, coins and murmurs.
- `scripts/world/detail/` what makes the place look lived in, put on by `dress.gd` once the world is built: trodden ground, painted doors and windows, household things, washing, trees and grass, animals, smoke and dust. Nothing in the story depends on it.
- `shaders/` map, painted scenes, rooftop layers, walls, surfaces, people, leaves, sky, handkerchief, ink. `gouache.gdshader` is not used at the moment.
- `assets/` pictures, figures and lettering. Sources and licences: `assets/CREDITS.md`.
- `web/` the page around the browser version; `tools/` make and pack it. Also there: `make_detail_textures.py` and `make_animals.py`, which made the pictures in `assets/textures/detail/` and the animals (Python with numpy, scipy, Pillow, scikit-image, trimesh and fast-simplification; the game does not need them).
- `data/historical_claims.json` every historical claim the game makes, unsourced and flagged for review.
- `data/language_review.md` Punjabi/Urdu terms and wording flagged for native review.
