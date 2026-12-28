# What was measured, and what was not

28 December 2026, Godot 4.8 stable. **There was no graphics card.** Every picture and number below comes from a
software renderer (llvmpipe) on two processor cores. No frame rate is given, because none measured here would say
anything about a player's machine. Nothing was tried on a real phone or by a child.

"Before" is `main` at `bd54807`. "After" is the same with the slice.

## Weight

| | Before | After |
|---|---|---|
| Pieces in the July stage, desktop | 833 | 763 |
| Triangles, desktop | 1,876,464 | 1,722,744 |
| Triangles, browser renderer | 1,223,166 | 1,189,454 |
| Video memory, desktop, yard view | 360.9 MB | 379.2 MB |

The desktop counts were taken before the tall house was cut in two, which adds about nine pieces there.

Draw calls and triangles in view, desktop, finest setting, 1280 x 720:

| View | Draws before | after | Triangles before | after |
|---|---|---|---|---|
| yard | 1,767 | 1,737 | 5,352,858 | 5,266,594 |
| yard north | 1,404 | 1,427 | 4,639,616 | 4,704,238 |
| yard door | 2,140 | 1,999 | 5,938,412 | 5,659,488 |
| threshold | 1,852 | 1,737 | 5,221,390 | 5,143,990 |
| lane | 1,528 | 1,545 | 4,811,326 | 4,940,214 |
| lane low | 1,065 | 1,046 | 4,019,794 | 4,022,034 |
| lane back | 966 | 922 | 2,976,130 | 3,266,734 |
| bend | 1,148 | 1,137 | 4,256,612 | 4,207,450 |
| bazaar | 1,492 | 1,564 | 4,955,106 | 5,092,066 |
| shops | 1,016 | 1,028 | 3,464,214 | 3,674,598 |
| bazaar back | 1,072 | 1,076 | 3,773,718 | 3,909,690 |
| dyers | 869 | 793 | 3,611,530 | 3,474,836 |
| cart road | 918 | 783 | 3,855,350 | 4,108,998 |
| road | 931 | 913 | 4,281,938 | 4,770,356 |
| forecourt | 857 | 860 | 4,574,516 | 5,149,760 |
| last night | 1,719 | 1,772 | 6,416,066 | 8,091,954 |
| roof | 1,620 | 1,610 | 5,391,200 | 5,810,624 |
| over | 1,560 | 1,566 | 4,574,440 | 5,174,254 |

- **It costs more** in most views by triangles: a quarter more on the last night in the lane, about an eighth more on the
  station road, the forecourt and over the roofs, a tenth more looking back down the lane. It costs a little less in five:
  the yard, its door, the threshold, the bend and the dyers' gate.
- Draw calls stay within about a hundred and forty of before, mostly below.
- **Building the stage** takes about 1 to 2.5 seconds longer here.
- **Browser download**: 44.2 MB packed, measured on a build made before the last changes to the art.

## Checks

| What | On | Result |
|---|---|---|
| The whole suite | frozen base alone | 10,568 passed, 0 failed |
| The whole suite | frozen base with the slice, **before the last changes** listed below | 10,578 passed, 0 failed |
| `clear_way.gd`, both renderers | final code | 352 collision bodies, none moved or changed; nothing new within 0.55 m of 65 ways; 8 checks, 0 wrong |
| `walk.gd`, yard to platform with real key presses | `main` at `ff84911` with the slice | 13 passed, 0 failed |
| `tools/test_web_courtyard.py`, phone-sized window, software Chrome | earlier build | entry, touch movement and Continue after reload passed |
| `world ladder last_rung operator exchange packed_house hand_mill` | `main` at `796e781` with its patch, final code | 908 passed, 0 failed |
| `world`, browser renderer (pieces under 400) | the same | 136 passed, 0 failed. `main` alone fails this one, with 437 pieces |

**After the whole suite ran**, the upper floors of the tall brick house stopped throwing shadows, and pieces were merged for the
browser. Neither touches collision or any script outside `old_city/`. The whole suite and the browser build were
not run again after that.

## Length of the route

The way is 201 m. Walking without a stop takes 83 seconds. The morning's own clock gives it 13.3 minutes, from
seven until the train leaves at 8:40, and that is where the ten to fifteen minutes come from. No person has
been timed on it.

## Light

- July, dawn and departure in the yard: under one point in a hundred changed.
- Walking home late through the bazaar: 45 of 196 points on the north side see the sun, 62 before. The balcony
  and the sailcloth break it up.
- To allow that, the upper floors of the brick house at the bend throw no shadow. Somebody who looks for its
  shadow on the ground will not find one.
