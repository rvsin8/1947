"""Check two test_webkit.py traces against the same split export.

    python3 tools/web_proof.py ../web ../desktop ../phone --out ../browsers.json

Requires the interruption flags documented in docs/1947-release-contract.md.
The optional console and RSS logs come from redirecting stdout/stderr to
"log" and periodically sampling the isolated test view's process in KiB.
"""
import argparse
import gzip
import hashlib
import json
import math
from pathlib import Path
import re
from statistics import median
import struct

COMMON = ["cover", "intro", "skip", "courtyard"]
FINISH = ["reload", "continued", "terminated-during-play", "reopened", "recovered", "complete"]
DESKTOP = ["start", *COMMON, "click", "after-movement", "paused", *FINISH]
PHONE = ["start", "missing-part", "retry", "portrait", *COMMON, "two-contacts",
         "after-movement", "turned", "rotation-pause", "resumed", "paused",
         "reduced-viewport", "reduced-playing", "reduced-paused", "restored-viewport", *FINISH]


def require(condition, detail):
    if not condition:
        raise ValueError(detail)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def check(folder, mode, files):
    ordered = [json.loads(s) for s in (folder / "events.jsonl").read_text().splitlines()]
    by_name = {e["event"]: e for e in ordered}
    steps = [e["event"] for e in ordered]
    require(steps == (PHONE if mode == "phone" else DESKTOP), (mode, steps))
    start = by_name["start"]
    require(start["mode"] == mode and start["files"] == files and ordered[-1]["unchanged"], mode)
    require(by_name["terminated-during-play"]["reason"] == 2, "Missing intentional termination")
    if mode == "desktop":
        require(by_name["click"]["locked"], "No pointer lock")
    else:
        require("404" in by_name["missing-part"]["text"], "Did not observe missing asset")
        require("iPhone" in by_name["cover"]["ua"], "Phone profile missing")
    images = {}
    for name, event in by_name.items():
        require(not event.get("errors"), (name, event.get("errors")))
        if name in {"start", "skip", "click", "missing-part", "retry", "terminated-during-play", "complete"}:
            continue
        portrait = name in {"portrait", "turned"}
        size = [1280, 720] if mode == "desktop" else [844, 390]
        if portrait:
            size = [390, 844]
        if name.startswith("reduced-"):
            size = [750, 369]
        require(event["size"] == size and event["loaded"] and event["turned"] == portrait, name)
        png = (folder / (name + ".png")).read_bytes()
        require(png.startswith(b"\x89PNG\r\n\x1a\n") and struct.unpack(">II", png[16:24]) == tuple(size), name)
        images[name] = sha(png)
    for name in ("courtyard", "continued", "recovered"):
        require(len(by_name[name]["playingFrames"]) >= 5, name)
    times = by_name["after-movement"]["playingFrames"]
    gaps = [b[0] - a[0] for a, b in zip(times, times[1:])]
    draws = [b[1] for b in times[1:]]
    require(min(gaps) > 0 and median(draws) > 0, "No measurable play")
    memory = None
    if (folder / "rss.log").exists():
        samples = [int(line.split()[-1]) for line in (folder / "rss.log").read_text().splitlines()
                   if "WebKitWebProces" in line]
        if samples:
            memory = round(max(samples) / 1024, 1)
    if (folder / "log").exists():
        console = (folder / "log").read_text(errors="replace")
        require(not re.search("SCRIPT ERROR:|SHADER ERROR:|CONSOLE RENDERING ERROR|CONSOLE ERROR ERROR:", console),
                "Inspect browser errors")
    return dict(webkit=start["webkit"], steps=steps, software_gl=start["software_gl"],
                images=images, cover_ms=by_name["cover"]["time_ms"], rss_mib=memory,
                intervals=len(gaps), median_ms=median(gaps), p95_ms=sorted(gaps)[math.ceil(len(gaps)*0.95)-1],
                median_draws=median(draws))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("web", "desktop", "phone"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    options = parser.parse_args()
    files = {p.relative_to(options.web).as_posix(): sha(p.read_bytes())
             for p in options.web.rglob("*") if p.is_file()}
    parts = sorted(options.web.glob("campaign-*.bin"))
    require(parts, "Missing split export")
    for index, p in enumerate(parts):
        require(p.name == f"campaign-{index:02d}-{files[p.name][:16]}.bin", p.name)
    data = gzip.decompress(b"".join(p.read_bytes() for p in parts))
    report = dict(pack_sha256=sha(data), pack_bytes=len(data), files=files,
                  desktop=check(options.desktop, "desktop", files), phone=check(options.phone, "phone", files))
    options.out.write_text(json.dumps(report, indent=2) + "\n")
    print("Verified both browser traces against pack", report["pack_sha256"])


if __name__ == "__main__":
    main()
