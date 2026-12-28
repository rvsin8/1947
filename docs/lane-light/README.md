# Light in the lanes

What it is, how it is reckoned, how wrong it is, and how to make it again. 28 December 2026.

## Why

`season.gd` chose the light in the shade by eye, for every hour of the story, and chose it well. But it was *one* light:
a sky without walls, the same at the foot of a lane as on a roof, with a lamp hung in the yard to stand in for one
sunlit wall. About half of what the child sees in this quarter is shade. A lane three metres wide between houses of
three storeys was lit like an open field, so it had no depth.

Godot has remedies (SDFGI, VoxelGI, screen-space bounce). They were not used: the first two are costly and
restless on the machines this game is meant for, the third knows nothing of what is out of view, and none keeps to
colours that were chosen by hand.

## What reaches a surface

For a point *p* with normal *n*, the light Godot calls ambient is the cosine-weighted mean of the radiance that arrives:

    A(p,n) = 1/π ∫ L(p,ω) max(n·ω, 0) dω

Along each direction there is either sky or a wall. A wall gives back a share ρ of what falls on it, sun and shade alike:

    L(p,ω) = L_sky(ω)                                   where nothing is in the way
           = ρ [ c max(m·s, 0) V(x,s) + A(x,m) ]        off a wall at x with normal m, for a sun of colour c towards s

This is linear in its sources, so the sky and each sun are followed once, with strength 1, and mixed in the game:

    A = A_sky + c · A_sun(s)

`tools/light/bake.c` follows 256 rays from each of 302,400 points half a metre apart, through every triangle of the
finished quarter (3.5 million), four rounds over, so that light has come off walls up to four times.

## What is kept, and how it is read

For each point the mean radiance *m* (three colours) and its direction **d** = ∫Lω / ∫L (one for all three): eight
bytes. Straight from these, `A ≈ m (1 + 2 d·n)`, which falls below nought when light comes from one side, as it
does in a lane. Instead, with k = |d|:

    A ≈ m [ a + (1 − a)(p + 1) qᵖ ],   q = (1 + d̂·n)/2,   p = 1 + 2k,   a = (1 − k)/(1 + k)

It has the same mean, is never negative, and its first moment is that of the straight form to within +3 and −10 in a hundred
(3(1+2k) / ((1+k)(3+2k)), from k = 0 to 1). The surface reads the volume 0.35 m off itself, along its normal, so that
half-metre cells do not reach through a wall.

## Keeping the colours that were chosen

The authored light F(n) is not replaced. It is taken as what it was tuned to be, the shade of an open place, and
the walls decide how much of it arrives:

    O(p,n) = A_sky(p,n) / A_field(n),     A_field(n) = (1 + n_y)/2 + 0.21 (1 − n_y)/2      (open earth)
    shown  = F(n) · φ(g · O) + c · A_sun

* **g, the eye.** A child in a lane gets used to it. g is chosen, for each colour, so that the average over what is seen from
  here comes out as F, bounce included. So the exposure and the tint of every hour stay as they were authored, and
  the warmth of the walls, which is in F already, is not counted twice. g hangs on the place alone and not on time or on
  where one looks: nothing pumps, and one place always gives one picture.
* **φ, the shoulder.** φ(r) = r (1 + σ)/(r + σ), σ = 1.4: φ(1) = 1, steep below, slower above. The form is Naka and Rushton's for
  the response of the eye. It keeps the top of a sunlit wall from burning out while the foot of the lane is still readable.
  σ was chosen by eye.
* F(n) is Godot's procedural sky under a cosine, fitted by a quadratic in n_y for each of its four colours (off by 0.011 at worst).

## How wrong it is

Judged against path tracing (512 paths of up to seven legs, no volume) at 4,000 points that pictures from the seventeen
camera marks really show. The error of "one even light" is what the best possible single value would leave.
Everything is in `judge.txt` and `losses.txt`.

| Skylight | rmse | explains |
|---|---|---|
| One even light, at its best level | 0.176 | 0 % |
| Mean and direction, straight | 0.078 | 80.5 % |
| **Mean and direction, curved (used)** | **0.069** | **84.5 %** |

