"""Prepare a split static Godot export. Use after web_pack.gd, in a fresh output directory."""
from pathlib import Path
import hashlib
import json
import shutil
import sys


def split(origin, out):
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        raise ValueError("Use an empty directory to avoid mixing campaigns")
    for path in origin.iterdir():
        if path.is_file() and path.name not in ("index.pck.gz", "index.html"):
            shutil.copyfile(path, out / path.name)
    chunks = []
    with (origin / "index.pck.gz").open("rb") as pack:
        while data := pack.read(8 * 1024 * 1024):
            digest = hashlib.sha256(data).hexdigest()[:16]
            name = f"campaign-{len(chunks):02d}-{digest}.bin"
            (out / name).write_bytes(data)
            chunks.append(name)
    page = (origin / "index.html").read_text()
    needle = "const campaignFiles = [];"
    if page.count(needle) != 1 or not chunks:
        raise ValueError("Unexpected campaign pack or web template")
    (out / "index.html").write_text(page.replace(needle, "const campaignFiles = " + json.dumps(chunks) + ";"))


if __name__ == "__main__":
    split(*map(Path, sys.argv[1:]))
