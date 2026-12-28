"""Sets how Godot reads the props: python3 tools/props/import_settings.py, after the first --import and
before the second. Meshes get their levels of detail from lod_import.gd. Atlases are kept small in video
memory; tools/web_copy.gd makes its own choice for browsers."""
import glob
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def change(path, words):
    text = open(path).read()
    for key, value in words.items():
        text, n = re.subn(r"(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), text)
        assert n == 1, (path, key)
    open(path, "w").write(text)


for f in glob.glob(os.path.join(ROOT, "assets/meshes/props/*.glb.import")):
    change(f, {"import_script/path": '"res://assets/meshes/props/lod_import.gd"', "meshes/generate_lods": "false"})
for f in glob.glob(os.path.join(ROOT, "assets/textures/detail/props/*.webp.import")):
    normal = f.endswith("_normal.webp.import")
    plain = not normal and not f.endswith("_orm.webp.import")
    change(f, {"compress/mode": "2", "compress/high_quality": "true" if plain else "false", "compress/normal_map": "1" if normal else "0", "mipmaps/generate": "true", "detect_3d/compress_to": "0"})
