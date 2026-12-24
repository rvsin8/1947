# Punjab, 1947: The Crossing

First-person painterly historical adventure in Godot 4.8 (Forward+, GDScript, Jolt). Project rules: `.github/copilot-instructions.md`.

## Status
- Phase 1 (cinematic intro): runs start to finish in Godot 4.8-stable on Linux, both headless and rendered with Forward+ on a software Vulkan driver. **Not yet checked** on a real GPU, on Windows or macOS, or by ear.
- Phases 2-5: not started.

## Run
Open the folder in Godot 4.8 and press F5. Skip the intro with Space, Enter or Esc.
After the intro, Esc releases or captures the mouse; left-click also recaptures it.

## Layout
- `scenes/main.tscn` minimal root; `scripts/main.gd` starts the intro.
- `scripts/core/` AssetFactory (loads `assets/meshes/<name>.glb` or builds stylized meshes), captions.
- `scripts/intro/` director (timeline), map, Lahore rooftops shot, courtyard stage.
- `scripts/audio/procedural_audio.gd` generated ambience.
- `shaders/` map, rooftop layers, gouache and paint-post shaders.
- `assets/textures/` map sheets and rooftop picture layers; `assets/fonts/` map lettering. Sources and licences: `assets/CREDITS.md`.
- `data/language_review.md` Punjabi/Urdu terms flagged for native review.
- `data/historical_claims.json` every historical claim the game makes, unsourced and flagged for review.
