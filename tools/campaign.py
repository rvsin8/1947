#!/usr/bin/env python3
"""Run the campaign with isolated saves. Rebuild a report with --collect.

From an imported 4.8 checkout:
    python3 tools/campaign.py --jobs 4 --out build/campaign
    python3 tools/campaign.py --collect --out build/campaign

A full run includes all registered groups, a jump from the carriage, two
failure fixtures, the October recovery walk, rare station objectives,
the declined cloth and silent arch decisions, and a separate save matrix.
Observations are sets, not a claim of exhaustive input permutations.
Two independent UI and narrative checks can be run alongside the walks:
    godot --headless --fixed-fps 60 --script res://tests/reply_matrix.gd
    godot --headless --fixed-fps 60 --script res://tests/kept_memories.gd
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


def objective_texts():
    """The two named HUD dictionaries, including each packing count."""
    result = []
    for name in ("script_text", "morning_text"):
        source = (ROOT / f"scripts/story/{name}.gd").read_text(encoding="utf8")
        table = re.search(r"^const AIMS := (\{.*?^\})", source, re.M | re.S)
        if not table:
            raise ValueError(f"No AIMS in {name}")
        for key, text in json.loads(re.sub(r",\s*}", "}", table.group(1))).items():
            result.extend([text % i for i in range(3)] if key == "pack" else [text])
    return result


def decisions(chapter, menu):
    source = (ROOT / f"scripts/story/{chapter}_text.gd").read_text(encoding="utf8")
    table = re.search(r"^const " + menu + r" := \[(.*?)^\]", source, re.M | re.S)
    if not table or not (choices := re.findall(r'^\s*\["(\w+)"', table.group(1), re.M)):
        raise ValueError(f"No replies in {chapter}/{menu}")
    return [f"{chapter}/{choice}" for choice in choices]


def edges(beats):
    return [f"{a}>{b}" for a, b in zip(beats, beats[1:])]


GROUPS = values("tests/checks.gd", "GROUPS")
BEATS = values("scripts/story/story.gd", "BEATS")
JOURNEY = "scripts/story/journey.gd"
RAIL = values(JOURNEY, "RAIL")
NIGHT = ["door", "gate", "dawn"]
EXTRA = {
    "branch_walks": ["branch_walks.gd"],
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
    "edge": edges(BEATS) + ["train>passage"],
    "objective": objective_texts(),
    "said": (["train/find_out"] + decisions("passage", "NAME") + decisions("crossing", "NAME")
             + decisions("crossing", "MESSAGE") + decisions("crossing", "IDENTITY")),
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


def evaluate(out):
    """Validate the raw logs, independent of any earlier summary."""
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
                or (name in GROUPS + ["missed_departure", "branch_walks"] and len(rows) != 1)):
            failed.append(name)
            continue
        if rows:
            try:
                payload = json.loads(rows[0])
            except json.JSONDecodeError:
                failed.append(name)
                continue
            if not isinstance(payload, dict) or set(payload) - {name}:
                failed.append(name)
                continue
            observed = payload.get(name, {})
            if not isinstance(observed, dict) or any(
                    not isinstance(items, list) or not all(isinstance(item, str) for item in items)
                    for items in observed.values()):
                failed.append(name)
                continue
            observations[name] = observed
            for kind, items in observed.items():
                coverage.setdefault(kind, set()).update(items)
        checks[name] = int(counts[0][0])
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
        if (evidence.get("beat") != expected or evidence.get("checkpoint") != expected
                or evidence.get("edge") != edges(expected) or evidence.get("completed_route") != [route]
                or evidence.get("departure" if route in RAIL else "night") != [route]
                or "cover" not in evidence.get("finish", [])):
            missing.setdefault("route_to_cover", []).append(route)
    for path in ("july", "silent"):
        evidence = observations.get(path, {})
        if (evidence.get("beat") != BEATS or evidence.get("checkpoint") != BEATS
                or evidence.get("edge") != edges(BEATS) or "cover" not in evidence.get("finish", [])):
            missing.setdefault("cover_to_cover", []).append(path)
    for group, kind, expected in [
        ("finale", "entry", REQUIRED["entry"]),
        ("missed_departure", "missed", ["half", "late"]),
        ("branch_walks", "said", ["train/find_out", "passage/declined", "crossing/quiet"]),
    ]:
        gaps = set(expected) - set(observations.get(group, {}).get(kind, []))
        if gaps:
            missing[f"{group}/{kind}"] = sorted(gaps)
    summary = {"passed": not failed and not missing, "groups": len(checks), "expected": len(CASES),
               "checks": sum(checks.values()), "failed_or_incomplete": failed, "unobserved": missing}
    result = dict(summary, required=REQUIRED, counts=checks, observed={k: sorted(v) for k, v in coverage.items()},
                  by_group=observations)
    return result


def report(out):
    result = evaluate(out)
    summary = {key: result[key] for key in ("passed", "groups", "expected", "checks", "failed_or_incomplete", "unobserved")}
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
