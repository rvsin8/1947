# Punjab, 1947 — December 25 release verification

[Play the game](https://rvsin8-punjab-1947.netlify.app/) · [GitHub release commit](https://github.com/rvsin8/1947/commit/d48d1bd2738090879f44549df4859921adfd5301) · [Netlify deployment](https://6b2f2faf3de96baa7e3da365--rvsin8-punjab-1947.netlify.app/)

This is the archived verification report for the already-published commit, not a report on newer private work. The attached text logs are original archive entries, not a fresh run. Pictures and the recordings remain in the private review archive.

Choose **The morning train** from the cover to enter 13 August. For the changes around the household, begin the story in July and revisit the courtyard on 14 August.

## Reproduction

See [Replay.md](Replay.md) for the courtyard capture and scene-check commands. The archived source tree is pinned below.

## Verification

All runs used Godot 4.8 stable. Source work began at b9a76a5c7a6f7971551bcfd7d0872e9b50823808. The courtyard branch reached ba810862882440f8fee572276f48e68892d8da1c. The published GitHub commit combines the passes. Its fetched tree and the tested integration tree both equal d3e653416cd341bda2f3f513efafd407be22ec7d.

| Check | Result | Scope |
| --- | ---: | --- |
| Repository suite | 3,567 passed | All 32 groups across general, July, silent, Sunday, road, other and wild runs |
| Station | 358 per mode | Seven simulated rider outcomes, with and without GL batching |
| Real keyboard replays | 7 and 4 passed | Four aboard and missed train |
| Family | 205 per mode | Identical gameplay traces, plus 10 interruption checks |
| Courtyard | 297 per mode | Real chapters, comparison and ink keys, repair, movement and sightlines |
| Shelter | 10 passed | Both directions and mid-route resumes. The old route fails six checks in baseline-shelter.log |

The release also fixes a lampman walking through a post and updates the original tests to play through 13 August. An early family run crashed during concurrent rendering. The successful rerun and the GL run agree. Some headless runs logged ObjectDB warnings at shutdown. An isolated reproduction identified the dummy audio mixer. These warnings remain open.

## Rendering

Matched samples use the same 14 named views on each side, excluding the additional door angle and motion. The numbers below are medians. The timing includes synchronous pixel readback on a CPU software renderer under variable concurrent load. It cannot predict player frame rates or establish a performance regression.

| Renderer and output | Draw calls before → after | Milliseconds before → after |
| --- | ---: | ---: |
| Compatibility at 1152 × 648, preset 1 | 1,007 → 1,019.5 | 2,001 → 3,040 |
| Forward+ at 768 × 432, preset 2 | 1,052 → 1,057 | 791 → 828 |

The capture logs also include landscape phone-sized views and continuous turns. No physical phone or dedicated GPU was tested. A local WebKit run stalled under load. The next run, using a diagnostic copy of the page with the same game data, loaded WebGL 2, accepted Down and Enter and rendered the playable scene shown in Pictures/web.png.

## Release check

Netlify built the pinned GitHub source with a verified Godot executable and web template. Deployment 6b2f2faf3de96baa7e3da365 became the current production version. The page returned HTTP 200 with noindex. The runtime configuration and JavaScript matched the local export. A range request to the immutable deployment returned the game pack directory with the same ETag as the production pack. Its 466 paths and all 77 compiled game script digests matched the local build. Only 23 compiled scenes had different digests. A second clean export from the fetched GitHub commit changed exactly those same 23 files between local builds. See Checks/live-index.log and Checks/rebuilt-scenes.txt.

The live browser timed out and full downloads were interrupted. The directory comparison checks the published index. It does not independently verify every byte served or certify production playback. The existing artwork permissions still need review before festival publicity.
