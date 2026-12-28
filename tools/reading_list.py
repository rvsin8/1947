#!/usr/bin/env python3
"""Export the spoken lines and replies with their context in the game.

Run with Python 3 from anywhere. Does not contact any service or read saves.
The scene scripts use short literal arrays, including the rows assembled into
conversations. The exceptional dynamic sources are enumerated below. Narration,
settings, action hints and accessibility cues have their own English text.
"""
import argparse
import csv
import json
import re
import sys
import unicodedata
from collections import defaultdict
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]
STORY = BASE / "scripts" / "story"
LANGUAGE = BASE / "scripts" / "language"
CAST = dict(re.findall(r'"(\w+)": "([^"]*)"', (STORY / "script_text.gd")
                       .read_text(encoding="utf-8").split("const NAMES := {")[1].split("}")[0]))
QUOTE = r'"((?:[^"\\]|\\.)*)"'
PAIR = re.compile(r'\[\s*"(\w+)"\s*,\s*' + QUOTE)
TEXT = re.compile(QUOTE)
# These are choices. An ID such as "father" here names the answer,
# not the person saying it.
QUESTIONS = {
    "script_text": {"REPLIES"},
    "morning_text": {"REPLIES", "SHOES_REPLY"},
    "operator": {"DIAL"},
    "green_window": {"ROOM"},
    "tea": {"REPLY"},
    "crossing_text": {"NAME", "MESSAGE", "IDENTITY", "LAST"},
    "passage_text": {"NAME"},
}
ORDER = ("script_text", "tea", "measure", "operator", "green_window", "printers",
         "morning_text", "facts", "passage_text", "crossing_text", "crossing",
         "which_bridge", "dyer", "homecoming")
BRIDGE = {"DOOR": "devki", "SIDING": "devki", "WATER": "bimla", "SEND_ON": "child"}
TIMES = {"reader_time": "reader", "teaman_time": "teaman"}


def unique(rows):
    found = {}
    for key, value in rows:
        if key in found:
            raise ValueError("Duplicate entry " + key)
        found[key] = value
    return found


def block(path, const="LINES"):
    text = path.read_text(encoding="utf-8").split("const " + const + " := {")[1].split("\n}")[0]
    text = re.sub(r"^\s*#.*$", "", text, flags=re.M)
    return json.loads("{" + re.sub(r",\s*$", "", text) + "}", object_pairs_hook=unique)


def readings():
    book = block(LANGUAGE / "punjabi.gd")
    times = block(LANGUAGE / "clock_speech.gd")
    morning = (STORY / "morning_text.gd").read_text(encoding="utf-8")
    for key, role in TIMES.items():
        line = re.search(r'"' + key + r'": \["' + role + r'", ' + QUOTE, morning)[1]
        if line in book:
            raise ValueError("The clock already handles " + line)
        book[line] = times[key]
    return book


def uses(name, group, row, person):
    # Each yield is (speaker key, English reading, use).
    if group in QUESTIONS.get(name, ()):
        for _, words in PAIR.findall(row):
            yield "child", words, "Choice"
        return
    if name in ("script_text", "morning_text") and group in ("CHATS", "AFTER_GAME"):
        match = re.match(r'\s*"(\w+)":\s*\[([^\[\]]+)\]', row)
        if match:
            for words in TEXT.findall(match[2]):
                yield match[1].split("_")[0], words, "Talk"
        return
    if name == "morning_text" and group == "CALLS":
        # The first item names the speaker. Every subsequent item
        # can take a turn at the next call.
        fields = TEXT.findall(row)
        if len(fields) > 2 and fields[1] != "narrator":
            for words in fields[2:]:
                yield fields[1], words, "Talk"
        return
    if name == "facts" and group == "FACTS":
        for words in re.findall(r'"(?:what|cause|time)":\s*' + QUOTE, row):
            yield "child", words, "Report"
        return
    if name == "script_text":
        if group == "GOODBYES" and '"after":' in row:
            yield person, TEXT.findall(row)[-1], "Talk"
        if group in ("TO_HER_FACE", "BLANKETS", "HOW", "LEAVE_OUT") and row.startswith("const "):
            yield ("neighbour/reader/carter" if group == "HOW" else "child"), TEXT.findall(row)[0], (
                "Talk" if group == "HOW" else "Choice")
            return
        if group == "IN_OTHER_WORDS":
            for j, words in enumerate(TEXT.findall(row)[1:]):
                yield "child", words, "Report" if j else "Choice"
            return
        if group == "CARD":
            for words in re.findall(r'":\s*' + QUOTE, row):
                yield "child", words, "Card"
            return
    if name == "card_back" and group in ("MARKS", "ADDED"):
        for words in re.findall(r'":\s*' + QUOTE, row):
            yield ("child" if group == "ADDED" else "aunty"), words, "Pencil"
        return
    if name == "card_back" and "result.append(" in row:
        for _, words in PAIR.findall(row):
            yield "child", words, "Choice"
        return
    if name == "crossing_text" and group == "INTRODUCE":
        for words in re.findall(r'":\s*' + QUOTE, row):
            yield "leela", words, "Talk"
    if name == "which_bridge":
        if group in BRIDGE:
            for words in TEXT.findall(row):
                yield BRIDGE[group], words, "Talk"
        if "var line :=" in row:
            for who, words in zip(("devki", "bimla"), TEXT.findall(row)):
                yield who, words, "Talk"
    if name == "story" and 'line[1] = "' in row:
        yield "reader", TEXT.findall(row)[0], "Talk"
    if name == "printers" and "[[role," in row:
        for who, words in zip(("shanti", "farida"), TEXT.findall(row)):
            yield who, words, "Talk"
    for match in PAIR.finditer(row):
        who, words = match.groups()
        if who not in CAST or who == "narrator" or not re.search(r"[A-Z .?!…]", words):
            continue
        yield who, words, "Clock" if "%s" in words else "Talk"
        alt = re.match(r'\s+if [^\]]*? else ' + QUOTE, row[match.end():])
        if alt:
            yield who, alt[1], "Talk"


