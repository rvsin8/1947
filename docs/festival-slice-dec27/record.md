# The packed house, 27 December 2026

A record of what this branch was made from, how its parts were brought together, and what was run.
Branch `claude/festival-slice-dec27`. A private candidate: it is not released, and the public page is a
different, older version.

## Where it comes from

| | commit | against `cc09bb0` | what became of it |
|---|---|---|---|
| base named in the brief | `cc09bb0` | | the "before" of every comparison here |
| `crossing-festival` | `2d67a48` | 43 ahead, 26 behind | joined here in `30b660b`; `main` then joined it itself (PR #19) |
| `the-morning-train` | `406aac3` | 1 ahead, 26 behind | joined in `9d73e7c`; `main` has it since PR #13 |
| `train-840` | `706533a` | 1 ahead, 26 behind | joined in `e684224`; `main` has it since PR #17 |
| Indigo chapter | `9aa30c4` | 1 ahead | not touched here; `main` holds it as `chapters/indigo`, which no export takes along |
| `main` while this was being made | `f2b5b9e`, then `e8abb43` | | followed in `6d4d322` |
| Lahore opening checkpoint (PR #18) | `2d4588f` | | merged into this branch by its owner, kept whole |

`main` moved twice during the work. Its own reconciliation of the festival branch (`e8abb43`) now leads
in every file. This branch adds the slice below and puts five things right.

## Conflict map

The 23 files that both `cc09bb0` and `crossing-festival` had changed since `b9a76a5`:

| file | how it stands now |
|---|---|
| `data/historical_claims.json` | `main`: 92 claims, the landmark ones included; one added here |
| `scripts/core/asset_factory.gd` | `main`, with its two older figure meshes; a bare trunk and cloths added here |
| `scripts/core/lettering.gd`, `scripts/intro/cover_screen.gd` | `main` |
| `scripts/main.gd` | `main`; the window closes itself while the places of refuge are open |
| `scripts/story/household.gd`, `morning.gd` | `main`; the blanket, the luggage and the light of the hour added here |
| `scripts/story/packing.gd` | `main`; the sister's look at the doll that stays behind added here |
| `scripts/story/script_text.gd` | `main` |
| `scripts/story/story.gd` | `main`; a speaker who is gone is no longer asked to close the mouth |
| `scripts/world/lahore_stage.gd`, `season.gd`, `detail/washing.gd` | `main`; what belongs to every day can be put away, two hours of light added here |
| `scripts/world/person.gd`, `shaders/folk.gdshader` | festival's face, shoes and stride, with the family glances of `cc09bb0` whole: laugh, shoulders, the hand on the stick |
| `scripts/world/rail/crowd.gd`, `station.gd`, `train.gd` | `main`; the paving a little less blue |
| `scripts/world/rail/train_shapes.gd` | `main`; one set of window frames instead of two, and no skirting board across the open door |
| `tests/checks.gd`, `plays.gd`, `run_tests.gd`, `tools/web_copy.gd` | `main`; the group `packed_house` and one more damaged save added here |

## What the slice changes

One complete sequence: from seven o'clock on 13 August in the courtyard, through the dogleg lane to the
8:40 train. No new place, no new choice, no changed time, no changed outcome.

- **The sun is the clock.** `world/season.gd` has two new hours, reckoned for Lahore (31.55 N, 74.34 E,
  Indian Standard Time): the first sun at seven (12 degrees high) and the hour of the departure (36
  degrees). In between the light goes on by the town's clock. It reaches the child's bed at about ten past eight and lies on all of it
  at half past. Grandfather, who has no use for the big clock, says so once.
- **The house is packed to be left.** `world/detail/leaving.gd`: the bare trunk and the rolled quilt by the
  gate, the dark radio, the red bundle, what was not chosen on Sunday. It follows only what the family is
  doing, so a story taken up again finds the same yard.
- **A blanket is taken off the child's bed.** Mother folds it at a quarter past seven and carries it to her
  pile, whether or not anybody watches. She and Father look up from their work at the child now and then.
- **The red bundle goes along.** Sunday's cloth, the trunk by the gate, Father's arms, the coach floor
  beside his feet.
- **The eye rests on what is near.** `world/eye_focus.gd` softens the far wall a little while something
  within reach is looked at. Only in the finest picture of Forward+, never with "steady view".
- **Fewer repeated words.** Father has three ways of calling somebody who is late.
