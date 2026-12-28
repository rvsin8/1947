# What was wrong, and what became of it

Taken from `main` at `e1960c3` on 28 December 2026: eighteen pictures from fixed marks, story scenes, and the child's own
collision followed over every step of ground. Worst first.

| # | Defect | How it was found | Now |
|---|---|---|---|
| 1 | **On the morning of 13 August the child can walk out of the world**, west and east of the small square outside the south gate, and through nine houses that are plain to see, one in the middle of the station road. | Issue #22 had one of the holes. `tests/crossing/containment.gd` fills in all the ground in reach and found the rest. | Fixed. The houses have bodies, two walls close the gaps. |
| 2 | **A story kept on the ramp of the mosque's gate cannot be taken up again**, and the morning starts from seven. Two bounds overlap there and the wrong one answers. | The same test, by asking of each of 812,524 places whether it could be kept. | Fixed. |
| 3 | **Lahore looks like a desert pueblo.** Rounded mud walls and rows of log ends, against the project's own sources, which speak of tall brick houses. | Pictures beside `docs/map-dec28/REFERENCES.md`. | The map agent's old city is switched on. |
| 4 | **Every shade is the same shade.** Half of what the child sees lies in it, and the foot of a lane is lit like a roof. | Pictures; then `season.gd`: one fill for everything, one lamp for a wall. | Replaced. `docs/lane-light`. |
| 5 | **The people are stiff**, with painted-on faces. | Pictures. | The character agent's figures are switched on, in Forward+. |
| 6 | **Black squares on hands and faces of the new figures**, coming and going as they breathe. | Only seen with the cast in the real game, at the real size. A power of a colour below nought, along outlines. | Fixed in both the new and the old figures' shaders. `moments.gd` now fails on them. |
| 7 | **A browser gets 437 pieces to draw where the project allows 400**, so the group `world` fails on `main` with OpenGL. | Running that group with `--rendering-method gl_compatibility`. | Passes. In browsers the new figures and the yard's props stay off. |
| 8 | The claims and credits behind the houses, props and figures lay in three agents' folders and not in the game's ledger. | Reading. | 26 records and two credits added. |

## Still wrong

* **Undersides are too light.** Beds and eaves from below: the new light explains nothing there (`docs/lane-light`).
* **The far town is still the old one.** Behind the brick houses, beyond about sixty metres, plain ochre boxes stand.
* **Most passers-by have the old figures**: the shopkeeper, the lampman, the carter, the travellers on the platform. Beside the family they look like
  another game.
* **Movement has not been judged.** Only stills were looked at. How the family moves was not seen at full speed by anybody here.
* **Nobody's hands touch what they carry** as closely as the new faces lead one to expect. Not looked into.
