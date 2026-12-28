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
| `docs/map-dec28/` | this file, the reference ledger, measurements, `integration.patch` |

It adds files and changes none. `integration.patch` is the only thing that touches shared code, and it is
not applied on this branch.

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

- The patch touches `lahore_stage.gd` (`tasks()`, 2 lines) and `rail/station.gd` (`build()`, 2 lines).
- `Detail/UpperRooms` and `Detail/Wires` are taken down and rebuilt. Noor's room over the green door stands
  exactly where it did: the string telephone ends there.
- Found in `main`, not mine to change: the child can walk out of the world west of the south square on
  13 August. See issue #22.
