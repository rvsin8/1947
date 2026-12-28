# Compiled Linux resource-pack input smoke — 27 December 2026

## Frozen source and scope

- Exact source commit: `bd54807578cc6ae6432385486b4eb76fe51f65db`
- Tree: `e56b63df0b34c07a253297549db839a7291bf874`
- Godot 4.8 stable Linux x86_64 (`6b1d9928d`), Jolt, headless. Detached, isolated checkout; 713 active source files; separate archive and chapters omitted by sparse checkout/export rules. Clean Git status after import.
- Prior full campaign evidence (10,458 assertions across 83 groups + separate 120 rail checks) belongs to earlier main `e8abb432`, not this later commit. This check is deliberately narrower.
- No public deployment, no GPU or mobile frame-rate measurement, no fresh full-campaign result.

## Actual commands and results

From the frozen source, with Godot 4.8 installed:

```sh
OUT=/absolute/private/output
mkdir -p "$OUT/empty" "$OUT/profile"
godot --headless --path . --import > "$OUT/import.log" 2>&1
godot --headless --path . --export-pack Linux "$OUT/Punjab1947-bd54807.pck" > "$OUT/pack.log" 2>&1
cd "$OUT/empty"
XDG_DATA_HOME="$OUT/profile" godot --headless --main-pack ../Punjab1947-bd54807.pck --fixed-fps 60 --quit-after 360
# Save the fixture below into "$OUT/pack-input-smoke.gd" before running:
XDG_DATA_HOME="$OUT/profile" godot --headless --main-pack ../Punjab1947-bd54807.pck --fixed-fps 60 --script "$OUT/pack-input-smoke.gd"
```

Import and resource-pack export exited 0. Pack size: **94,145,248 bytes**.
Observed SHA-256: `001d916057d94a04e169179442ffeeae3eb9ed0ffccdf520d9e4513056761154`. Godot import caches can affect reproducibility of binary hashes; this is the observed artifact hash, not a promised repeat hash.
The export listing did not include archive, chapters, festival, tests, tools or old photographic cover paths.

Startup from an empty directory with only the PCK and installed Godot exited 0; it emitted the known two ObjectDB instance leak warning on exit. The independent pack-input fixture exited 0, no warnings or errors, eight checks:

```text
PASS: pack main scene reaches ready state
PASS: actual cover visible state
PASS: real Space press begins intro
PASS: real Space press skips intro to July courtyard
PASS: child movement enabled in courtyard
COURTYARD radio position (1.0, 0.0, 1.8)
PASS: real held S key moves child through physics: (1.0, 0.0, 1.8) -> (-0.456465, 0.000942, 2.838886)
PASS: Escape opens actual pause menu
PASS: Escape returns to gameplay
PACK INPUT SMOKE PASS
```

The fixture loads the compiled scene from the resource pack. It calls no direct game transition or teleport. The input is Godot keyboard events, not human hardware input. It checks cover state, movement permission, actual physics displacement and pause transitions, not rendered pixels.
Fixture SHA-256 `9fe82b38ca7b8e6d2303aa36fd0ff4c2becf47b38fb38ce7800ec7e5c89dd79e`; input output log SHA-256 `9f86897b41c63f1db7dac79cc47c2ff9dba0850cb18ea023e5db4baaa62945b1`.

### Fixture

```gdscript
extends SceneTree
var game: Node
func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		OS.delay_usec(750)

func _wait(predicate: Callable, n: int) -> bool:
	for i in n:
		if predicate.call():
			return true
		await _frames(1)
	return predicate.call()

func _send(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func _tap(k: Key) -> void:
	_send(k, true)
	await _frames(3)
	_send(k, false)
	await _frames(3)

func _test(ok: bool, what: String) -> bool:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		quit(1)
	return ok

func _run() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	if not _test(await _wait(func(): return game.world_ready, 1200), "pack main scene reaches ready state"): return
	await _frames(60)
	if not _test(game.at == 0, "actual cover visible state"): return
	await _tap(KEY_SPACE)
	if not _test(await _wait(func(): return game.at == 1, 300), "real Space press begins intro"): return
	await _frames(30)
	await _tap(KEY_SPACE)
	if not _test(await _wait(func(): return game.at == 2, 300), "real Space press skips intro to July courtyard"): return
	if not _test(await _wait(func(): return game.player.can_move, 5400), "child movement enabled in courtyard"): return
	print("COURTYARD ", game.story.beat, " position ", game.player.position)
	var before: Vector3 = game.player.position
	# Test actual held backwards/forwards keyboard input, not teleporting or manually invoking scene transition.
	_send(KEY_S, true)
	await _frames(45)
	_send(KEY_S, false)
	await _frames(15)
	var after: Vector3 = game.player.position
	if not _test(before.distance_to(after) > 0.12, "real held S key moves child through physics: " + str(before) + " -> " + str(after)): return
	await _tap(KEY_ESCAPE)
	if not _test(game.pause != null, "Escape opens actual pause menu"): return
	await _tap(KEY_ESCAPE)
	if not _test(game.pause == null, "Escape returns to gameplay"): return
	print("PACK INPUT SMOKE PASS")
	game.queue_free()
	await _frames(3)
	quit(0)
```

## Remaining release gates

This PCK is **not a self-contained native installer or phone-playable package**. Export templates unavailable; Chromium launcher points at absent executable; no display, and a private Xorg dummy display could not establish local sockets. No graphics, browser, device, narration or sound-by-ear evidence was produced. Native/windowed render and private device exports are still required. Final language, history, and exact base-body ancestry need human review.

At the frozen commit the README still references the deleted `assets/cover/cover.webp` photograph. The active tracked cover is `assets/cover/knot.png`, credited as a generated illustration in `assets/CREDITS.md`; older photographic cover/stills are absent from this tree/export. This does not establish rights for every figure. The README correction is intentionally left to existing presentation/source-notes work rather than overlapping its file ownership.
