"""Bind the seated sister's offered hand on both models.

Run from the repository root with NumPy and SciPy. Keep the original geometry,
texture coordinates, tone and occlusion. On the lightweight figure blue and alpha
store the weights for the sleeve and the wrist. On the skinned figure correct
the weights where the cuff rested against the skirt during fitting.
"""
from pathlib import Path

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

from child_sleeves import read_arrays, smooth, surfaces


def rig(data):
    bound = {}
    for material, colour, v, triangles in surfaces(data):
        if material not in ("skin", "dots"):
            continue
        edges = np.vstack([triangles[:, [i, (i + 1) % 3]] for i in range(3)])
        ends, count = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True)
        if material == "skin":
            # The fingertips almost meet. Follow the mesh over its UV seams,
            # starting inside the cuff, to leave the other hand untouched.
            unique, source = np.unique(v.round(5), axis=0, return_inverse=True)
            source = source.reshape(-1)
            graph = csr_matrix((np.ones(len(ends)), source[ends].T), shape=(len(unique),) * 2)
            _, parts = connected_components(graph, directed=False)
            arm = parts[source[np.argmin(np.linalg.norm(v - [.14, .21, .12], axis=1))]]
            move = parts[source] == arm
            assert 1700 < move.sum() < 1800 and v[move, 1].min() > .09
            bend = smooth((.102 - v[:, 0]) / .044)
        else:
            # Follow the cloth from the cuff towards the shoulder, with more
            # movement along the outer seam. Keep the front of the dress still.
            rim = np.unique(ends[count == 1])
            cuff = rim[(v[rim, 0] > .03) & (v[rim, 1] > .15) & (v[rim, 1] < .21)]
            assert len(cuff) == 14
            lengths = np.linalg.norm(v[ends[:, 0]] - v[ends[:, 1]], axis=1)
            graph = csr_matrix((lengths, ends.T), shape=(len(v),) * 2)
            d = dijkstra(graph, directed=False, indices=cuff, min_only=True)
            outer = smooth((v[:, 0] - .084) / .09)
            move = 1. - smooth((d - .165) / (.063 + .154 * outer))
            bend = 1. - smooth((d - .04) / .115)
            assert not move[v[:, 1] < .14].any()
        out = np.rint(255 * (1. - np.column_stack((move, bend)))).astype(np.uint8)
        out[move == 0] = 255
        colour[:, 2:] = out
        bound[material] = int((out[:, 0] < 255).sum())
    assert set(bound) == {"skin", "dots"}
    print("Bound vertices", bound)
    return data


def mend(data):
    info, array = read_arrays(data)
    names = [info["nodes"][j]["name"] for j in info["skins"][0]["joints"]]
    arm = np.array([name in ("upperarm.L", "forearm.L", "twist.L") for name in names])
    shirt, = (p for m in info["meshes"] for p in m["primitives"]
              if info["materials"][p["material"]]["name"] == "dots.tunic")
    attrs = shirt["attributes"]
    v, joints, weights = (array(attrs[k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
    triangles = array(shirt["indices"]).reshape(-1, 3)
    # Weld the UV seam, then follow the cloth below the armpit. The cuff and
    # skirt meet in space but have no shared edge down here.
    _, ids = np.unique(v.round(6), axis=0, return_inverse=True)
    ids = ids.reshape(-1)
    faces = ids[triangles[(v[triangles, 1] < .224).all(axis=1)]]
    edges = (faces.ravel(), np.roll(faces, -1, axis=1).ravel())
    graph = csr_matrix((np.ones(faces.size), edges), shape=(len(v),) * 2)
    _, parts = connected_components(graph, directed=False)
    groups = parts[ids]
    moves = (arm[joints] * weights).sum(axis=1) > .5
    count = 0
    for group in np.flatnonzero(np.bincount(groups) > 100):
        panel = groups == group
        wrong = moves != (moves[panel].mean() > .5)
        good = np.flatnonzero(panel & ~wrong)
        for i in np.flatnonzero(panel & wrong):
            j = good[np.argmin(np.linalg.norm(v[good] - v[i], axis=1))]
            assert np.linalg.norm(v[i] - v[j]) < .035
            joints[i], weights[i] = joints[j], weights[j]
            count += 1
    # Five on the tunic of 7204fe8, nine on the one that was draped again after it, none once this has run.
    assert count in (0, 5, 9)
    print("Rebound tunic vertices", count)
    return data


if __name__ == "__main__":
    for path, apply in ((Path("assets/meshes/girl.glb"), rig),
                        (Path("assets/cast/sister_sat.glb"), mend)):
        previous = path.read_bytes()
        new = apply(bytearray(previous))
        if previous != new:
            path.write_bytes(new)
