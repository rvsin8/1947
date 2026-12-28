"""Fit the newspaper reader's sleeves to his arms. Run from the repo root.

The kurta is a single continuous surface. A straight-line distance would
pull the shirt front with the cuffs. Find the distance along the material
from each cuff instead. The unused blue vertex channel stores the weight
to keep still. The alpha channel follows the forearm's rotation around
the elbow. Red and green are the original tone and occlusion.

No remeshing or changes to the silhouette at rest. Requires numpy and scipy.
"""
import json
import struct
from pathlib import Path

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra


def sleeve_weights(pos, tri):
    v, back = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
    back = back.reshape(-1)
    source = np.where((v[:, 2] > .225) & (v[:, 1] > 1.) & (abs(v[:, 0]) > .155))[0]
    e = np.concatenate([tri[:, [i, (i + 1) % 3]] for i in range(3)])
    e = np.unique(np.sort(back[e], axis=1), axis=0)
    lengths = np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1)
    edges = csr_matrix((lengths, e.T), shape=(len(v),) * 2)
    d = dijkstra(edges, directed=False, indices=source, min_only=True)[back]
    t = np.clip((d - .242) / .185, 0, 1)
    # At the inner seam the sleeve meets the torso sooner.
    w = np.clip((np.abs(pos[:, 0]) - .123) / .062, 0., 1.)
    still = 1. - (1. - t * t * (3 - 2 * t)) * (w * w * (3 - 2 * w))
    assert np.all(still[pos[:, 1] < .95] == 1)
    assert np.all(still[pos[:, 1] > 1.417] == 1)
    # Lift the front fold of the sleeve along with the wrist. The
    # underside immediately above the elbow belongs to the upper arm.
    hinge = np.where(pos[:, 0] < 0, .106, .12)
    plane = pos[:, 2] - hinge - .71 * (pos[:, 1] - 1.119)
    turn = np.clip((plane + .044) / .121, 0., 1.)
    turn *= np.clip((.222 - d) / .082, 0., 1.)
    lower = turn * turn * (3 - 2 * turn)
    return np.rint(255 * np.column_stack((still, 1 - lower))).astype(np.uint8)


def rig(data):
    size = struct.unpack_from("<I", data, 12)[0]
    info = json.loads(data[20:20 + size].decode())
    buf = memoryview(data)[size + 28:]

    def array(index):
        entry = info["accessors"][index]
        view = info["bufferViews"][entry["bufferView"]]
        width = {"VEC3": 3, "VEC4": 4, "SCALAR": 1}[entry["type"]]
        dtype = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[entry["componentType"]])
        return np.ndarray((entry["count"], width), dtype=dtype,
                          buffer=buf, offset=view.get("byteOffset", 0) + entry.get("byteOffset", 0),
                          strides=(view.get("byteStride", dtype.itemsize * width), dtype.itemsize))

    for p in info["meshes"][0]["primitives"]:
        attr = p["attributes"]
        if info["materials"][p["material"]]["name"] != "cotton":
            continue
        pos = array(attr["POSITION"])
        if len(pos) != 5988:
            continue
        tri = array(p["indices"]).reshape(-1, 3)
        colour = array(attr["COLOR_0"])
        assert colour.dtype == np.uint8
        colour[:, 2:4] = sleeve_weights(pos, tri)
        print("Sleeve vertices", np.sum(colour[:, 2] != 255))
        return data
    raise ValueError("Expected the original reader's kurta")


if __name__ == "__main__":
    path = Path("assets/meshes/reader.glb")
    old = path.read_bytes()
    new = rig(bytearray(old))
    if new != old:
        path.write_bytes(new)
