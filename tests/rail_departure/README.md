# The 8:40 train

Use Godot 4.8 stable from the project root. Times and statements about trains
in this chapter belong to the fictional story.

## Quick checks

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/rail_departure/track.gd
godot --headless --fixed-fps 30 --script res://tests/rail_departure/check.gd -- alone
godot --headless --fixed-fps 30 --script res://tests/rail_departure/check.gd -- missed
```

`track.gd` builds an isolated station and **simulates minutes**. It checks
the two chalk channels, all three clock faces, both openings, the train's
position, a late signal, crowd batching and the transfer of waiting passengers.

`check.gd` plays from the cover. The repository's Robot sends keyboard
events through the input system and walks through normal collisions. It supplies
mouse aim by setting yaw and pitch. Plays focuses answers and selects the knot.
The route never places a relative or sets an outcome. The default speeds up
long waits with the existing 5× clock. For the two departure views the clock
runs normally from about 8:38:25 until the chapter takes over. Set
`CROSSING_PACE=normal` to leave the earlier waits at 1× too.
The frame rate is fixed for reproducibility. Neither a headless run nor Movie
Maker measures how fast a player's machine runs the game. Test saves and
settings use per-process paths.

Each argument names a trip. The following starts a fresh process per trip,
reports failures and still exercises the later routes. The runner keeps all
of the original Robot's collision and engine checks. A reported failure can
accompany a completed `CHAPTER` line. Look for both.

```sh
result=0
for route in five four two found alone with_him missed
do
  godot --headless --fixed-fps 60 --rendering-method gl_compatibility \
    --script res://tests/rail_departure/check.gd -- "$route" || result=1
done
test "$result" = 0
```

The pinned game can flag a lampman in a wall near (−8.26, −1.49) on his
walk through the lane. Compare with the same script on the original tree.
A single process per trip also isolates occasional engine crashes during
loading. No failure is filtered out.

## Keyboard and mouse replay

With a window available, `events.gd` repeats the two main routes at 1× town
time. It sends keyboard and relative mouse events through Godot, including
Down twice to choose “With nobody.” The game itself focuses the last fact
on the handkerchief. The test never sets the player's angles or calls a menu
selection handler. These are automated input runs. No physical input device
is required. Run each line independently.

```sh
godot --resolution 1280x720 --fixed-fps 60 --rendering-method gl_compatibility \
  --script res://tests/rail_departure/events.gd -- alone
godot --resolution 1280x720 --fixed-fps 60 --rendering-method gl_compatibility \
  --script res://tests/rail_departure/events.gd -- missed
