# The visual pass of 29 December 2026

What was changed in the light, the streets, the people, their movement and the lettering, how it was checked, and what
was not. Begun from `7204fe8`; merged with the work that reached `main` in the meantime (`3904a75`, `3d2dde3`, `25fa2e1`, `6957a3e`).
The story, its choices, its endings and the time table were not touched. No score is claimed here.

## What changed

**Light.** The light baked for the lanes was too bright on the upper walls and knew nothing of undersides. Every probe is now
fitted to a million points on the walls themselves, and two empty channels say what a face turned down, and an upright one,
gets. Amritsar's square, lane and yard have a volume of their own. The method, the error tables and the way to bake it again are in
[docs/lane-light](../lane-light/README.md).

| Skylight against path tracing | even light | before | now |
|---|---|---|---|
| Lahore, 4,000 points | 0.173 | 0.072 | **0.050** |
| Amritsar, 3,000 points | 0.196 | no bake | **0.042** |

Undersides in Lahore are still the weakest place: half of their variation is explained (it was 42 %).

**Streets.** Amritsar had plain ochre blocks for a skyline. It now has houses of bare and limewashed brick with cornices, pierced
parapets, rooms on the roofs and carved wooden bays, a gatehouse over the two arches, and at the end of the platform the louvred
annex that came from `main`. Lahore's far town is made of the same quarter's houses instead of boxes. What of this is known and what is
invented is in the register (`katra_wood_fronts`, `katra_square`, `katra_hour`), and all of it still asks for review.

**People.** 21 people have a face, a build and clothes of their own, in two sizes. Browsers, OpenGL, the lightest picture and
crowds get the compact one: 8,400 to 12,700 triangles instead of 42,000 to 65,000. See [docs/cast](../cast/HANDOFF.md).

**Movement.** A hand comes to meet the child's when something is given, men with free hands talk with one of them, feeling shows in
the back, and starting and stopping shift the weight. It is laid over the walk in every frame, so anything can break into it. The hands on
bundles, blanket and newspaper and between the two sisters are the work on `main`; both now run on both sizes of figure.

**Lettering.** Captions and prompts stand on a soft shade instead of in boxes, the day and place are set like the head of a
letter, and what the child means to do is underlined with the running stitch of her handkerchief.

## A fault that was found on the way

Seen from the side, the catchlight in an eye could come out as no number at all, and the skin's soft light spread it into a
black patch over half a face. It was met on the software Vulkan driver, in one view of part 1. The catchlight is now
reckoned with a function that has no such case, and ten views round the same face are clean.

## What was run

The game's files on this branch have the SHA-256 `fabeae4e…91da44`, as `tools/qa_release.py` reckons it. Everything below ran on exactly those files.

| Check | Result |
|---|---|
| Whole campaign, 122 groups, both full walks among them | **150,543 passed, 0 failed** (the base had 150,286 in 122) |
| Its ten companions (saves, replies, station choices, letters, visibility …) | 2,889 passed, 0 failed |
| Figures, grips, newspaper | 338, 121 and 972 passed |
| The sisters' hands, Forward+ and OpenGL | 47 and 47 passed |
| Light against rays through the collision | 21 passed |
| Landmarks | 13 of 13 |
| Register of claims, Lantern companion, reading list | pass; 142 claims; 1,315 readings present, native review outstanding |
| Exported browser pack | contents check passes; both full walks 57, menus, touch, notes and Continue 498 passed |
| WebKitGTK 2.52, telephone screen with touch | complete: lost download, turning the screen, pause, reload, Continue, killed process |
| WebKitGTK 2.52, desktop | complete: pointer lock, pause, reload, Continue, killed process |

The first full run found one fault, a register entry that named a folder instead of a file. It was mended and everything was run again.
The WebKit check still expected Continue to go back to the first view of the yard. Since the pass on `main` the game keeps where the child stood,
so the check now compares with that place (6.5 of 255 apart; the first view is 33 apart).

## What it costs

The same views at 1280 × 720 on Forward+, `7204fe8` against this tree. Main's two passes are in the right-hand figures too.

| View | draws | | million triangles | | video memory, MB | |
|---|---|---|---|---|---|---|
| | before | now | before | now | before | now |
| 1, the family | 1916 | 1935 | 6.08 | 6.70 | 681 | 671 |
| 2, the door | 1060 | 1080 | 3.82 | 4.47 | 662 | 650 |
| 4, the lane | 1649 | 1656 | 5.22 | 5.80 | 750 | 782 |
| 5, the bazaar | 1059 | 1085 | 3.66 | 4.30 | 731 | 763 |
| 7, packing | 1707 | 1732 | 5.51 | 6.20 | 742 | 677 |
| 8, by the shelter | 1966 | 1995 | 6.58 | 7.17 | 899 | 949 |
| 9, dusk | 2638 | 2568 | 11.93 | 12.73 | 870 | 804 |
| 10, the carts | 1224 | 1221 | 4.40 | 4.99 | 870 | 764 |
| 11, leaving Lahore | 1929 | 1797 | 8.25 | 6.94 | 976 | 975 |
| 12, arrival | 1034 | 1163 | 5.02 | 3.64 | 780 | 889 |
| 12, the square | 1116 | 1238 | 6.87 | 6.15 | 799 | 889 |
| 12, the lane | 612 | 683 | 3.64 | 3.41 | 799 | 889 |

About 0.6 million triangles more in Lahore, most of them in the far town, and some 100 MB more in Amritsar for its light and brick. One frame of the lane
took a median of 4.28 s before and 4.58 s after the light and the far town (20 frames, software renderer, measured before the merge with `main`): 7 % more.
What that is on a graphics card is not known.

The browser's game file grew from 38.5 to 52.8 MB, chiefly by the compact cast, with its 400 pieces in Lahore unchanged; packed, the whole
download is 60.5 MB.

## Not verified

* **No graphics card, telephone, tablet or iPhone has run this.** All pictures and times come from software renderers (llvmpipe) on two
  processor cores. They compare one version with another; they are no frame rate.
* Browser checks ran in WebKitGTK on Linux, with synthetic touch. That is not Safari on a device.
* The history of dress, joinery and house fronts, and the Punjabi, still need the reviewers named in `data/historical_claims.json`
  and `docs/cast/HISTORY.md`. 54 of 142 entries are `UNVERIFIED` and 33 are fiction, and they say so.
* Godot 4.8 can wait for itself for ever while it prepares these shaders under Vulkan with only two worker threads. It was met
  once, in a test, and never with six. `threading/worker_pool/max_threads` is left at the engine's default.
* Nobody outside the project has judged the pictures.

## To look for yourself

```sh
# The same views of all thirteen parts, on this tree or on an older one (copy the file there)
godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/vision/chapters.gd -- /ABSOLUTE/OUT
# Continuous play, 15 pictures for each second of the game
CAPTURE_DIR=/ABSOLUTE/OUT CLIP_BEAT=radio CLIP_FIRST=15 CLIP_COUNT=180 PICTURE=0 \
  godot --path . --fixed-fps 60 --script res://tests/campaign_camera.gd -- july
```
