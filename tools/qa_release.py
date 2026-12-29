#!/usr/bin/env python3
"""Native campaign release gate. Browser and deployment checks stay separate.

Run the extra fixtures against an imported 4.8 checkout, using a campaign
directory produced by campaign.py. --full also runs that campaign in order.
    python3 tools/qa_release.py --campaign build/campaign --out build/decisions
    python3 tools/qa_release.py --campaign build/campaign --out build/decisions --collect

A full run binds both suites to one runtime snapshot. Existing campaign logs
are revalidated from scratch but cannot establish which source created them.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

import campaign

ROOT = campaign.ROOT
EXTRA = ("history", "coin_return", "sunday_reports", "save_decisions", "kept_memories", "attention", "visibility",
         "reply_matrix", "station_choices", "letter_choices")
LOG_NAMES = tuple("grp-" + name for name in campaign.CASES)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None


def runtime():
    manifest = {}
    for folder in ("scripts", "scenes", "assets", "shaders"):
        for path in (ROOT / folder).rglob("*"):
            if path.is_file() and path.suffix != ".uid":
                manifest[path.relative_to(ROOT).as_posix()] = digest(path)
    manifest["project.godot"] = digest(ROOT / "project.godot")
    return hashlib.sha256(json.dumps(manifest, sort_keys=True).encode()).hexdigest()


def suite_source():
    source = {str(p.relative_to(ROOT)): digest(p) for p in (ROOT / "tests").rglob("*.gd")}
    return hashlib.sha256(json.dumps(source, sort_keys=True).encode()).hexdigest()


def history_source():
    return {path: digest(ROOT / path) for path in (
        "tests/check_history.py", "data/historical_claims.json", "docs/1947-historical-evidence-2026-12-28.md")}


def tool_source():
    return {name: digest(ROOT / "tools" / name)
            for name in ("coin_return.gd", "sunday_reports.gd", "campaign.py", "qa_release.py")}


def hashes(folder, names):
    return {name: digest(folder / f"{name}.log") for name in names}


def wait_for_memory(min_mib):
    """Linux-only opt-in to coexist with an export or another test process."""
    if not min_mib:
        return
    while True:
        info = Path("/proc/meminfo").read_text()
        available = int(re.search(r"^MemAvailable:\s*(\d+)", info, re.M).group(1))
        if available >= 1024 * min_mib:
            return
        time.sleep(2)


def execute(folder, min_mib=0):
    folder.mkdir(exist_ok=True, parents=True)
    (folder / "fixtures.json").unlink(missing_ok=True)
    before = runtime(), suite_source(), history_source(), tool_source()
    codes = {}
    for name in EXTRA:
        wait_for_memory(min_mib)
        print("Testing", name, flush=True)
        env = {key: val for key, val in os.environ.items() if not key.startswith("CROSSING_")}
        script = "character/attention" if name == "attention" else name
        cmd = ["godot", "--headless", "--fixed-fps", "60"]
        if name in ("attention", "visibility"):
            cmd.append("--disable-render-loop")
        cmd.extend(["--script", f"res://tests/{script}.gd"])
        if name == "history":
            cmd = [sys.executable, "-I", "tests/check_history.py"]
        elif name in ("coin_return", "sunday_reports"):
            cmd[-1] = f"res://tools/{name}.gd"
        with tempfile.TemporaryDirectory() as user, (folder / f"{name}.log").open("w") as log:
            env["XDG_DATA_HOME"] = user
            try:
                codes[name] = subprocess.run(cmd, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT,
                                             timeout=1200).returncode
            except subprocess.TimeoutExpired:
                codes[name] = "timeout"
    result = dict(runtime=before[0], tests=before[1], history=before[2], tools=before[3],
                  unchanged=before == (runtime(), suite_source(), history_source(), tool_source()),
                  codes=codes, logs=hashes(folder, EXTRA))
    (folder / "fixtures.json").write_text(json.dumps(result, indent=2) + "\n")


def station_choices():
    source = (ROOT / "scripts/story/morning_text.gd").read_text(encoding="utf8")
    rows = re.search(r"^const REPLIES := (\{.*?^\})", source, re.M | re.S)
    if not rows:
        raise ValueError("Cannot identify station replies")
    menus = json.loads(re.sub(r",\s*}", "}", rows.group(1)))
    return {"grandfather/found"} | {f"{menu}/{row[0]}" for menu, options in menus.items() for row in options}


def marker(text, name):
    rows = re.findall("^" + name + " (.+)$", text, re.M)
    if len(rows) == 1:
        try:
            return json.loads(rows[0])
        except ValueError:
            return None
    return None


def receipt(path):
    if path.is_file():
        try:
            record = json.loads(path.read_text(encoding="utf8"))
            if isinstance(record, dict):
                return record
        except ValueError:
            pass
    return {}


def verify(folder, groups):
    errors, counts, evidence = [], {}, {}
    fingerprint, tests = runtime(), suite_source()
    audit = receipt(folder / "fixtures.json")
    logs = hashes(folder, EXTRA)
    if (audit.get("runtime") != fingerprint or audit.get("tests") != tests or audit.get("history") != history_source()
            or audit.get("tools") != tool_source()
            or audit.get("unchanged") is not True or audit.get("logs") != logs
            or audit.get("codes") != dict.fromkeys(EXTRA, 0)):
        errors.append("Missing, stale, incomplete or changed fixture run")
    for name in EXTRA:
        path = folder / f"{name}.log"
        text = path.read_text(encoding="utf8", errors="replace") if path.is_file() else ""
        if name == "history":
            if "Audited " not in text or "13 August +05:30" not in text or "25 July +05:30" not in text:
                errors.append("Missing ledger or lighting checks")
            evidence[name] = text.splitlines()
            continue
        passed = re.findall(r"^([1-9]\d*) (?:character |visibility )?checks passed, 0 failed$", text, re.M)
        if len(passed) != 1 or re.search(r"ERROR:|TROUBLE:|FAILED:|^FAIL ", text, re.M):
            errors.append(name)
            continue
        counts[name] = int(passed[0])
        if name == "reply_matrix":
            if "REPLY_MENUS 36 INPUT_TRIALS 248\n" not in text:
                errors.append("Incomplete touch and controller matrix")
        elif name == "station_choices":
            choices = marker(text, "STATION_CHOICES")
            if not isinstance(choices, list) or not all(isinstance(c, str) for c in choices) or set(choices) != station_choices():
                errors.append("Station menu coverage")
            evidence[name] = choices
        elif name == "coin_return":
            rows = marker(text, "CAMPAIGN")
            walk = rows.get(name) if isinstance(rows, dict) else None
            if (not isinstance(walk, dict) or "Return the coins to Mother." not in walk.get("objective", [])
                    or "errand_back>tell" not in walk.get("edge", []) or "tell" not in walk.get("checkpoint", [])):
                errors.append("Unverified empty-handed return")
            evidence[name] = walk
        elif name == "sunday_reports":
            rows = marker(text, "CAMPAIGN")
            walk = rows.get(name) if isinstance(rows, dict) else None
            expected = {"bundle/" + key for key in (
                "road_shut", "lamp_man", "station_road", "he_stays", "line_known", "no_one_moves")}
            if not isinstance(walk, dict) or not expected <= set(walk.get("said", [])):
                errors.append("Missing Sunday reports")
            evidence[name] = walk
        elif name == "letter_choices":
            rows = marker(text, "CAMPAIGN")
            walk = rows.get(name) if isinstance(rows, dict) else None
            if (not isinstance(walk, dict) or "tell>bundle" not in walk.get("edge", [])
                    or "tell/quiet_door" not in walk.get("shown", [])
                    or not {"radio/two", "line/gate", "line/before", "line/still", "line/thursday"} <= set(walk.get("said", []))):
                errors.append("Missing July or August decisions")
            evidence[name] = walk
        elif name == "save_decisions":
            states = marker(text, "DECISION_STATES")
            if states != {"chronology": 20, "goodbyes": 54, "distinct_accounts": 22,
                          "letters": 120, "partial_and_complete_drafts": 184, "postmarks": 16}:
                errors.append("Incomplete decision state coverage")
            evidence[name] = states
    observed = campaign.evaluate(groups)
    if not observed["passed"]:
        errors.append("Campaign incomplete or failed")
    group_logs = hashes(groups, LOG_NAMES)
    source = groups / "campaign-source.json"
    if source.exists():
        record = receipt(source)
        if (record.get("runtime") != fingerprint or record.get("tests") != tests
                or record.get("unchanged") is not True or record.get("logs") != group_logs):
            errors.append("Missing, stale or changed campaign run")
    summary = dict(passed=not errors, failures=errors, runtime_sha256=fingerprint, tests_sha256=tests,
                   campaign_bound=source.exists() and not errors, groups=observed["groups"],
                   campaign_checks=observed["checks"], additional_checks=sum(counts.values()))
    detail = dict(summary, fixtures=counts, evidence=evidence, fixture_logs=logs, campaign_logs=group_logs,
                  campaign_failures=observed["failed_or_incomplete"], missing=observed["unobserved"])
    (folder / "release.json").write_text(json.dumps(detail, indent=2) + "\n")
    print(json.dumps(summary, indent=2))
    return int(bool(errors))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--campaign", type=Path, default=ROOT / "build/campaign")
    parser.add_argument("--out", type=Path, default=ROOT / "build/decisions")
    parser.add_argument("--min-available-mib", type=int, default=0,
                        help="Linux only. Wait for this much available memory before starting each case")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--collect", action="store_true", help="only validate existing logs and receipts")
    mode.add_argument("--full", action="store_true", help="also run and fingerprint all campaign groups")
    options = parser.parse_args()
    if options.min_available_mib < 0 or (options.min_available_mib and not Path("/proc/meminfo").is_file()):
        parser.error("a positive memory threshold requires Linux /proc/meminfo")
    folder, groups = options.out.resolve(), options.campaign.resolve()
    folder.mkdir(parents=True, exist_ok=True)
    if options.full:
        groups.mkdir(parents=True, exist_ok=True)
        source = groups / "campaign-source.json"
        source.write_text("{}\n")
        before = runtime(), suite_source()
        for name in campaign.CASES:
            wait_for_memory(options.min_available_mib)
            campaign.run(name, groups)
        result = dict(runtime=before[0], tests=before[1], unchanged=before == (runtime(), suite_source()),
                      logs=hashes(groups, LOG_NAMES))
        source.write_text(json.dumps(result, indent=2) + "\n")
        campaign.report(groups)
    if not options.collect:
        execute(folder, options.min_available_mib)
    return verify(folder, groups)


if __name__ == "__main__":
    raise SystemExit(main())