```

The window must have mouse capture. To draw only the selected frames use
`--disable-render-loop` and the picture variables below. This version
does not write a test checkpoint. It still uses the game's usual saves.

## Walk it yourself

On a new cover press Down, then Enter for **The morning train**. From a cover
that offers Continue, select the train by name. Move with WASD, look with
the mouse and use E at prompts. Crouch with Ctrl or C. Speak to Mother twice.
Open the handkerchief with Tab, select **The third door**, tie it with R and
close it with Tab. Go out through the lane and the open south gate. Follow the
road to the large clock. Go up the steps, turn to the slate between the arches
and read it with E.

For the two fixed views, leave Father with his original information. Walk
through the arch to the platform. When facing the track, turn right toward the
waiting woman and her trunk. The train comes to rest at 8:08. Face the hanging
clock for a while to let the woman get on. The open step beside the green post
in the second carriage is near (−13.18, 53.05) in world X and Z.

- For **alone**, go up that step, answer “With nobody.” and turn back to the
  bench and porter. Keep looking out through the doorway. Let the chance to
  jump down pass. For the barred window take a short step down the aisle to
  X −14.62 and turn back toward the platform.
- For **missed**, stand on the paving near (−13.18, 49.40). Face the same
  open doorway. Wait until the tail clears the opposite platform. The story
  continues into August.

For the other routes return home from the board. The following are the
decisions in the input script. Exact walking points and timings are in
`ROAD`, `PLATFORM` and `_with_family()`.

| Trip | Decisions | Relatives on the train |
| --- | --- | --- |
| five | Speak to the neighbour. Tell Father “The train leaves at twenty to nine.” and “With you.” Find the shoes while crouching, give Grandfather the news, follow him and board. | Mother, Father, sister, Grandfather |
| four | Give Father the same early answers. Go to the train and board without fetching the shoes. | Mother, Father, sister |
| two | Give Father the early answers. Stay at home. | Mother, sister |
| found | Wait at home until 8:26:30 to tell Father the corrected time. Stay there. | Mother, Father, sister |
| with_him | Speak to the neighbour. Leave Father uninformed. Find the shoes, tell Grandfather “I have found your shoes.” Follow him and board. | Grandfather |

## Additional paths

Use one variable before a single `check.gd` command. For example, the first
command checks an ordinary half-hour save. The second makes a checkpoint
through the story's own save routine at about 8:38 to test loading *after*
the handbell. Both go via Esc, Down, Down, Enter, then Enter on Continue.

```sh
CROSSING_RESUME=auto godot --headless --fixed-fps 30 --script res://tests/rail_departure/check.gd -- missed
CROSSING_RESUME=late godot --headless --fixed-fps 30 --script res://tests/rail_departure/check.gd -- missed
```

With `-- alone`, the auto route boards around 8:25 so the child has answered
the woman before the 8:30 save. On this base the woman asks again after
Continue. The test reports that failure and answers again to check the ending.

| Variable | Trip | Extra action |
| --- | --- | --- |
| `CROSSING_SPOT=step` | missed | Stand partly up the step at departure. |
| `CROSSING_SPOT=rear` | alone or missed | Board through the other opening or wait on its step. |
| `CROSSING_SPOT=jump` | alone | Use E when the game offers the jump and follow the missed departure into August. |
| `CROSSING_SPOT=window` | alone | Walk to the barred opening and look out standing and crouched. |
| `CROSSING_SPOT=signal` | missed | Walk to the ramp to see the arm just before and after the handbell. |

## Pictures, timing and recording

All output goes outside the game. With a windowed display, run the following
from the checkout. Substitute `forward_plus` to render with Vulkan. Keep
the preset, renderer, resolution and trip identical for each pair.

```sh
mkdir -p ../rail-takes
CROSSING_VIEWS="$PWD/../rail-takes/gl" CROSSING_PICTURE=1 \
  godot --audio-driver Dummy --resolution 1280x720 --fixed-fps 60 \
  --rendering-method gl_compatibility --disable-render-loop \
  --script res://tests/rail_departure/check.gd -- alone
```

The script uses the child's active camera and keeps the HUD. It logs the
minute, displacement, eye position and gaze at each view. A real saved
checkpoint is copied to `take.json` in the output folder. Supply
`CROSSING_SHOTS=05-board,10-step,12-window,16-moving-060` to save only a
selection. `CROSSING_BENCH=16` also times 16 draws at each selected view
after two warm-ups. Each sample includes the viewport readback and excludes
PNG encoding and simulation. The log prints median and nearest-rank p95.
Run one instance at a time for comparisons.

To test the unchanged base, import a clean checkout of
`b9a76a5c7a6f7971551bcfd7d0872e9b50823808`, run from its root and replace the
script argument with the absolute path to *this* checkout's `check.gd`.
Set a different output folder. All `res://` loads then come from the base.

```sh
CROSSING_FILM=1 CROSSING_PICTURE=2 godot --resolution 1280x720 \
  --rendering-method gl_compatibility --fixed-fps 30 \
  --write-movie "$PWD/../rail-takes/alone.avi" \
  --script res://tests/rail_departure/check.gd -- alone > ../rail-takes/alone.log
```

Repeat with `missed` in the filenames and route. Movie Maker runs from
the cover. The script suppresses 3D rendering during the approach **only**
to save recording time. The continuous 3D take starts more than 12 seconds
before departure. The log line `FRAME N seconds 0` marks 8:40. At 30 fps
the range from frame N−300 inclusive to N+750 exclusive gives a 35-second
uncut excerpt with 10 seconds of waiting and 25 of movement. Play it
muted first. The original game mix is in the recording.
