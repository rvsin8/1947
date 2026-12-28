#!/usr/bin/env python3
"""Headless source-method regression for Morning's family set-out cue.

The functions and constants are extracted from production source, not reimplemented.
Scene objects, distance and unrelated dialogue branches are mocked. This does not
replace the full campaign suite.
Run with: python3 tests/check_set_out_cue.py [godot-executable]
"""
import pathlib
import re
import subprocess
import sys
import tempfile
from textwrap import indent

ROOT = pathlib.Path(__file__).resolve().parents[1]
house = (ROOT / "scripts/story/household.gd").read_text()
morning = (ROOT / "scripts/story/morning.gd").read_text()
words = (ROOT / "scripts/story/morning_text.gd").read_text()


def extract(source, pattern):
    match = re.search(pattern, source, re.MULTILINE)
    if not match:
        raise ValueError("Production method or constant changed: " + pattern)
    return indent(match.group(), "\t")


template = r'''
extends SceneTree
class Words:
@@AIMS@@
@@CALLS@@
	const SCENES := {"father_in_child": [], "father_looks": []}
class FakeHud:
	var current := ""
	func aim(s: String) -> void:
		current = s
class FakeStory:
	var hud := FakeHud.new()
class FakeHouse:
	signal said(role: String, what: String)
	var distances := {"father": 10.0, "mother": 13.0}
	var doing := {"grandfather":"standing"}
	func near(role: String, metres: float) -> bool:
		return distances.get(role, 1000.0) < metres
	func child_aboard() -> bool:
		return false
	func begin(_role: String, _what: String) -> void:
		pass
@@ALL_SET_OUT@@
class FakeMorning:
@@CARRIES@@
	var home: FakeHouse
	var story := FakeStory.new()
	var _aloud := []
	var _chats := {}
@@ON_SAID@@
@@CALL@@
func _initialize() -> void:
	var home := FakeHouse.new()
	var morning := FakeMorning.new()
	morning.home = home
	home.said.connect(morning._on_said)
	home._all_set_out()
	var heard := morning._aloud.any(func(line: Array) -> bool: return line[0] == "mother" and line[1] == Words.CALLS["ran_ahead"][1])
	print("set-out cue distance 13m, heard: ", heard, ", aim: ", morning.story.hud.current)
	if not heard or morning.story.hud.current != Words.AIMS["go_along"]:
		quit(1)
		return
	home.distances["mother"] = 10.0
	morning._aloud.clear()
	home._all_set_out()
	heard = morning._aloud.any(func(line: Array) -> bool: return line[0] == "mother" and line[1] == Words.CALLS["ran_ahead"][1])
	if heard:
		quit(2)
		return
	home.distances["mother"] = 17.0
	morning._aloud.clear()
	home._all_set_out()
	heard = morning._aloud.any(func(line: Array) -> bool: return line[0] == "mother" and line[1] == Words.CALLS["ran_ahead"][1])
	print("close and too-far boundaries passed: ", not heard)
	quit(3 if heard else 0)
'''
patterns = {
    "ALL_SET_OUT": (house, r"^func _all_set_out\(\) -> void:\n[\s\S]*?(?=\n\n)"),
    "CARRIES": (morning, r"^const CARRIES := \{[\s\S]*?\n\}\nconst VOICE := [\d.]+"),
    "ON_SAID": (morning, r"^func _on_said\(role: String, what: String\) -> void:\n[\s\S]*?(?=\n\n)"),
    "CALL": (morning, r"^func _call\(what: String\) -> Array:\n[\s\S]*?(?=\n\n)"),
    "CALLS": (words, r"^const CALLS := \{[\s\S]*?\n\}"),
    "AIMS": (words, r"^const AIMS := \{[\s\S]*?\n\}"),
}
for key, (source, pattern) in patterns.items():
    template = template.replace("@@" + key + "@@", extract(source, pattern))

with tempfile.TemporaryDirectory(prefix="1947-setout-") as name:
    project = pathlib.Path(name)
    (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="setout-regression"\n')
    (project / "check.gd").write_text(template)
    result = subprocess.run(
        [sys.argv[1] if len(sys.argv) > 1 else "godot",
         "--headless", "--path", str(project), "--script", "check.gd"],
        timeout=30,
    )
    raise SystemExit(result.returncode)
