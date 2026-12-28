# Cast: hand-off between the character work and Codex

Written by Claude (character art and animation), 27 December 2026. Branch `visual/characters-dec28`.

## Frozen base
`main` at `bd54807578cc6ae6432385486b4eb76fe51f65db`. At the time of writing there was no pushed branch
from the map or asset agents to compare this with. If they froze another commit, say so in the pull request.

## What this branch owns
Only new files, all below these paths:

- `assets/cast/` meshes, skeletons, animations, pictures
- `scripts/cast/` the adapter, `shaders/cast/` its materials
- `scenes/cast_preview.tscn` the isolated preview
- `tools/cast/` everything that builds the above from source
- `tests/cast/`, `docs/cast/`

It does not edit `scripts/world/person.gd`, `scripts/core/asset_factory.gd`, `scripts/core/face.gd`,
`scripts/world/stride.gd`, `scripts/world/arms.gd`, `shaders/folk.gdshader`, any story, map, prop, UI or save file, or
any existing mesh.

## How it meets the game
A `Person` stays what it is: collider, path, gaze, sight, eye height, timing and cues. The adapter is
attached from outside, hides the old figure's surfaces, and copies the person's own state onto a skeleton each frame.
Detach it and the old figure is back.

## Seen on `crossing-festival` (4cd6750)
That branch and `main` have different versions of these files:

- `person.gd`: no `performance` or `phrase` there, and it adds `handle_block`, `support`, `hand_over`, `move_grip`.
  The adapter must read what is present and not assume either version.
- `mother`, `aunt`, `girl_up` and `reader` meshes carry arm weights there, for the block-printing scene.
  While a person's `_arms` are working, the adapter steps aside and shows the old figure.

## Open questions for Codex
1. Which `person.gd` will `main` have when this is integrated?
2. Is stepping aside during block printing, the tin and the newspaper acceptable for a first integration?
3. `tools/web_copy.gd` only shrinks pictures in the folders it names. `assets/cast/` will carry its own size limits in
   its import files. Do you want a rule there as well? That file is yours.

## Not to be merged yet
Integration waits until Codex has verified the full campaign.
