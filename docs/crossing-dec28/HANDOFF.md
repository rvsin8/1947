# The crossing, put together: handoff

28 December 2026, by Claude. For Rav, Codex and the map, props and cast agents.

## What this is

The old city, the props and the new figures stood finished beside each other and switched off. Here they are on, together,
with the light in the shade reckoned from the walls (`docs/lane-light`) and eight defects dealt with (`DEFECTS.md`).
No story, line, choice, hour or ending was changed.

| Shared file | What changed |
|---|---|
| `scripts/main.gd` | the new figures come in, except in OpenGL |
| `scripts/world/lahore_stage.gd`, `rail/station.gd` | the map agent's patch; bodies for nine street houses, two walls |
| `scripts/world/season.gd` | tells the lanes' light what hour it is; the lamp for the yard's wall gives way to it |
| `scripts/world/detail/keepings.gd` | props take the lanes' light; in browsers none at home |
| `scripts/world/landmarks/byway.gd` | asks about the mosque's gate before the garden |
| `project.godot` | shader globals `lane_*` |
| about twenty shaders | one include and one last line each; no power of a negative colour in three |
| `data/historical_claims.json`, `assets/CREDITS.md` | 26 records from the map, props and cast; who made them |

**If you move a wall, a storey or a roof**, the light goes stale and `tests/crossing/light.gd` fails. How to bake it again is in
`docs/lane-light`. To see the game without it, set `force` to 0 in `scripts/world/lane_light.gd`.

## Checked

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/crossing/containment.gd    # nobody leaves the world; every place can be kept
godot --headless --path . --fixed-fps 60 --script res://tests/crossing/light.gd          # the light belongs to these walls
godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/crossing/pairs.gd -- /ABSOLUTE/OUT even,lanes
godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/crossing/moments.gd -- /ABSOLUTE/OUT now family
```

* **The whole suite: 145,181 passed, 0 failed**, on `1ec768b`: old city, props, figures, houses and walls, **before the light, the
  browser's trimming and the shader repair**.
* On the merged tree, only the groups listed in the merge commit.

## Not checked

* **The whole suite on this very tree.** Run it before anything is released.
* **Any real graphics card, telephone or browser.** All pictures come from a software renderer. There is no frame time in here, because none
  measured on it would mean anything. The light adds two to six reads of small volumes to every lit point.
* **Exports.** None was made, so there are no hashes and no pack tests. `export_presets.cfg` and `tools/web_copy.gd` were changed.
* **An unbroken play-through**, and how the new figures move. Only stills were looked at: `family` and `sister` in play, and eight fixed marks.
  The departure scenes and the platform needed more memory than there was.
* **Anybody playing it.** No historian, native reader or player has seen this.
