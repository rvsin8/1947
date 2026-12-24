# Punjab, 1947: The Crossing

![Cover: a boy sits on a wall above a crowded refugee camp](assets/cover/cover.webp)

*After a photograph by Margaret Bourke-White, Delhi, 1947. Permission to use it has not been confirmed: see `assets/CREDITS.md`.*

First-person painterly historical adventure in Godot 4.8 (Forward+, GDScript, Jolt). Project rules: `.github/copilot-instructions.md`.

## Status
- Phase 1 (cinematic intro): runs start to finish in Godot 4.8-stable on Linux, both headless and rendered with Forward+ on a software Vulkan driver. **Not yet checked** on a real GPU, on Windows or macOS, or by ear.
- Phases 2-5: not started.

## Run
Open the folder in Godot 4.8 and press F5. Space, Enter or a click leaves the cover and starts the 90-second intro; Space, Enter or Esc skips it.
After the intro, Esc releases or captures the mouse; left-click also recaptures it.

## Layout
- `scenes/main.tscn` minimal root; `scripts/main.gd` shows the cover, then starts the intro.
- `scripts/core/` AssetFactory (loads `assets/meshes/<name>.glb` or builds the mesh), the mesh kit it builds with, captions, lettering.
- `scripts/intro/` cover, director (timeline), map, split screen of painted scenes, Lahore rooftops shot, courtyard stage.
- `scripts/audio/procedural_audio.gd` generated ambience.
- `shaders/` map, painted scenes, rooftop layers, plaster walls, surfaces, leaves, sky and paint-post shaders. `gouache.gdshader` is not used at the moment.
- `assets/cover/` cover and icon; `assets/textures/` map sheets, painted scenes, rooftop picture layers and courtyard materials; `assets/fonts/` lettering. Sources and licences: `assets/CREDITS.md`.
- `data/language_review.md` Punjabi/Urdu terms flagged for native review.
- `data/historical_claims.json` every historical claim the game makes, unsourced and flagged for review.
