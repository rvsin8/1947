"""Writes docs/cast/PROVENANCE.md: every source file that is read, with its SHA-256, and every file that is made."""
import hashlib
import subprocess
from pathlib import Path

import body
import mh
import skin  # noqa: F401  reads the masks
from people import PEOPLE

home = Path(__file__).resolve().parents[2]
for who in PEOPLE:
    mh.shape(body.BASE, PEOPLE[who])
mh.rig()
import assemble
for mix in assemble.FACES.values():
    for t in mix:
        mh.target(assemble.UNITS + t)
commit = subprocess.run(["git", "-C", str(mh.DATA), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
out = ["# The cast: where everything comes from", "",
       "Made by Claude (Anthropic) for this project on 27, 28 and 29 December 2026, with the scripts in `tools/cast/`.", "",
       "## Bought, borrowed, copied", "",
       "- **Bodies, face shapes, expression units, lash strips, skeleton and skin weights** start from MakeHuman's asset library,",
       "  <https://github.com/makehumancommunity/makehuman>, commit `%s`, released under CC0 1.0 (`LICENSE.ASSETS.md`)." % commit,
       "  The %d files that were read are listed below with their SHA-256." % len(mh.OPENED),
       "- **Nothing else is taken from anywhere.** No photograph, scan, painting, film, game or person served as a likeness or a",
       "  texture. The figures and pictures the game had before were looked at for clothing, colours and eye heights, and none of",
       "  their meshes or pictures is contained in these files.", "",
       "## Made here", "",
       "- Faces: MakeHuman's controls set by hand, person by person (`people.py`). They are nobody.",
       "- Skin, single hairs, irises, weaves, checks, prints and tied dots: drawn by code (`skin.py`, `head.py`, `fabric.py`).",
       "- Clothes: cut as flat pieces and draped with the cloth solver of Blender 5.3.1 (`tailor.py`, `wardrobe.py`). The seated",
       "  child's trousers are shaped directly on her (`cut_trousers` in `assemble.py`).",
       "- Hair, beards, pagris, shoes, stick, glasses, bangles, buttons, the small shirt: built by code (`head.py`, `assemble.py`, `moves.py`).",
       "- Movements: set key by key in `moves.py`. No motion capture and no video reference.",
       "- `assets/cast/light/*.glb`: the same people with a fifth of the triangles, five surfaces and no pores, for browsers, telephones",
       "  and crowds (`lighten.py`). What was left out is worked into the colour of the corners.",
       "- `assets/cast/source/*.blend` hold the family, the neighbour and the reader with skeleton, weights, face shapes and actions, for",
       "  editing by hand. For the others `assemble.py` writes the same file into OUT/source.", "",
       "## To make them again", "", "```", "pip install bpy==5.3.1 numpy scipy pillow cairocffi", "export MH_DATA=/path/to/makehuman/makehuman/data", "cd tools/cast",
       "python3 wardrobe.py WEAR mother father grandfather sister neighbour reader keeper lampman noor grandfather_sat sister_sat carter_sat",
       "ALL=\"%s\"" % " ".join(PEOPLE), "python3 skin.py PICTURES $ALL",
       "python3 fabric.py PICTURES && python3 -c \"import head; head.pictures('PICTURES')\"", "FIGURES=\"%s grandfather_sat sister_sat carter_sat\"" % " ".join(w for w in PEOPLE if w != "carter"),
       "python3 assemble.py WEAR PICTURES OUT $FIGURES", "python3 lighten.py OUT/source LIGHT $FIGURES",
       "python3 publish.py PICTURES OUT LIGHT   # then import in Godot, and run it once more", "```", "",
       "Whoever is not named for `wardrobe.py` wears what was draped on somebody of the same build (`FITS` in `people.py`), in other cloth and dyes.",
       "The cloth solver is not exactly repeatable between machines: folds will differ in detail.", "",
       "The seated sister’s exported tunic needed a correction at the left cuff. After publishing, run",
       "`python3 tools/seated_sleeve.py` from the project root. This rebinds nine vertices where the",
       "sleeve touched the skirt (five on the tunic of `7204fe8`). The editable Blender file retains the original fit.", "",
       "## Files made", "", "| File | SHA-256 |", "|---|---|"]
for p in sorted((home / "assets/cast").rglob("*")):
    if p.suffix in (".glb", ".blend", ".webp"):
        out.append("| `%s` | `%s` |" % (p.relative_to(home), sha(p)))
out += ["", "## MakeHuman files read", "", "| File under `makehuman/data` | SHA-256 |", "|---|---|"]
out += ["| `%s` | `%s` |" % (k, v) for k, v in sorted(mh.OPENED.items())]
(home / "docs/cast/PROVENANCE.md").write_text("\n".join(out) + "\n")
print(len(mh.OPENED), "source files")
