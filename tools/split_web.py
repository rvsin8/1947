"""Prepare a split Godot 4.8 export after web_pack.gd, in a fresh output directory."""
from pathlib import Path
import hashlib
import json
import shutil
import sys


PART_SIZE = 1024 * 1024
ARCHIVES = {"campaign": "index.pck.gz", "engine": "index.wasm.gz"}


def split(origin, out):
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        raise ValueError("Use an empty directory to avoid mixing campaigns")

    page = (origin / "index.html").read_text(encoding="utf-8")
    for label, archive in ARCHIVES.items():
        if page.count(f"const {label}Files = [];") != 1:
            raise ValueError("Unexpected web template: missing or repeated " + label + " manifest")
        if not (origin / archive).stat().st_size:
            raise ValueError("Empty archive: " + archive)

    # In the pinned 4.8 template a failed reader rejects a detached promise.
    # Return that promise to ReadableStream so the engine can report a failure.
    loader = (origin / "index.js").read_text(encoding="utf-8")
    needle = "onloadprogress(reader, controller).then(function () {"
    if loader.count(needle) != 1:
        raise ValueError("Review the progress reader in this Godot runtime")
    if "return " + needle not in loader:
        loader = loader.replace(needle, "return " + needle)

    for path in origin.iterdir():
        if path.is_file() and path.name not in (*ARCHIVES.values(), "index.html", "index.js"):
            shutil.copyfile(path, out / path.name)
    (out / "index.js").write_text(loader, encoding="utf-8")

    for label, archive in ARCHIVES.items():
        chunks = []
        with (origin / archive).open("rb") as stream:
            while data := stream.read(PART_SIZE):
                digest = hashlib.sha256(data).hexdigest()
                name = f"{label}-{len(chunks):02d}-{digest[:16]}.bin"
                (out / name).write_bytes(data)
                chunks.append({"name": name, "size": len(data), "sha256": digest})
        marker = f"const {label}Files = "
        page = page.replace(marker + "[];", marker + json.dumps(chunks, separators=(",", ":")) + ";")
    (out / "index.html").write_text(page, encoding="utf-8")


if __name__ == "__main__":
    split(*map(Path, sys.argv[1:]))
