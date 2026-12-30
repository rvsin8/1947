# Bounded clean-checkout verification · December 30, 2026

Source `668a9bdc60181ba491e22f5ea200f043b37200f3`, clean Mac arm64 clone, Godot 4.8 stable official `6b1d9928d`. The editor and tests used a temporary home whose Godot data directory was verified before running; existing player saves were not accessed. No build was published.

## Repeat the scoped checks

Use the full installed executable path on a Mac without a shell alias:

```sh
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path . --editor --import
"$GODOT" --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd -- menus story_notes recent_lines spoken_hours clearance country_reload
python3 tools/reading_list.py --strict
python3 tools/check_landmarks.py --godot "$GODOT"
```

| Check | Result | Local log SHA-256 |
| --- | --- | --- |
| Editor import | Exit 0 | `6965917eee9dfb2cb368ed82c3cf0bcdefce8cdf9e3fa30b49a6878fe0b67ff3` |
| Six selected story, UI and reload groups | 1,463 checks passed; 0 failed | `23239906aaa0186f5f5adfa1af3d4d8853b859d13c0a2219b0dc0adc288ae217` |
| Reading ledger | 1,315/1,315 present; zero missing or unreferenced | `8aa942c403b0bf9ed6b074781763861971088f0c0315e7d3d414f943e0de2fc6` |
| Landmark checks | 13/13 passed (including both touch layouts) | `e74f3439a2ecb6e2c81884c503b12690090f5efafc07416da613b37f3c485b40` |

The first landmark command without the executable flag failed with missing `godot` on PATH; the explicit executable run passed. No script/parse errors appeared in the four completed logs. The local log hashes identify the recorded evidence; timings vary and are not performance benchmarks.

These are scoped headless tests, not the full campaign or exported browser/native-device acceptance. Punjabi idiom review, historical questions, recorded performances, rights review, GPU/mobile playback and fresh complete campaign/export remain open. See [release checks](1947-release-contract.md). No manuscript, scene, dialogue, original cover or game asset was changed by this record.
