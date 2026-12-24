# Punjab, 1947: The Crossing

First-person painterly historical adventure in Godot 4.8 (Forward+, GDScript, Jolt). Project rules: `.github/copilot-instructions.md`.

## Status
- Phase 1 (cinematic intro): written, **not yet run in Godot** (no engine available in the build environment).
- Phases 2-5: not started.

## Run
Open the folder in Godot 4.8 and press F5. Skip the intro with Space, Enter or Esc.

## Layout
- `scenes/main.tscn` minimal root; `scripts/main.gd` starts the intro.
- `scripts/core/` AssetFactory (loads `assets/meshes/<name>.glb` or builds stylized meshes), captions.
- `scripts/intro/` director (timeline), hand-painted map, Lahore stage.
- `scripts/audio/procedural_audio.gd` generated ambience.
- `shaders/` gouache and paint-post shaders.
- `data/language_review.md` Punjabi/Urdu terms flagged for native review.