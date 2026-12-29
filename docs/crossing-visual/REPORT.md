# The visual pass of 29 December 2026

What was changed in the light, the streets, the people, their movement and the lettering, how it was checked, and what
was not. Begun from `7204fe8`; merged twice with the work that reached `main` in the meantime (`3904a75`, `3d2dde3`).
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

@@TESTS@@

## What it costs

@@COST@@

## Not verified

* **No graphics card, telephone, tablet or iPhone has run this.** All pictures and times come from software renderers (llvmpipe) on two
  processor cores. They compare one version with another; they are no frame rate.
* Browser checks ran in Linux WebKitGTK and headless Chromium. They are not Safari on a device.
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
