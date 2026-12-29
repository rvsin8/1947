"""Exercise an exported game using the editor binary and external test scripts.

The editor mounts the embedded pack during the run. It cannot see the project
source or import cache as res://. --sample saves genuine player views using
force_draw while leaving simulation and input at sixty ticks per second.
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
parser.add_argument("--sample", type=Path)
parser.add_argument("--resolution", default="1280x720")
parser.add_argument("--renderer", help="Use gl_compatibility when testing the Web pack, including headless")
args = parser.parse_args()
with TemporaryDirectory(prefix="crossing-pack-") as directory:
    tmp = Path(directory)
    options = ["godot", "--main-pack", str(args.pack.resolve()), "--fixed-fps", "60", "--audio-driver", "Dummy"]
    env = os.environ.copy()
    env["XDG_DATA_HOME"] = str(tmp / "saves")
    if args.sample:
        args.sample.mkdir(exist_ok=True, parents=True)
        env["CROSSING_VIEWS"] = str(args.sample.resolve())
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
    options += ["--script", str(tmp / "run_tests.gd"), "--", *args.groups]
    raise SystemExit(subprocess.call(options, cwd=tmp, env=env))
