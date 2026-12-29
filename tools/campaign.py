#!/usr/bin/env python3
"""Run the campaign with isolated saves. Rebuild a report with --collect.

From an imported 4.8 checkout:
    python3 tools/campaign.py --jobs 4 --out build/campaign
    python3 tools/campaign.py --collect --out build/campaign

A full run includes all registered groups, a jump from the carriage, two
failure fixtures, the October recovery walk and a separate save matrix.
Observations are sets, not a claim of exhaustive input permutations.
"""
import argparse
import concurrent.futures
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def values(path, name):
    source = (ROOT / path).read_text(encoding="utf8")
    match = re.search(r"^const " + name + r"\b[^=]*=\s*\[([^\]]*)\]", source, re.M)
    if not match:
        raise ValueError(f"Cannot read {name} in {path}")
    return re.findall(r'"(\w+)"', match.group(1))


GROUPS = values("tests/checks.gd", "GROUPS")
BEATS = values("scripts/story/story.gd", "BEATS")
JOURNEY = "scripts/story/journey.gd"
RAIL = values(JOURNEY, "RAIL")
NIGHT = ["door", "gate", "dawn"]
EXTRA = {
    "missed_departure": ["missed_departure.gd"],
    "checkpoint_matrix": ["checkpoint_matrix.gd"],
    "jump_down": ["rail_departure/check.gd", "--", "alone"],
}
CASES = GROUPS + list(EXTRA)
if len(set(CASES)) != len(CASES) or not GROUPS:
    raise ValueError("Missing or duplicate test groups")

# Every adjacent chapter transition plus the shortcut for a departure.
# The terminal 'done' hands directly to 'after' without another physics tick.
REQUIRED = {
    "beat": BEATS,
    "checkpoint": BEATS,
    "edge": [f"{a}>{b}" for a, b in zip(BEATS, BEATS[1:])] + ["train>passage"],
    "departure": values("scripts/story/morning_text.gd", "ALL_ENDS"),
    "missed": ["nobody", "knew", "half", "late"],
    "night": NIGHT,
    "step": [s for s in values(JOURNEY, "STEPS") if s != "done"],
    "entry": values(JOURNEY, "BOOK"),
    "completed_route": RAIL + NIGHT,
    "finish": ["cover"],
}


def run(name, out):
    args = EXTRA.get(name, ["observe_campaign.gd", "--", name])
    cmd = ["godot", "--headless", "--fixed-fps", "60", "--script", "res://tests/" + args[0], *args[1:]]
    env = {k: v for k, v in os.environ.items() if not k.startswith("CROSSING_")}
    if name == "jump_down":
        env["CROSSING_SPOT"] = "jump"
    with tempfile.TemporaryDirectory(dir=out) as user, (out / f"grp-{name}.log").open("w") as log:
        env["XDG_DATA_HOME"] = user
        try:
            result = subprocess.run(cmd, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=1800)
            if result.returncode:
                print(f"\nFAILED: process exited with {result.returncode}", file=log)
        except subprocess.TimeoutExpired:
            print("\nFAILED: process timeout", file=log)
    print(name, flush=True)


def report(out):
    observations, checks, failed = {}, {}, []
    coverage = {}
    for name in CASES:
        path = out / f"grp-{name}.log"
        raw = path.read_text(encoding="utf8", errors="replace") if path.is_file() else ""
        counts = re.findall(r"^(\d+) checks passed, (\d+) failed$", raw, re.M)
        rows = re.findall(r"^CAMPAIGN (.+)$", raw, re.M)
        if (len(counts) != 1 or counts[0][1] != "0" or int(counts[0][0]) == 0
                or re.search(r"ERROR:|TROUBLE:|FAILED:", raw)
                or (name in GROUPS and f"== {name}\n" not in raw)
                or (name == "jump_down" and not ("LANDED " in raw and "CHAPTER missed into August" in raw))
                or (name == "checkpoint_matrix" and "JOURNEY_CASES 1080\n" not in raw)
                or (name in GROUPS + ["missed_departure"] and len(rows) != 1)):
            failed.append(name)
            continue
        checks[name] = int(counts[0][0])
        if rows:
            observed = json.loads(rows[0]).get(name, {})
            observations[name] = observed
            for kind, items in observed.items():
                coverage.setdefault(kind, set()).update(items)
    missing = {}
    for kind, expected in REQUIRED.items():
        gaps = set(expected) - coverage.get(kind, set())
        if gaps:
            missing[kind] = sorted(gaps)
    # A direct restore into the last page must never stand in for the walk.
    for route in RAIL + NIGHT:
        name = ("train_pair" if route == "with_him" else f"train_{route}") if route in RAIL else route
        start = "train" if route in RAIL else "august"
        evidence = observations.get(name, {})
        expected = [start, "passage", "crossing", "after"] if route in RAIL else BEATS[BEATS.index(start):]
        if (evidence.get("beat") != expected or evidence.get("completed_route") != [route]
                or evidence.get("departure" if route in RAIL else "night") != [route]
                or "cover" not in evidence.get("finish", [])):
            missing.setdefault("route_to_cover", []).append(route)
    for path in ("july", "silent"):
        if observations.get(path, {}).get("beat") != BEATS or "cover" not in observations.get(path, {}).get("finish", []):
            missing.setdefault("cover_to_cover", []).append(path)
    summary = {"passed": not failed and not missing, "groups": len(checks), "expected": len(CASES),
               "checks": sum(checks.values()), "failed_or_incomplete": failed, "unobserved": missing}
    result = dict(summary, required=REQUIRED, counts=checks, observed={k: sorted(v) for k, v in coverage.items()},
                  by_group=observations)
    (out / "campaign.json").write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf8")
    print(json.dumps(summary, indent=2))
    return 0 if summary["passed"] else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--out", type=Path, default=ROOT / "build/campaign")
    parser.add_argument("--collect", action="store_true", help="only read existing group logs")
    opts = parser.parse_args()
    if opts.jobs < 1:
        parser.error("--jobs must be positive")
    folder = opts.out.resolve()
    folder.mkdir(exist_ok=True, parents=True)
    if not opts.collect:
        with concurrent.futures.ThreadPoolExecutor(max_workers=opts.jobs) as pool:
            list(pool.map(lambda case: run(case, folder), CASES))
    raise SystemExit(report(folder))
