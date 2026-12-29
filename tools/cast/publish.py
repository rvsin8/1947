"""Turns the painted pictures into the game's .webp files and drops the figures in place.

python3 publish.py PICTURES OUT [LIGHT]     LIGHT holds what lighten.py wrote; it goes to assets/cast/light.
"""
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
if len(sys.argv) > 3:
    (home / "light").mkdir(exist_ok=True)
    for f in sorted(Path(sys.argv[3]).glob("*.glb")):
        shutil.copy(f, home / "light" / f.name)
# The people of the family's quarter keep their .blend for work by hand. The others would add sixty megabytes to every
# clone, and assemble.py makes them again.
for f in sorted((home / "source").glob("*.blend")):
    if (figures / "source" / f.name).exists():
        shutil.copy(figures / "source" / f.name, f)
print("published", len(list((home / "textures").glob("*.webp"))), "pictures", len(list(home.glob("*.glb"))), "figures")

# Pictures are read with mipmaps, like the project's own; Godot leaves them out by default. Runs after the first import.
changed = 0
for f in sorted((home / "textures").glob("*.webp.import")):
    words = f.read_text()
    new = words.replace("mipmaps/generate=false", "mipmaps/generate=true").replace("detect_3d/compress_to=1", "detect_3d/compress_to=0")
    if f.name.startswith(("hair", "lash")):
        new = new.replace("mipmaps/preserve_alpha_test_coverage=false", "mipmaps/preserve_alpha_test_coverage=true")
    if "_skin_normal" in f.name:
        # Two channels in blocks: a quarter of the memory of a plain picture, and pores do not show it.
        new = new.replace("compress/mode=0", "compress/mode=2").replace("compress/normal_map=0", "compress/normal_map=1")
    if "_orm" in f.name:
        new = new.replace("process/size_limit=0", "process/size_limit=512")
    if new != words:
        f.write_text(new)
        changed += 1
# The compact figures have no relief, and one surface less to load is worth more to a browser than a quicker shadow.
for f in sorted((home / "light").glob("*.glb.import")):
    words = f.read_text()
    new = words.replace("meshes/ensure_tangents=true", "meshes/ensure_tangents=false").replace("meshes/create_shadow_meshes=true", "meshes/create_shadow_meshes=false")
    if new != words:
        f.write_text(new)
        changed += 1
print("import settings changed:", changed)
