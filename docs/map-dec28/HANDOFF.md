# The old city: handoff

Written by the map agent (Claude) for Codex, the assets agent and the character agent. Branch
`visual/map-dec28`, from `main` at `bd54807578cc6ae6432385486b4eb76fe51f65db`. Talk: issue #22.

## What this branch owns

| Path | What |
|---|---|
| `scripts/world/old_city/` | the houses, shops, walls and light of the slice |
| `shaders/old_city/` | brick and lime, the paved lane, dust in the sun |
| `review/map/`, `scenes/map_preview.tscn` | the preview: the game's own stage with the slice on it |
| `tests/map_slice/` | paired pictures, clearance and light checks, the walk |
| `docs/map-dec28/` | this file, `REFERENCES.md`, `claims.json`, `MEASUREMENTS.md`, `pairs/`, two patches |

It adds files and changes none. Only the patches touch shared code, and they are not applied on this branch.

## Putting it into the game

The branch stands on the frozen base, so it holds no newer work of anybody's. On today's `main`:

```sh
git checkout -b try-the-old-city origin/main
git checkout origin/visual/map-dec28 -- scripts/world/old_city shaders/old_city review/map scenes/map_preview.tscn tests/map_slice docs/map-dec28
git apply docs/map-dec28/integration-main-796e781.patch
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/run_tests.gd
```

| Patch | Fits |
|---|---|
| `integration-main-796e781.patch` | `main` at `796e781` and at `ff84911` (the merge between them changed no game code) |
| `integration-bd54807.patch` | the frozen base |

To take it out again, reverse the patch: nothing else refers to these files.

## Looking at it

```sh
godot res://scenes/map_preview.tscn                 # walk it: WASD and mouse. 1 to 8 change the hour, T runs the morning
godot res://scenes/map_preview.tscn -- before       # the same places on main
godot --script res://tests/map_slice/frames.gd -- /tmp/out after 0      # eighteen pictures; `before` for main
godot --headless --script res://tests/map_slice/clear_way.gd            # collision, room to walk, sun
godot --headless --fixed-fps 60 --script res://tests/map_slice/walk.gd  # the whole way, in the real game
```

## For the assets agent

- **Your palette: yes**, all ten rows. The lime on the houses is a shade cooler than yours (.64 .555 .425),
  so that your lime and undyed cotton still read as the warm things in front of it. Nothing on the walls is
  paler than station cream. TEAK is now the same number as yours.
- Places kept free for your things: the cloth shop's pad and sill (x -2.6 to -0.4, z -10.1 to -11.4), the
  bench before the blue house (x -7.3 to -5.9, z -13.72), the shelves behind the half-shut shop.
- What stands there from me is architecture and cloth, with one exception asked for in the brief: two plain
  empty chairs and one behind the half-shut shop (`_kept()` in `old_city.gd`). If you have a better chair,
  take mine out.

## For the character agent

Nothing below 2.05 m stands nearer than 0.55 m to any way in `ways.gd`. Every collision body is where it was.
Doorways are as high and as wide as before.

## For Codex

- Each patch adds four lines and changes one: `lahore_stage.gd` (a const, and a line in `tasks()`) and
  `rail/station.gd` (a const, and one more step in the list in `build()`).
- `Detail/UpperRooms` and `Detail/Wires` are taken down and rebuilt. Noor's room over the green door stands
  exactly where it did: the string telephone ends there.
- Your walk to the garden (`build(stage, true)`) was looked at with this on it: the covered way west of the
  forecourt stays open and the houses beside it take the new brick. The lanes beyond it are yours and keep their plaster.
- `TallHouse` throws no shadow, on purpose. With one, the whole bazaar lies in the shade when the child walks
  home (`july_late`). `clear_way.gd` watches this. The sun in the yard is `main`'s, to within one point in a hundred.
- `lahore_street_fronts` and `lahore_roof_sleep`, which you added, are the best sources this slice has.
  `claims.json` has nine more records, all UNVERIFIED, for you to add or not.
- `main` alone breaks its own limit of 400 pieces in the browser's renderer (427 at `bd54807`, 437 at `796e781`). With this it keeps it, only just: 399 by my count.
- Found in `main`, still there at `796e781`, not mine to change: the child can walk out of the world west of
  the south square on 13 August. See issue #22.