Half of all points are within 0.024 of a mean of 0.263, 95 in 100 within 0.141. A second set of points gave 85.4 %.

| Where | explains | average error |
|---|---|---|
| Floors | 92 % | +0.007 |
| Walls below 1 m | 84 % | +0.023 |
| Walls above 1 m | 66 % | +0.043, too light |
| **Undersides** (beds, eaves) | **0 %** | +0.028, too light |

| Sunlight off the walls | mean | explains |
|---|---|---|
| July, 5:45 | 0.025 | 83 % |
| Sunday morning | 0.037 | 56 % |
| 13 August, first sun | 0.007 | 55 % |
| 13 August, departure | 0.033 | 58 % |
| Noon | 0.047 | 66 % |
| Dawn | 0.007 | 56 % |

What the choices cost:

* **Eight bits** lose nothing that can be measured.
* **A metre between points** instead of half: July's bounce falls from 83 to 69 %, the departure's from 58 to 29 %. So: half a metre.
* **The clock between two suns.** On 13 August the sun goes from the first key to the second. Half way, the mixture
  explains 37 %, a key of its own would explain 53 %. The bounce is about a tenth of the shade then, so this was left.
* **Late July, evening, 14 August** have no bounce at all: it is under two hundredths of the shade.
* **Things that move** (people, cloth, luggage, the train) are lit by the volume and do not darken it. SSAO still does that, close by.

## It was wrong twice before it was right

Both faults were in what was baked, not in how, and the error figures did not show either, because
truth and volume shared the same wrong world. They were found by looking at the pictures.

1. Exported without a display, Godot forgets where the many of a kind stand: 200 far houses stood in the yard.
2. The earth's vertex colours say how wet and worn it is. Taken for a tint, they made the ground give back green light.

`export_world.gd` now refuses to run without a display, and prints what every material gives back. `tests/crossing/light.gd`
lays the volume beside rays through the game's own collision (r = 0.84 on 98 places), which is a different world made by
different code. On the bake with the houses in the yard it finds the yard darker than the lane (0.004 against 0.209), and fails.

## Where it applies

Forward+, in the family's quarter and on the station road. Outside that box, in Amritsar and on the
journey the shade is as before. **OpenGL and browsers have none of it**: they add light in screen values, where
these sums do not hold. The shader's part compiles to nothing there and the web copy leaves the file out.

It costs 17 MB of memory, 12.4 MB in the download, and per lit point two to six reads of small volumes. **What that takes on
a real graphics card has not been measured.**

## To make it again

After moving a wall, a storey or a roof (`tests/crossing/light.gd` fails). About a quarter of an hour on two processor cores.

```sh
gcc -O3 -march=native -ffast-math -fopenmp -o /tmp/bake tools/light/bake.c -lm
godot --path . --script res://tools/light/export_world.gd -- /tmp/world.bin          # needs a display or xvfb-run
RAYS=256 /tmp/bake /tmp/world.bin volume /tmp/full.bin 36,-53 15,-64 43,58 12.3,99.7 35.6,85.6 70,8 12,-84 9,-72 11,68 24,92.6 52.8,46.8
/tmp/bake /tmp/world.bin judge /tmp/full.bin docs/lane-light/marks.txt 4000 512
/tmp/bake /tmp/world.bin losses /tmp/full.bin docs/lane-light/marks.txt 3000 384 9
/tmp/bake /tmp/world.bin pack /tmp/full.bin /tmp/lahore.game 134569
godot --headless --path . --script res://tools/light/build_light.gd -- /tmp/lahore.game
```

The numbers are the suns: height and compass turn, as in `season.gd`. The last two are only there to measure with.
To see it off and on: `tests/crossing/pairs.gd`.

## Whose ideas these are

Irradiance kept in a volume is Greger and others, 1998. The curved reading of mean and direction was published by
Geomerics (Enlighten). The shoulder is Naka and Rushton, 1966, and adapting each colour by itself is von Kries. New
here, as far as I know, is their use together: treating a hand-chosen ambient light as that of an open field, letting
baked openness spread it, and solving for the eye so that the author's average stays what it was. No search of the
literature was made to prove that nobody did it before.