def catalogue():
    found = defaultdict(list)
    order = list(ORDER)
    order.extend(sorted(p.stem for p in STORY.glob("*.gd") if p.stem not in ORDER))
    for name in order:
        group = ""
        speaker = ""
        for n, row in enumerate((STORY / (name + ".gd")).read_text(encoding="utf-8").splitlines(), 1):
            if row.lstrip().startswith("#"):
                continue
            heading = re.match(r"^(?:const |(?:static )?func )(\w+)", row)
            if heading:
                group = heading[1]
            if group == "GOODBYES" and row.startswith('\t"'):
                speaker = TEXT.findall(row)[0]
            for role, key, kind in uses(name, group, row, speaker):
                label = " / ".join(CAST[r] for r in role.split("/"))
                found[key].append((name, n, group, label, kind))
    return found


def audit(book):
    for line, words in book.items():
        if len(words) != 3:
            raise ValueError("Need three readings of " + line)
        for i, word in enumerate(words):
            if not word or word.strip() != word or "  " in word or any(unicodedata.category(c).startswith("C")
                                                       and c not in "\u200c\u200d" for c in word):
                raise ValueError("Check whitespace in " + line)
            if word.count("%s") != line.count("%s"):
                raise ValueError("Time placeholder mismatch in " + line)
            # Vowel signs belong to the script too. An orphaned mark from
            # a different alphabet is hard to see in joined text.
            letters = {unicodedata.name(c, "?").split()[0] for c in word.replace("%s", "")
                       if unicodedata.category(c)[0] in ("L", "M")}
            if letters != [{"GURMUKHI"}, {"ARABIC"}, {"LATIN"}][i]:
                raise ValueError("Unexpected script " + str(letters) + " in " + word + " (" + line + ")")


def write(path, seen, book):
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        out = csv.writer(f)
        out.writerow(["Speaker", "Use", "Scene", "English", "Gurmukhi", "Shahmukhi", "Latin",
                      "Status", "Reviewer", "Suggested change", "Place and period", "Source"])
        for words, places in seen.items():
            for name, n, group, who, kind in places:
                out.writerow([who, kind, group, words, *book.get(words, ("", "", "")),
                              "UNVERIFIED" if words in book else "MISSING", "", "", "",
                              f"scripts/story/{name}.gd#{n}"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", type=Path, help="Write a UTF-8 worksheet for readers")
    parser.add_argument("--list-missing", action="store_true")
    parser.add_argument("--strict", action="store_true", help="Fail on any missing or unreferenced line")
    args = parser.parse_args()
    seen = catalogue()
    book = readings()
    audit(book)
    absent = [words for words in seen if words not in book]
    unused = [words for words in book if words not in seen]
    print(f"{len(seen) - len(absent)}/{len(seen)} distinct readings present, "
          f"{len(absent)} missing, {len(unused)} unreferenced. Native review outstanding.")
    if args.list_missing:
        for line in absent:
            print(*seen[line][0], line, sep="\t")
    for line in unused:
        print("Unreferenced", line, sep="\t")
    if args.csv:
        write(args.csv, seen, book)
    return int(args.strict and bool(absent or unused))


if __name__ == "__main__":
    sys.exit(main())
