"""Offline checks on the release audit. Requires Python 3.9+ and the IANA time zone database."""
from collections import Counter
from datetime import datetime, timedelta
from math import asin, cos, degrees, radians, sin, tau
from pathlib import Path
from zoneinfo import ZoneInfo
import json
import re


ROOT = Path(__file__).resolve().parents[1]


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


def elevation(month, day, hour, minute):
    """NOAA fractional-year approximation for Lahore, geometric elevation before refraction."""
    date = datetime(1947, month, day, hour, minute, tzinfo=ZoneInfo("Asia/Karachi"))
    assert date.utcoffset() == timedelta(hours=5, minutes=30), date
    local = hour + minute / 60
    y = tau / 365 * (date.timetuple().tm_yday - 1 + (local - 12) / 24)
    eq = 229.18 * (0.000075 + 0.001868 * cos(y) - 0.032077 * sin(y)
                   - 0.014615 * cos(2 * y) - 0.040849 * sin(2 * y))
    dec = (0.006918 - 0.399912 * cos(y) + 0.070257 * sin(y)
           - 0.006758 * cos(2 * y) + 0.000907 * sin(2 * y)
           - 0.002697 * cos(3 * y) + 0.00148 * sin(3 * y))
    hour_angle = radians((local * 60 + eq + 4 * 74.34 - date.utcoffset().total_seconds() / 60) / 4 - 180)
    lat = radians(31.55)
    return degrees(asin(sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(hour_angle)))


def check_time():
    plates = read("scripts/story/script_text.gd")
    assert "25 JULY 1947, 5:45 PM" in plates
    weekdays = ("MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY")
    for day in (10, 13, 17):
        weekday = weekdays[datetime(1947, 8, day).weekday()]
        assert f"{weekday}, {day} AUGUST 1947" in plates, (day, weekday)
    assert "const LEAVES := 8 * 60 + 40" in read("scripts/world/rail/train.gd")
    assert "const SUN_UP := 8 * 60 + 50" in read("scripts/story/morning.gd")
    looks = dict(re.findall(r'"(\w+)":\s*\{\s*"sun": Vector2\(([\d.]+),', read("scripts/world/season.gd")))
    first = elevation(8, 13, 7, 0)
    last = elevation(8, 13, 8, 50)
    train = elevation(8, 13, 8, 40)
    for name, actual in [("first_sun", first), ("departure", last)]:
        assert abs(float(looks[name]) - actual) < 0.25, (name, actual, looks[name])
    assert first < train < last
    print(f"13 August +05:30   07:00 {first:.1f}°   08:40 train {train:.1f}°   08:50 light {last:.1f}°")
    print(f"25 July +05:30   17:45 {elevation(7, 25, 17, 45):.1f}°   authored light {looks['july']}°")


def check_ledger():
    rows = json.loads(read("data/historical_claims.json"))["claims"]
    claims = {row["id"]: row for row in rows}
    assert len(claims) == len(rows), "duplicate claim"
    review = read("docs/1947-historical-evidence-2026-12-28.md")
    links = dict(re.findall(r"^\[(\w+)\]: (https://\S+)$", review, flags=re.M))
    references = set(re.findall(r"\[(\w+)\]\[\]", review))
    assert links.keys() == references, "unresolved source in the evidence review"
    for key, text in re.findall(r"^\| `([a-z0-9_]+)` \| (.+)$", review, flags=re.M):
        for name in re.findall(r"\[(\w+)\]\[\]", text):
            assert links[name] in claims[key]["source"], (key, name)
    reviewed = re.findall(r"^\| `([a-z0-9_]+)` \| (\w+) \|", review, flags=re.M)
    assert len(reviewed) == len(dict(reviewed)) == 61, "review scope changed or ID repeated"
    assert {key for key, row in claims.items() if row["status"] == "UNVERIFIED"} <= dict(reviewed).keys()
    for key, decision in reviewed:
        row = claims[key]
        assert row["status"] == decision and row["needs_review"] and row["to_check"], key
        if decision == "FICTION":
            assert "fictional" in row["source"], key
        if decision == "SOURCED":
            assert "https://" in row["source"], key
    print("Audited", dict(Counter(dict(reviewed).values())), "Full ledger", dict(Counter(r["status"] for r in rows)))


if __name__ == "__main__":
    check_ledger()
    check_time()
