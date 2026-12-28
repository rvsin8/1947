"""Turns the painted pictures into the game's .webp files and drops the figures in place."""
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

pictures, figures = Path(sys.argv[1]), Path(sys.argv[2])
home = Path(__file__).resolve().parents[2] / "assets/cast"
(home / "textures").mkdir(parents=True, exist_ok=True)
for f in sorted(pictures.glob("*.png")):
    if f.stem in ("s", "t", "f"):
        continue
    im = Image.open(f)
    exact = "normal" in f.stem or f.stem in ("hair", "lash")
    im.save(home / "textures" / (f.stem + ".webp"), lossless=f.stem in ("hair", "lash"), quality=93 if exact else 88, method=5)
grain = home / "textures/grain_normal.webp"
if not grain.exists():
    sys.path.insert(0, str(Path(__file__).parent))
    from scipy.spatial import cKDTree
    from fabric import normal
    n = 256
    rng = np.random.default_rng(2)
    p = rng.random((900, 2))
    p = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    yy, xx = np.mgrid[0:n, 0:n] / n
    d = cKDTree(p).query(np.stack([xx, yy], -1).reshape(-1, 2), k=2)[0]
    h = np.clip((d[:, 1] - d[:, 0]) * 40, 0, 1).reshape(n, n)
    Image.fromarray((normal(h, 0.9) * 255).astype(np.uint8)).save(grain, quality=92)
for f in sorted(figures.glob("*.glb")):
    shutil.copy(f, home / f.name)
for f in sorted((figures / "source").glob("*.blend")):
    shutil.copy(f, home / "source" / f.name)
print("published", len(list((home / "textures").glob("*.webp"))), "pictures", len(list(home.glob("*.glb"))), "figures")

# Pictures are read with mipmaps, like the project's own; Godot leaves them out by default. Runs after the first import.
changed = 0
for f in sorted((home / "textures").glob("*.webp.import")):
    words = f.read_text()
    new = words.replace("mipmaps/generate=false", "mipmaps/generate=true").replace("detect_3d/compress_to=1", "detect_3d/compress_to=0")
    if f.name.startswith(("hair", "lash")):
        new = new.replace("mipmaps/preserve_alpha_test_coverage=false", "mipmaps/preserve_alpha_test_coverage=true")
    if "_orm" in f.name:
        new = new.replace("process/size_limit=0", "process/size_limit=512")
    if new != words:
        f.write_text(new)
        changed += 1
print("import settings changed:", changed)
