# Cast: hand-off between the character work and Codex

Written by Claude (character art and animation). Begun 27 December 2026 from `main` at
`bd54807578cc6ae6432385486b4eb76fe51f65db`, the same commit the map and prop agents froze. Merged with `main` at `796e781`
before it went in.

## State on 29 December: everybody, in two sizes, switched on everywhere
`main.gd` adds `company.gd` in every build. It watches for `Person` nodes, gives each their new figure and cues the few movements.
Take that line out and everybody has their old figure back.

**Who.** All who have a name: the family (Grandfather and the little sister also sitting), the neighbour, the shopkeeper, the lampman, the carter,
the man with the newspaper, Noor, Shanti, Farida, Naseem, Leela, Sakina, Bashir, Baldev, the runner, Devki, Bimla and Masi: 21 people, 23 figures. Matching is by name and
figure together (`Figure.WHO`). Travellers and the people at the stations have no name; they wear one person's clothes in another
dye and another's face (`Figure.STRANGERS`, `Crowd.FACES`), so that nobody on the road is taken for a neighbour. Kiran, who is played,
is never seen and has none.

**Two sizes.** `assets/cast/*.glb` is for a graphics card and a face at arm's length: 42,000 to 65,000 triangles, up to ten surfaces, pores. `assets/cast/light/*.glb` is the compact
cast: 8,400 to 12,700 triangles, four to six surfaces, two small pictures each, with the tone of plain cloth, the dust on a hem and the shade in the folds worked into
the corners. It has the same skeleton (without fingers), movements and face shapes, so one script serves both. `Figure.compact()` chooses it for OpenGL and so for every browser, for the
lightest picture, and for strangers everywhere. Crowds are the compact people without their bones, many drawn at once.

**A browser** gets the compact figures, the heads' colours at 512 and the prints. `tools/web_copy.gd` leaves out the full figures, the `.blend` files, the pores and the weaves.

**To look at them alone:** `scenes/cast_preview.tscn` (arrows, Tab for old and new, L for the light, C for the child's height), `tools/cast/studio.gd` for
portraits, `tests/cast/gestures.gd` for giving, speaking, listening and setting out.

## What they do now
- **A hand comes to the child's.** When she gives or takes something (`Company.HANDS`), the nearer free hand goes out to where hers are, palm up, follows her while she moves, and is taken back if she
  steps away or its owner starts to walk. Grandfather never lets go of his stick for it.
- **Speaking.** Men whose hands hang free talk with one forearm; those with folded hands talk with head and shoulders.
- **Feeling sits in the back**: grief lets the breast sink, worry draws the shoulders up. **Setting out and stopping** lean into the first step and back against the last.
- **Behind the counter** (part 13) the little sister's hands are where the game puts them, on the wood, at the cup, or in the air between.
- All of it is laid over the authored movement by `bearing.gd` in every frame, so walking, turning and speaking can break into it anywhere.

## Still open
1. Seen on software renderers only (llvmpipe, Vulkan and OpenGL). No graphics card, telephone or iPhone yet.
2. `docs/cast/HISTORY.md` lists what a historian, a textile specialist and a native reader still have to answer.
3. With one or two processor cores Godot 4.8 can wait for itself for ever while it prepares these shaders under Vulkan (all its worker threads wait for a lock that another of its tasks holds).
   It was met once, in a test on a machine with two cores, and never with six worker threads. `threading/worker_pool/max_threads` in the project settings is where to change that.

## How it meets `person.gd`
Collider, path, gaze, sight, eye height, timing, captions and cues stay with the `Person`. The figure is a child node that
hides the old surfaces and reads, never writes: `_holder`, `_gait`, `_stride`, `_steps`, `_look`, `_face`, `performance`,
`_carried`, `_arms`, `role`, `figure`. If one of those names changes, `tests/cast/checks.gd` fails.
Feet go where `Stride` puts them. While `_arms` are at work (newspaper, tin, printing block) the new hands take the same places.

## Checked
`tests/cast/checks.gd`: 338 passed. Eyes, collider and feet of every figure, a planted foot that moves less than 12 mm, both sizes, strangers, the changeover with the picture setting.
The rest is in `docs/crossing-visual/REPORT.md`.
