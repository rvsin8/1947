# The Indigo Cloth

Developed on `indigo-cloth` from `a874b0a4fe12259e1fc4169c5fa8d16e09b01f7f`, a local successor of b9a76a5. Use the Godot 4.8 stable editor. No extra project dependencies.

Start **Begin**. Once the children can walk, turn away from the radio and stand at the foot of the checked charpai near the middle of the courtyard. Look toward the washing. Find the little clipped corner and five red stitches on the nearer face of the indigo sheet. Turn back to the family. Return here at dusk on 14 August and look down past the bedroll. F9 can preview the scenery during free movement. It keeps the current cast and does not advance the story.

The paired captures use feet at (-1.14, 0, 0.28), standing eye 1.40 m, yaw 145°, pitch −14°, vertical FOV 62°, picture 2. The harness hides the HUD only in the captures. The walk uses ordinary forward input and a scripted turn. All files below go outside the game. Use a fresh output directory.

```sh
mkdir -p /tmp/courtyard
godot --headless --script res://tests/courtyard_art/check.gd
godot --headless --rendering-method gl_compatibility --script res://tests/courtyard_art/check.gd
for scene in radio august; do
    godot --disable-render-loop --audio-driver Dummy --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 15 --script res://tests/courtyard_art/look.gd -- "$scene" "/tmp/courtyard/$scene" only
done
godot --disable-render-loop --audio-driver Dummy --rendering-method gl_compatibility --resolution 640x360 --fixed-fps 15 --script res://tests/courtyard_art/look.gd -- radio /tmp/courtyard/view walk
```

For a full view sweep, omit `only`. For Vulkan, change `gl_compatibility` to `forward_plus`. Compare forced draws only with the same resolution, driver and preset. They include readback and do not measure interactive frame rate.

To isolate the home lantern on the lightest preset, run the August capture
with `compare` in place of `only`. This alternates full and simplified shadows
in one stationary scene. The reported wall time includes a GPU readback after
each group of four forced draws.
