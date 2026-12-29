# Light in the lanes

What it is, how it is reckoned, how wrong it is, and how to make it again. 28 December 2026; the fit to the surfaces and
Amritsar were added on 29 December.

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

## The fit

A probe knows the light where it stands, and not on the wall beside it. High on a wall it looked over the parapet that the wall
is shut off by, and under an eave it saw the ground that the eave's own board does not: walls over 3.2 m came out 0.058
too light, and undersides were hardly better than one even light. So after the four rounds the light is reckoned once more on 1.08 million points of
the surfaces themselves (64 rays each), and every probe is moved until what the card blends from eight of them is right *there*
(`bake … fit`). For each probe and source three numbers are found, by gradient descent on the roots, which is how an eye compares:

* a factor on the mean;
* what a face turned **down** gets against the curve above, and what an **upright** one gets. Between them they are blended by
  n_y² (below the horizon) and 1 − n_y².

The last two lie in the alpha channels of the two pictures, which had stood empty. So this costs no memory and no further
sample: two multiplications for each source.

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

Judged against path tracing (384 paths of up to seven legs, no volume) at 4,000 points that pictures from the seventeen
camera marks really show. None of them was used for the fit, though the fit saw the same walls. The error of "one even light" is what the
best possible single value would leave. Everything is in `judge.txt`; `losses.txt` is from 28 December, before the fit.

| Skylight in Lahore | rmse | explains | average error |
|---|---|---|---|
| One even light, at its best level | 0.173 | 0 % | |
| Mean and direction, curved, as on 28 December | 0.072 | 82.8 % | +0.029 |
| **The same, fitted (used)** | **0.050** | **91.8 %** | **+0.004** |

Half of all points are within 0.013 of a mean of 0.260, 95 in 100 within 0.10. (Before the vines were hung over the family's roof it was 0.048 and 92.7 %:
their leaves count as half open, and rays are scattered in them.)

| Where | before the fit | | fitted | |
|---|---|---|---|---|
| Floors and roofs | 89 % | +0.003 | 90 % | −0.002 |
| Walls below 3.2 m | 73 % | +0.028 | 90 % | +0.004 |
| Walls above 3.2 m | 37 % | +0.060 | 73 % | +0.004 |
| **Undersides** (beds, eaves) | 42 % | +0.024 | **50 %** | +0.015 |

Undersides are still the worst of it, and still a little too light. On 28 December this table gave them 0 %; the walls have changed since,
and the first column is that method on today's walls.

| Sunlight off the walls | before the fit | fitted |
|---|---|---|
| July, 5:45 | 83 % | 89 % |
| Sunday morning | 57 % | 73 % |
| 13 August, first sun | 62 % | 76 % |
| 13 August, departure | 57 % | 69 % |
| Noon | 65 % | 79 % |
| Dawn | 67 % | 78 % |

**Amritsar** (3,000 points from ten marks in the square, the lane and the yard, `judge-amritsar.txt`): one even light 0.196, fitted 0.042, which
explains 95.5 %. Walls over 3.2 m went from 45 to 79 %, undersides from 58 to 82 %.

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
lays the volume beside rays through the game's own collision (r = 0.82 on 98 places), which is a different world made by
different code. On the bake with the houses in the yard it finds the yard darker than the lane (0.004 against 0.209), and fails.

## Where it applies

Forward+, in two boxes: the family's quarter with the station road (50 × 9 × 84 m), and the square, the quilt-makers' lane and Masi's yard in
Amritsar (40 × 10 × 52 m). The shader reads the box from two global values, `lane_low` and `lane_wide`. East of x = 262 m, where the walls of
one city are out of sight and those of the other not yet in it, `lane_light.gd` lets go of the first set of pictures and takes the second.
On the journey between them the shade is as it was authored: that is open country, which is what the authored light was taken for.

**OpenGL and browsers** add light in screen values, where these sums do not hold. They get two numbers for each point instead of six pictures, how open a
place is and how much of its light comes from above, and darken what lies in the shade by them. Since 29 December a face there also takes
a little by which way it looks, so that a soffit is darker than the step under it, and Amritsar has its own field.

Lahore takes 17 MB of memory and 12.9 MB in the download, Amritsar 5.3 and 3.8 MB; only one is held on the card. Per lit point two to six reads of small volumes.
**What that takes on a real graphics card has not been measured.**

## To make it again

After moving a wall, a storey or a roof (`tests/crossing/light.gd` fails). About twenty minutes on two processor cores for Lahore, five for Amritsar.

```sh
gcc -O3 -march=native -ffast-math -fopenmp -o /tmp/bake tools/light/bake.c -lm
godot --path . --script res://tools/light/export_world.gd -- /tmp/world.bin          # needs a display or xvfb-run
RAYS=224 /tmp/bake /tmp/world.bin volume /tmp/full.vol 36,-53 43,58 12.3,99.7 35.6,85.6 70,8 11,68
/tmp/bake /tmp/world.bin fit /tmp/full.vol /tmp/full.fit
/tmp/bake /tmp/world.bin judge /tmp/full.fit docs/lane-light/marks.txt 4000 384
/tmp/bake /tmp/world.bin pack /tmp/full.fit /tmp/lahore.game 123456
godot --headless --path . --script res://tools/light/build_light.gd -- /tmp/lahore.game

godot --path . --script res://tools/light/export_world.gd -- /tmp/east.bin amritsar   # prints the BOX for the next line
BOX="400 -0.55 6.2 40 10 52" RAYS=224 /tmp/bake /tmp/east.bin volume /tmp/east.vol 17,-80 40,82 42,-38
/tmp/bake /tmp/east.bin fit /tmp/east.vol /tmp/east.fit
/tmp/bake /tmp/east.bin judge /tmp/east.fit docs/lane-light/marks-amritsar.txt 3000 384
/tmp/bake /tmp/east.bin pack /tmp/east.fit /tmp/amritsar.game 123
godot --headless --path . --script res://tools/light/build_light.gd -- /tmp/amritsar.game amritsar
```

The numbers are the suns: height and compass turn, as in `season.gd`.
To see it off and on: `tests/crossing/pairs.gd`.

## Whose ideas these are

Irradiance kept in a volume is Greger and others, 1998. The curved reading of mean and direction was published by
Geomerics (Enlighten). The shoulder is Naka and Rushton, 1966, and adapting each colour by itself is von Kries. New
here, as far as I know, is their use together: treating a hand-chosen ambient light as that of an open field, letting
baked openness spread it, and solving for the eye so that the author's average stays what it was. No search of the
literature was made to prove that nobody did it before.
