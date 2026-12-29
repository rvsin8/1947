"""Reproduce the Lantern evidence register checks without network access.

Source URLs are checked structurally, not authenticated. The solar calculation
uses the existing conditional NOAA approximation. This is not human historical
review, a rights clearance, or verification of the game output.
"""
from collections import Counter
from copy import deepcopy
from datetime import date
import csv
import json
import math
from pathlib import Path, PurePosixPath
import re
from urllib.parse import urlsplit

from check_history import elevation

ROOT = Path(__file__).resolve().parents[1]
FIELDS = ("Claim ID", "Ledger status", "Finding", "Limit",
          "Sources checked in this review", "In the project")
COUNTS = Counter({
    ("SOURCED", "Bounded support"): 48,
    ("SOURCED", "Partial"): 4,
    ("SOURCED", "Calculation"): 2,
    ("UNVERIFIED", "Context only"): 22,
    ("UNVERIFIED", "Partial"): 1,
    ("UNVERIFIED", "Open"): 31,
    ("FICTION", "Fiction"): 30,
    ("ART DIRECTION", "Original staging"): 14,
})
SOLAR_CASES = (
    ("1947-07-25", "17:45", "july"),
    ("1947-08-13", "07:00", "first_sun"),
    ("1947-08-13", "08:40", ""),
    ("1947-08-13", "08:50", "departure"),
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def project_paths(value):
    paths = value.split(" | ")
    for entry in paths:
        path = PurePosixPath(entry)
        require(bool(entry) and str(path) == entry and not path.is_absolute()
                and ".." not in path.parts and "\\" not in entry,
                f"Invalid project path: {entry!r}")
    return paths


def validate(claims, rows, earlier_notes, exists):
    require(len(claims) == 138 and len(rows) == 152, "Lantern review scope changed")
    ids = [row["Claim ID"] for row in rows]
    require(len(set(ids)) == len(ids), "Duplicate review ID")
    require(Counter((r["Ledger status"], r["Finding"]) for r in rows) == COUNTS,
            "Disposition totals changed")
    links = set(re.findall(r"^\[(\w+)\]: https://\S+$", earlier_notes, re.M))
    staging_paths = set()
    for i, row in enumerate(rows):
        key = row["Claim ID"]
        require(re.fullmatch(r"[a-z0-9_]+", key), f"Malformed ID: {key}")
        require(bool(row["Limit"].strip()), f"Missing qualification: {key}")
        paths = project_paths(row["In the project"])
        for label in re.findall(r"\[(\w+)\]\[\]", row["Limit"]):
            require(label in links, f"Unresolved earlier source label: {key}/{label}")
        for source in row["Sources checked in this review"].split(" | "):
            if not source or (key == "story_sunday" and source == "Gregorian calendar"):
                continue
            u = urlsplit(source)
            require(u.scheme == "https" and bool(u.netloc) and not any(c.isspace() for c in source),
                    f"Invalid reference URL: {key}/{source}")
        if i < 138:
            claim = claims[i]
            require(key == claim["id"], f"Claim ID/order drift: {key}")
            require(row["Ledger status"] == claim["status"], f"Designation drift: {key}")
            require(claim["needs_review"] is True and bool(claim["to_check"].strip()),
                    f"Lost review qualification: {key}")
            require(paths == claim["used_in"], f"Claim path drift: {key}")
        else:
            require(row["Ledger status"] == "ART DIRECTION"
                    and row["Finding"] == "Original staging", f"Art staged as evidence: {key}")
            for path in paths:
                require(exists(path), f"Missing staging source: {key}/{path}")
                staging_paths.add(path)
    return len(staging_paths)


def validate_solar(rows, season):
    require([(r["date"], r["local_time"], r["authored_look"]) for r in rows]
            == list(SOLAR_CASES), "Solar table scope or timing changed")
    looks = dict(re.findall(r'"(\w+)":\s*\{\s*"sun": Vector2\(([\d.]+),', season))
    for row in rows:
        day = date.fromisoformat(row["date"])
        h, m = map(int, row["local_time"].split(":"))
        require((row["latitude"], row["longitude"], row["utc_offset"])
                == ("31.55", "74.34", "+05:30"), "Solar assumptions changed")
        e = elevation(day.month, day.day, h, m)
        require(math.isclose(e, float(row["calculated_geometric_elevation_deg"]),
                             rel_tol=0, abs_tol=0.000001), "Solar calculation mismatch")
        look = row["authored_look"]
        if look:
            authored = float(row["authored_elevation_deg"])
            require(authored == float(looks[look]), "Solar vs. art setting mismatch")
            require(math.isclose(authored - e, float(row["authored_minus_calculated_deg"]),
                                 rel_tol=0, abs_tol=0.000001), "Solar difference mismatch")
        else:
            require(not row["authored_elevation_deg"] and not row["authored_minus_calculated_deg"],
                    "Invented art reference for fictional departure")
    require([date(1947, 8, d).isoweekday() for d in (10, 14, 17)] == [7, 4, 7],
            "Gregorian weekday mismatch")


def exercise_mutations(claims, rows, earlier_notes, exists, solar, season):
    def reject(fn):
        try:
            fn()
        except ValueError:
            return
        raise ValueError("A deliberately corrupted audit was accepted")
    mutations = []
    changed = deepcopy(rows); changed[1]["Claim ID"] = changed[0]["Claim ID"]; mutations.append((claims, changed))
    mutations.append((claims, rows[:-1]))
    changed = deepcopy(rows); changed[0]["Ledger status"] = "FICTION"; mutations.append((claims, changed))
    changed_claims = deepcopy(claims); changed_claims[0]["needs_review"] = False; mutations.append((changed_claims, rows))
    changed = deepcopy(rows); changed[0]["In the project"] = "wrong.gd"; mutations.append((claims, changed))
    changed = deepcopy(rows); changed[0]["Limit"] += " [UnknownLabel][]"; mutations.append((claims, changed))
    changed = deepcopy(rows); changed[138]["In the project"] = "../escape"; mutations.append((claims, changed))
    changed = deepcopy(rows); changed[138]["In the project"] = "missing-staging-source.gd"; mutations.append((claims, changed))
    for c, r in mutations:
        reject(lambda: validate(c, r, earlier_notes, exists))
    changed_solar = deepcopy(solar)
    changed_solar[0]["calculated_geometric_elevation_deg"] = "36.0"
    reject(lambda: validate_solar(changed_solar, season))
    return len(mutations) + 1


def main():
    claims = json.loads((ROOT / "data/historical_claims.json").read_text(encoding="utf8"))["claims"]
    with (ROOT / "docs/lantern/Evidence.csv").open(encoding="utf8", newline="") as stream:
        reader = csv.DictReader(stream)
        require(tuple(reader.fieldnames or ()) == FIELDS, "Ledger columns changed")
        rows = list(reader)
    with (ROOT / "docs/lantern/Solar.csv").open(encoding="utf8", newline="") as stream:
        solar = list(csv.DictReader(stream))
    earlier_notes = (ROOT / "docs/1947-historical-evidence-2026-12-28.md").read_text(encoding="utf8")
    season = (ROOT / "scripts/world/season.gd").read_text(encoding="utf8")
    exists = lambda name: (ROOT / name).is_file()
    paths = validate(claims, rows, earlier_notes, exists)
    validate_solar(solar, season)
    corruptions = exercise_mutations(claims, rows, earlier_notes, exists, solar, season)
    print(f"PASS: 138 claims, 14 staging rows, {paths} staging paths, 4 solar values, {corruptions} corruptions rejected.")
    print("All original review qualifications retained; human historical and artwork review remains open.")


if __name__ == "__main__":
    main()
