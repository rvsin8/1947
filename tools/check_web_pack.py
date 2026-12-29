"""Open every exported record using Godot's mounted pack, separate from the checkout.

    python3 tools/check_web_pack.py ../index.pck ../export.log --out ../contents.json

Use the complete --export-pack log. Pass the browser pack built by web_copy.gd.
"""
import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
INSPECT = """
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var entries := {}
	var failures := 0
	var paths := FileAccess.get_file_as_string(args[0]).split("\\n", false)
	for relative in paths:
		var path := "res://" + relative
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty():
			printerr("Empty or missing ", path)
			failures += 1
			continue
		var kind := relative.get_extension()
		var source := path
		if kind == "remap" or kind == "import":
			source = path.get_basename()
		if kind in ["import", "remap", "gdshader", "res"]:
			var resource := load(source)
			if resource == null:
				printerr("Could not load ", source)
				failures += 1
				continue
			kind = resource.get_class()
			if resource is GDScript and not resource.can_instantiate() and not resource.is_abstract():
				printerr("Invalid compiled script ", source)
				failures += 1
			var points: int = {"res://assets/light/lahore.res": 302400, "res://assets/light/amritsar.res": 166400}.get(source, 0)
			if points > 0 and resource.get("pictures").size() != 2 * points:
				printerr("Unexpected sky texture")
				failures += 1
		if kind == "json" and JSON.parse_string(bytes.get_string_from_utf8()) == null:
			printerr("Malformed ", path)
			failures += 1
		entries[relative] = [bytes.size(), FileAccess.get_sha256(path), kind]
	var report := FileAccess.open(args[1], FileAccess.WRITE)
	report.store_string(JSON.stringify(entries))
	report.close()
	quit(1 if failures else 0)
"""


def inspect(pack, log):
    paths = re.findall(r"Storing File: res://([^\n\r\x1b]+)", log.read_text(errors="replace"))
    expected = {"project.binary", "scripts/main.gd.remap", "assets/light/lahore.res", "assets/light/amritsar.res",
                "data/historical_claims.json", "scripts/story/story.gd.remap"}
    if len(paths) != len(set(paths)) or not expected.issubset(paths):
        raise ValueError("Missing or duplicate paths in the export log")
    with TemporaryDirectory() as td:
        work = Path(td)
        (work / "entries.txt").write_text("\n".join(paths))
        (work / "inspect.gd").write_text(INSPECT)
        result = subprocess.run(["godot", "--headless", "--rendering-method", "gl_compatibility",
                                 "--main-pack", str(pack.resolve()), "--script", str(work / "inspect.gd"),
                                 "--", str(work / "entries.txt"), str(work / "records.json")],
                                cwd=work, env=dict(os.environ, XDG_DATA_HOME=str(work / "profile")),
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=240)
        if result.returncode or "ERROR:" in result.stdout:
            raise RuntimeError(result.stdout[:4000])
        entries = json.loads((work / "records.json").read_text())
    if set(entries) != set(paths):
        raise ValueError("Incomplete readback")
    for name, (_, digest, _) in entries.items():
        if name.startswith("shaders/") or name == "data/historical_claims.json":
            if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != digest:
                raise ValueError(f"Stale export of {name}")
    return dict(pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(), count=len(entries),
                types=Counter(item[2] for item in entries.values()), records=entries)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pack", type=Path)
    parser.add_argument("log", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    record = inspect(args.pack, args.log)
    args.out.write_text(json.dumps(record, indent=2, sort_keys=True) + "\n")
    print(record["count"], "records", record["types"])
