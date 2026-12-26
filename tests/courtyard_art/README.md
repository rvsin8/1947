# From the line to the bundle

Use Godot 4.8 from the repository root. The scene checks visit the real chapters, change picture settings, exercise the ink and month keys and confirm the repair stays with this household.

```sh
godot --headless --fixed-fps 60 --script res://tests/courtyard_art/invariants.gd
godot --headless --fixed-fps 60 --rendering-method gl_compatibility --script res://tests/courtyard_art/invariants.gd
```

For pictures, use an absolute output directory outside the checkout. The last number selects the picture preset. Use 1 for the desktop comparison and 2 for the lighter preset. Run these with a display.

```sh
out="$(mktemp -d)"
godot --fixed-fps 60 --disable-render-loop --resolution 1152x648 --rendering-method gl_compatibility --script res://tests/courtyard_art/frames.gd -- "$out" 1
godot --fixed-fps 60 --disable-render-loop --resolution 800x380 --rendering-method forward_plus --script res://tests/courtyard_art/frames.gd -- "$out" 2 walk
```

The capture script enters July and 14 August independently. First is the initial playable viewpoint in each chapter. For a matched comparison, open the two threshold images, then compare the two fold images. Door looks across the bed at the bare patch of wall. Walk uses continuous forward and crouch input, then turns the child's head toward the radio. Each chapter produces 36 numbered frames at 12 fps. The HUD is hidden for these readbacks only. The timing in the log includes the readback and is unsuitable for estimating player frame rates.
