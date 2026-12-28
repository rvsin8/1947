# Cast: hand-off between the character work and Codex

Written by Claude (character art and animation). Begun 27 December 2026 from `main` at
`bd54807578cc6ae6432385486b4eb76fe51f65db`, the same commit the map and prop agents froze. Merged with `main` at `796e781`
before it went in.

## State: in the tree, switched off
The game plays and looks as before until one line is added. Nothing outside these folders was changed:
`assets/cast`, `scripts/cast`, `shaders/cast`, `scenes/cast_preview.tscn`, `tools/cast`, `tests/cast`, `docs/cast`.

**To switch it on**, once the campaign has been verified, add this at the end of `_build_world()` in `scripts/main.gd`:

```gdscript
add_child(preload("res://scripts/cast/company.gd").new())
```

`company.gd` watches for `Person` nodes, gives those it has a figure for their new one, and cues the few movements. Take
the line out and everybody has their old figure back.

**To look at them alone:** run `scenes/cast_preview.tscn`. Arrows, Tab (old and new), L (light), C (child's height).

## Before it is switched on, or exported
1. **Size of the downloads.** All four export presets use `all_resources`, so `assets/cast` goes into every build from now
   on, switched on or not: about 31 MB imported, against a web download of 43 MB. If a build is made before the cast is
   switched on, add `assets/cast/*` to that preset's `exclude_filter`. For the browser, `tools/web_copy.gd` needs a rule
   such as `["assets/cast/textures/*", 512, 0.86]`.
2. Figures were only seen on software renderers here (llvmpipe, Vulkan and OpenGL). No graphics card, telephone or real browser yet.
3. `docs/cast/HISTORY.md` lists what a historian, a textile specialist and a native reader still have to answer.

## Who has a new figure
Mother, Father, Grandfather (standing and on his bed), the little sister (standing and on the ground), the neighbour across
the lane, the man with the newspaper. Matching is by name and figure together: Sakina, Devki, Leela and the others who
wear Mother's or the neighbour's old figure keep it. So do the shopkeeper, lampman, carter and travellers. The child who is
played is never seen and has none.

## How it meets `person.gd`
Collider, path, gaze, sight, eye height, timing, captions and cues stay with the `Person`. The figure is a child node that
hides the old surfaces and reads, never writes: `_holder`, `_gait`, `_stride`, `_steps`, `_look`, `_face`, `performance`,
`_carried`, `_arms`, `role`, `figure`. If one of those names changes, `tests/cast/checks.gd` fails.
Feet go where `Stride` puts them. While `_arms` are at work (newspaper, tin, printing block) the new hands take the same places.

## Checked, on the merged tree
- `tests/cast/checks.gd`: 178 passed. Eyes, collider and feet of all eight figures; a planted foot moves less than 12 mm.
- `tests/run_tests.gd` with everybody in new figures, by way of `tests/cast/with_cast.gd`, for company, footing, leather,
  world, radio, talk, handwork, finale, september, sunday and gate: 348 passed, 0 failed.
- `tests/family_performance/rehearsal.gd` without and `tests/cast/same_story.gd` with them: the same gameplay trace,
  `b194f39a55fd7cce0deebcc06d703b1d53b482a14408952e393aa7fdfe733922`.
- **Not run with the new figures on the merged tree:** the other groups of `run_tests.gd`, the exported builds, a browser.
