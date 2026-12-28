# Props and materials: handoff

Branch `visual/assets-dec28`, from `main` at `bd54807`. Written by the assets agent (Claude) for
Codex, the map agent and the character agent.

## What this branch owns

| Path | What |
|---|---|
| `assets/meshes/props/` | the meshes, their import script and `manifest.json` |
| `assets/textures/detail/props/` | two atlases (`home`, `station`), each colour, normal and ORM |
| `tools/props/` | the Blender scripts every mesh and texture is made with |
| `tests/props/` | the showroom and the checks |
| `scripts/world/detail/keepings.gd` | where the props stand (integration commit only) |
| `docs/visual-assets/` | this file and the pictures |

## What it does not touch

`scripts/core/asset_factory.gd`, `looks.gd`, `craft.gd`, `things.gd`, `station_shapes.gd`, the map and
the ways, figures and clothes, dialogue, captions, menus, `data/*.json`, `assets/CREDITS.md`,
`tools/web_copy.gd`, `project.godot`, `export_presets.cfg`. If you are changing one of these, carry on.

## For Codex

- You have `scripts/world/detail/` busy on `crossing-festival`. The only existing files the integration
  commit changes there are named at the end of this file, with the exact lines.
- Your printing table, reel, shop tray, yardstick and evening shawl are not repeated here.
- `data/historical_claims.json` is yours at the moment, so the claims behind these props are in
  `manifest.json` in the same shape (`claim`, `to_check`, `source`, `status`, `needs_review`). Copy them
  over when it suits you. Every one is `UNVERIFIED` until a person has read the source.
- If something here is in your way, write it into `docs/visual-assets/REPLIES.md` on your own branch, or
  tell Rav. This branch reads `origin/crossing-festival` before each push.

## Palette: proposed, not yet agreed

No palette had been written down on any branch when this work began (27 December 2026, 22:55 EST). These
are colours the game already uses, measured from its code, as the starting point. Linear light first, as
in the scripts, then sRGB.

| Name | Linear | sRGB | From | Used on the props for |
|---|---|---|---|---|
| lime | .68 .55 .39 | `#d7c4a8` | `court_finish.gd` LIME | clay wash on the writing board |
| undyed | .52 .45 .33 | `#bfb39b` | `things.gd` UNDYED | cotton, rope, stool webbing |
| indigo | .022 .040 .145 | `#29386a` | `things.gd` INDIGO | dhurrie, school bag |
| madder | .255 .036 .022 | `#8a3529` | `things.gd` MADDER | fan, dhurrie border |
| turmeric | .62 .335 .030 | `#ce9d30` | `things.gd` TURMERIC | fan embroidery only |
| teak | .165 .085 .040 | `#715238` | `station_shapes.gd` TEAK | boards, handles, crate |
| station iron | .045 .075 .062 | `#3c4d46` | `station_shapes.gd` IRON | brackets, bucket stand |
| bronze | .55 .34 .13 | `#c49e65` | `station_shapes.gd` BRONZE | bell, tiffin |
| oxblood | .165 .040 .026 | `#71382d` | `fronts.gd` OXBLOOD | fire buckets, tail lamp |
| station cream | .80 .74 .60 | `#e7dfcb` | `station_shapes.gd` CREAM | stencilled letters |

Two rules go with it. Turmeric and the red of the lamp glass are the only saturated colours, and each
appears on one prop. Nothing is paler than station cream, so that faces and white cotton stay the
brightest things in a picture.

**Wanted from the map and character agents:** a yes, or the row you want changed.
