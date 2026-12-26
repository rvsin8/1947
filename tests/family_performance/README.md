# The doll and the shoes

Run from the project root with Godot 4.8. The rehearsal uses the repository's robot, separate test saves, and real chapter logic. It jumps directly to the two mornings, places the player on marks, selects the found reply and sets up the other packing items and departure actions. It does not play the whole story from the cover.

```sh
godot --headless --path . --import
godot --headless --path . --audio-driver Dummy --fixed-fps 60 --disable-render-loop --script res://tests/family_performance/rehearsal.gd
godot --headless --path . --audio-driver Dummy --fixed-fps 60 --disable-render-loop --script res://tests/family_performance/rehearsal.gd -- cuts
```

The first run checks pickup, return, packing, removal, both commitments and the low search with and without knowledge of `he_stays`. Only the known case rises. Ordinary and fivefold clock speeds follow. The separate `cuts` run checks a real E skip, an interrupted reply, an interrupted lift, changing the seated mesh and leaving the chapter with the doll in hand.

For the comparison, keep the same rehearsal file. Point `--path` at an imported base checkout of `b9a76a5c7a6f7971551bcfd7d0872e9b50823808` and give `--script` the absolute path to this checkout's rehearsal. Omit `-- cuts`. The base lacks the new pose assertions. The gameplay trace should match across revisions. It samples the chapter, packed objects, each family member's position, facing and sight check, the household save dictionary, father's sightline and current outcome at marked interactions. It is not a frame-by-frame recording of every schedule.

## Pictures and silent motion

Use an absolute output path outside the project. Run without `--headless`. The rehearsal hides the HUD just for the render readback. The game keeps its captions. Captures sample every fifth 60 Hz simulation step, so play contiguous numbered images at 12 fps.

```sh
FAMILY_FRAMES=/tmp/1947-family FAMILY_LIGHT=1 FAMILY_CLIPS=pickup_false,commit_false,reply_false,reply_true,walk,rise \
  godot --path . --audio-driver Dummy --fixed-fps 60 --disable-render-loop --resolution 640x360 \
    --rendering-method gl_compatibility --script res://tests/family_performance/rehearsal.gd
FAMILY_FRAMES=/tmp/1947-actors \
  godot --path . --audio-driver Dummy --fixed-fps 60 --disable-render-loop --resolution 640x360 \
    --rendering-method forward_plus --script res://tests/family_performance/marks.gd
```

Use `-- left packed unknown known` after the rehearsal command to select any subset. The filenames use true for a packed doll or known hesitation, false for a doll left behind or an unknown hesitation. Omit `FAMILY_LIGHT` for the game's normal picture setting. Omit `FAMILY_CLIPS` for sparse stills, set it to 1 for every sequence, or name the sequences. An optional `FAMILY_ONLY=reply_` limits output to one prefix.

The second script isolates the real meshes, materials, neck pivots and props on a lit plane at both eye heights. It includes a normal walk and a fivefold step. Use either renderer with either script. This inspection stage cannot establish courtyard or station visibility.
