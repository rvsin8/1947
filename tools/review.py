"""Package one isolated export with its own notices and checksums.

    python3 tools/review.py /path/to/ff555e5 /path/to/review
The build folder must contain src/ from the same commit, and exports
Linux/Punjab1947.x86_64 and Windows/Punjab1947.exe. No files are uploaded.
"""
from argparse import ArgumentParser
from hashlib import file_digest
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import re

parser = ArgumentParser()
parser.add_argument("build", type=Path)
parser.add_argument("destination", type=Path)
args = parser.parse_args()
build = args.build.resolve()
dest = args.destination.resolve()
src = build / "src"
version = build.name
if not re.fullmatch("[a-f0-9]{7,40}", version):
    parser.error("Use the git commit ID as the name of the exported folder.")
dest.mkdir(parents=True, exist_ok=True)

def signature(path):
    with path.open("rb") as file:
        return file_digest(file, "sha256").hexdigest()

intro = """Punjab, 1947 · The Crossing
Private playtest / {version} / Godot 4.8
{platform} · 64 bit

Keep this copy private. Do not stream, post or redistribute it.

{launch}
If Vulkan is unavailable, run from this folder with
{executable} --rendering-method gl_compatibility

First play
Choose Begin to start in Lahore. Space skips the introduction.
The morning train jumps into a later chapter with different starting
conditions. Choosing a fresh start twice replaces your current journey.

Look for the child in green by the radio. Stand nearby, look towards
her and press E. If an action asks you to hold the key, keep it down.
People speak in captions. Settings offers English alone or paired with
Punjabi in Gurmukhi, Shahmukhi or Latin script. These are draft readings.
Pause and open Recent lines to read up to 24 lines again. Story notes
gives context before play and in the pause menu. See History.md for
sources. Places of refuge lets you visit the three sites separately.

How to play
Walk with W A S D or the arrow keys. Look with the mouse. Shift hurries.
Press C to crouch or hold Ctrl. Press E to talk, use an object or choose
a reply. Hold E to listen nearby. A person who sees you may fall quiet.
Tab opens the handkerchief. R ties or unties a knot. Space or Enter
selects menu items and turns pages. F8 toggles an extra ink outline.

On a controller, use the left and right sticks to walk and look.
Press the left stick to hurry. Use X to interact, B to crouch, Y for
the cloth, RB to tie, A to confirm and Start to pause.

Time and saving
Esc pauses play. Use Settings to adjust text, picture, view and sound.
The world changes while you play. People may leave while you explore.
The game remembers chapter starts and saves during the timed journey.
Use Continue to resume the single saved story. Time away from the game
does not count. There is no rewind. Earlier builds may share the same
local save folder, so use a separate operating system account to keep
two journeys independent.

Content
The story concerns forced migration, persecution, family separation
and death. It contains references to communal violence. You may pause
and leave at any time. The family, their words, the neighbourhood,
the train timetable and the sequence of private events are fictional.
Routes, distances and hours are compressed. See CREDITS.md for sources
of the artwork, sound, fonts, map, engine and licensing notices.

Executable SHA-256
{digest}
"""

def pack(platform, exe, launch, executable):
    binary = build / platform / exe
    archive = dest / f"Crossing-{version}-{platform}.zip"
    explanation = intro.format(version=version, platform=platform, launch=launch,
                               executable=executable, digest=signature(binary))
    root = f"Crossing-{version}/"
    with ZipFile(archive, "w", compression=ZIP_DEFLATED, compresslevel=6) as z:
        z.write(binary, root+exe)
        z.writestr(root+"Read me.txt", explanation)
        z.write(src / "assets" / "CREDITS.md",root+"CREDITS.md")
        licences = sorted((src / "assets" / "fonts").glob("*OFL*.txt"))
        licences.extend(sorted((src / "data" / "licenses").glob("*.txt")))
        if len(licences)<8:
            raise RuntimeError("Missing distribution notice")
        for path in licences:
            z.write(path,root+"Licences/"+path.name)
        history = src / "data" / "historical_notes.md"
        z.write(history,root+"History.md")
    with ZipFile(archive) as z:
        failure = z.testzip()
        if failure:
            raise RuntimeError(f"Failed CRC for {failure}")
        with z.open(root+exe) as file:
            if file_digest(file, "sha256").hexdigest()!=signature(binary):
                raise RuntimeError("Executable changed in the archive")
        if platform=="Linux" and not z.getinfo(root+exe).external_attr >> 16 & 0o111:
            raise RuntimeError("Linux executable lost permission bits")
    return f"{signature(archive)}  {archive.name}"

sums = [
    pack("Linux", "Punjab1947.x86_64",
         "Extract the entire archive. Start ./Punjab1947.x86_64 from this folder.\nIf the file has lost its execute bit, run chmod +x Punjab1947.x86_64 first.",
         "./Punjab1947.x86_64"),
    pack("Windows", "Punjab1947.exe",
         "Extract the entire archive and open Punjab1947.exe. This private\nreview build is unsigned. Windows execution needs independent testing.",
         ".\\Punjab1947.exe"),
]
out = "\n".join(sums)+"\n"
(dest / f"Crossing-{version}-SHA256.txt").write_text(out)
print(out,end="")
