# Repeatable release checks for The Crossing

A candidate needs evidence in all ten areas. A missing result blocks the corresponding claim. Results are scoped to automated coverage on the tested platforms. This is a release procedure, not a jury prediction or an assertion of historical certainty.

| Area | Required evidence |
| --- | --- |
| Campaign | All registered groups and four supplementary walks pass. Observe every declared chapter and checkpoint, the adjacent transitions and the direct train transition, every named prompt, every way of missing the train, all six rail routes and three night routes through the book and back to the cover. Both full walks must finish. |
| Movement and interaction | Collision, reachability, re-entry, the jump, last-call boarding, failed shopping, and all 28 station choices pass. Every tested action receives an in-game response. |
| Persistence | Save matrices, broken and out-of-order memories, lost focus during a question, an unanswered and an answered Continue, desktop and phone reloads, and fresh WebKit processes all recover. |
| Browser controls | Render the real export with WebGL 2 on both profiles. Require pointer capture and release, keyboard movement, simultaneous contacts, turning the screen, functional controls in a reduced content viewport, and recovery from a withheld download. |
| Image and performance direction | Inspect gameplay frames from all 13 chapters. Exercise both character rigs and the 30, 60 and 120 Hz attention tests. Compare the same four camera positions on the same software renderer. |
| Historical evidence | Validate all 138 ledger records, review the provenance of each open issue, retain concerns and uncertainty, separate the fictional household and timetable from documented events, and check the reading list. |
| Agency and continuity | Validate the two forms of input for all reply menus, trace the changes in who knows what, test partial and complete letters, and check the final accounts. A menu selection alone cannot prove its effect. |
| Cost | Report load, frame interval, draw count, memory and payload. Demonstrate a reduction in submitted geometry in a matched shot. Require a pixel comparison with only culling changed. Report regressions and the cost of the added light field. |
| Export and evidence | Run both complete walks against the exact exported pack. Require labelled screenshots for every chapter plus an unmodified gameplay recording with game audio. Keep private evidence out of the public repository. |
| Release | Bind the merge to the tested tree, the export to its digest and the private deployment to its manifest. Compare downloaded bytes and host additions, reject anonymous access, and verify the private checklist, including unrelated project records. |

## Reproduce the game checks

Use a fresh imported Godot 4.8 checkout. Keep all generated files outside the repository. Parallel runs need multiple full copies of the loaded world in memory.

```sh
godot --headless --import
python3 tools/qa_release.py --full --campaign ../campaign --out ../decisions
python3 tools/qa_release.py --collect --campaign ../campaign --out ../decisions
godot --headless --fixed-fps 60 --script res://tools/coin_return.gd
godot --headless --fixed-fps 60 --script res://tools/sunday_reports.gd
python3 tools/reading_list.py --strict
godot --headless --verbose --fixed-fps 60 --script res://tools/lighting_soak.gd
godot --headless --verbose --fixed-fps 60 --script res://tools/audio_handoff.gd
godot --headless --verbose --max-fps 60 --script res://tools/audio_handoff.gd
godot --headless --script res://tools/web_copy.gd -- ../web-copy
godot --headless --path ../web-copy --import
godot --headless --path ../web-copy --export-pack Web "$PWD/../index.pck" > ../export.log 2>&1
python3 tools/check_web_pack.py ../index.pck ../export.log --out ../contents.json
python3 tools/pack_tests.py ../index.pck menus story_notes recent_lines touch train_resume --renderer gl_compatibility
python3 tools/pack_tests.py ../index.pck july train_last_call --renderer gl_compatibility
python3 tools/pack_tests.py ../index.pck silent east_reload --renderer gl_compatibility
python3 tools/pack_tests.py ../index.pck train_pair country_reload --renderer gl_compatibility
```

The chapter camera needs a display. It reads the actual viewport from the pack. Its checks include the PNG writes, so report them separately from the unsampled campaign. Assemble the matching engine and split web export before running the browser checks.

```sh
python3 tools/pack_tests.py ../index.pck july --chapters ../stills --renderer gl_compatibility
/usr/bin/python3 tools/test_webkit.py ../web --mode phone --captures ../phone --interrupt-transfer --interrupt-session
/usr/bin/python3 tools/test_webkit.py ../web --mode desktop --captures ../desktop --interrupt-session
python3 tools/web_proof.py ../web ../desktop ../phone --out ../browsers.json
```

Use separate clean profiles and unoccluded displays. The browser runner fingerprints the export at both ends. Review the console and the images even with a successful exit. The interruption uses WebKit's own termination API only on its disposable test view. This is a Linux WebKitGTK exercise. The smaller viewport models the content area of a phone with insets. It cannot measure iOS memory pressure, a physical notch, speaker output, or hardware frame rates.

For matched views use `MATCHED_PICTURE=2 MATCHED_BENCH=12` with `tools/matched_frames.gd`, the same resolution, GL driver and clock, and marks `july_home july_lane platform window`. The isolated culling control omits the call to `_index_court()` in a temporary copy. For comparison with the full prior release use the unmodified preceding merge. Compare the PNGs separately. Do not attribute all differences against the preceding merge to culling when light or animation has changed.

## Interpretation

The compact sky field contains 302,400 measurements from the original volume. It uses one scalar per cell to tint sheltered materials. The directional lighting in the native high-detail renderer has more information. The extra web bytes pay for a visible change in lighting. Shadow, face and floor images need inspection alongside the numerical checks.

The test harness records observed branches and state combinations. It cannot enumerate every possible continuous input sequence, certify the aesthetic quality of the story or predict festival selection. Character motion tests establish timing and target acquisition. A frame-locked film shows simulation time. Frame times come from the separate performance runs.

## Audio during play and scene changes

Godot 4.8 can retire the previous volume and routing data for a moving sound after one more frame. A busy machine can interrupt the mixer for longer than that, even at ordinary frame rates. The native game briefly takes and releases the driver lock every frame and once when the sound players leave the scene. Keep that lock empty. Web and movie builds retain their own audio paths.

Run the audio check at both speeds above. The listener moves past footsteps and a bell, pauses and resumes, then leaves while sounds are playing. The check counts mixer handoffs, measures signal on the master bus and tracks the lifetime of each active playback. It also detaches and reattaches the sound bank. These checks exercise the headless driver. Listening on the target device is a separate check.

The original stand-alone light comparison can exit before the audio mixer has retired its stream. This can produce an intermittent shutdown warning for an AudioStreamGenerator and its playback. For release checks run the lighting soak above. It executes the same comparisons four times without restarting the engine, lets the mixer and deferred deletions run after each teardown, and checks for orphan node and resource growth. Inspect its final verbose log for leaked objects as well as failed assertions.
