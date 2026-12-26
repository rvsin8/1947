"""Run the landmark SceneTree scripts in isolated Godot processes after import."""

import argparse
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
CHECKS = (
    "landmark_geography",
    "dera_study",
    "badshahi_study",
    "durgiana_study",
    "landmark_review",
    "landmark_cover",
    "landmark_encounters",
    "lahore_walk",
    "landmark_rail",
    "landmark_touch",
    "landmark_touch narrow",
    "landmark_lighting",
    "landmark_metrics",
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Godot 4.8 executable")
    parser.add_argument("--project", type=Path, default=ROOT,
                        help="Imported project or reduced build/web_copy")
    args = parser.parse_args()
    project = args.project.resolve()
    if not (project / "project.godot").is_file():
        parser.error(f"No project.godot in {project}")
    base = [args.godot, "--headless", "--path", str(project),
            "--rendering-method", "gl_compatibility", "--fixed-fps", "60"]
    failures = []
    for check in CHECKS:
        script, *options = check.split()
        command = base + ["--script", str(ROOT / "tests" / f"{script}.gd")]
        if options:
            command += ["--", *options]
        print(f"\nRunning {check}", flush=True)
        try:
            result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True, errors="replace", timeout=300)
        except subprocess.TimeoutExpired:
            print(f"Timed out after five minutes running {check}", file=sys.stderr)
            failures.append(check)
            continue
        except OSError as error:
            parser.error(str(error))
        print(result.stdout, end="")
        # Godot can exit normally even after a script error.
        if result.returncode or "ERROR:" in result.stdout:
            failures.append(check)
    print(f"Passed {len(CHECKS) - len(failures)} of {len(CHECKS)} landmark checks.")
    if failures:
        print("Failed " + ", ".join(failures), file=sys.stderr)
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
