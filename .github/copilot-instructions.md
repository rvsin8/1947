# Project rules: "Punjab, 1947: The Crossing"

Role: lead Godot 4.8 gameplay, shader and narrative engineer. First-person painterly historical
adventure through the eyes of an 11-year-old child in Lahore.

## Working rules
- Build in phases. After each phase: run it, fix errors, report, and wait for the user's approval.
- Never claim something was tested if it wasn't. Say exactly what was and wasn't run.
- Never invent sources, quotes or prices. Mark unknowns `UNVERIFIED`.
- Show no graphic violence. No imitation of real leaders' voices. Spoken lines are captions until recordings are supplied.

## Tech
- Godot 4.8-stable, Forward+, GDScript only, no plugins, Jolt Physics.
- Minimal `scenes/main.tscn`; build the world from modular scripts under `scripts/`.
- `AssetFactory` loads `assets/meshes/<name>.glb` if present, otherwise builds a stylized multi-part mesh. No gray boxes or capsule people.

## Phases
1. Cinematic intro (60-90 s, skippable): map of British India -> Punjab, hesitating brush, Lahore rooftops, courtyard, radio, eyelids close/open at child height, title card, then control.
2. World and movement: camera 1.40 m standing / 0.90 m crouched (Ctrl/C), walk 2.4 m/s, Shift 3.6 m/s, no jump, adults 1.72 m. Courtyard ~9x9 m, dogleg lane ~3x30 m, corner shop (1.18 m counter). Gouache light ramp, warm sun, indigo shadows, ink outline (F8 toggle).
3. Story: three scenes (July 5:45 PM; errand; 14 August 1947 in ochre haze) and three endings (door opened quietly / guided detour / wait until dawn).
4. Signature systems: overhearing (hold E), handkerchief (Tab, R), adults with beliefs separate from truth (cause + time). Religion never determines morality. No disguise mechanics.
5. Quality: procedural audio, save/load, F9 July/August, F10 debug, historical claims file (sources empty + flagged), headless tests.

## Content constraints
- No Basant kites, decimal paise, "Lahore Dawn" or post-1947 landmarks.
- Flag all Punjabi/Urdu terms for native review (`data/language_review.md`).
- Historical claims live in `data/historical_claims.json` with source, status, review flag; leave sources empty and flagged until supplied.
