"""Exercise an exported game using the editor binary and external test scripts.

The editor mounts the embedded pack during the run. It cannot see the project
source or import cache as res://. --sample saves genuine player views using
force_draw while leaving simulation and input at sixty ticks per second.
Use --chapters instead for a complete July traversal with labelled PNGs.
The runner fails if it did not see and capture all thirteen chapters.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
import argparse
import os
import subprocess

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("pack", type=Path)
parser.add_argument("groups", nargs="+")
mode = parser.add_mutually_exclusive_group()
mode.add_argument("--sample", type=Path)
mode.add_argument("--chapters", type=Path, help="capture every chapter of the july group")
parser.add_argument("--resolution", default="1280x720")
parser.add_argument("--renderer", help="Use gl_compatibility when testing the Web pack, including headless")
args = parser.parse_args()
if args.chapters and args.groups != ["july"]:
    parser.error("--chapters needs exactly the july group")
with TemporaryDirectory(prefix="crossing-pack-") as directory:
    tmp = Path(directory)
    options = ["godot", "--main-pack", str(args.pack.resolve()), "--fixed-fps", "60", "--audio-driver", "Dummy"]
    env = os.environ.copy()
    env["XDG_DATA_HOME"] = str(tmp / "saves")
    captures = args.chapters or args.sample
    if captures:
        captures.mkdir(exist_ok=True, parents=True)
        if args.chapters and any(captures.glob("*.png")):
            parser.error("Use a fresh directory for chapter captures")
        env["CAPTURE_DIR" if args.chapters else "CROSSING_VIEWS"] = str(captures.resolve())
        options += ["--disable-render-loop", "--resolution", args.resolution, "--rendering-method", args.renderer or "gl_compatibility"]
    else:
        options += ["--headless"]
        if args.renderer:
            options += ["--rendering-method", args.renderer]
    for source in ROOT.joinpath("tests").glob("*.gd"):
        text = source.read_text().replace("res://tests/", tmp.as_posix()+"/")
        if args.sample and source.name == "robot.gd":
            text = text.replace("_steps += 1", "_steps += 1\n\t_record()")
            text += ROOT.joinpath("tools", "sample.inc").read_text()
        (tmp / source.name).write_text(text)
    runner = "campaign_camera.gd" if args.chapters else "run_tests.gd"
    options += ["--script", str(tmp / runner), "--", *args.groups]
    raise SystemExit(subprocess.call(options, cwd=tmp, env=env))
