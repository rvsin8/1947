"""Separate Father's crossed arms on the lightweight figure.

Use NumPy and SciPy from the project root. Preserve the geometry, tone and
occlusion, packing the same two weights and side bit as child_sleeves.py.
"""
from pathlib import Path

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

from child_sleeves import smooth, surfaces


def bind(material, pos, tri):
    v, ids = np.unique(pos.round(5), axis=0, return_inverse=True)
    ids = ids.reshape(-1)
    edges = np.vstack([tri[:, [i, (i + 1) % 3]] for i in range(3)])
    ends, count = np.unique(np.sort(ids[edges], axis=1), axis=0, return_counts=True)
    lengths = np.linalg.norm(v[ends[:, 0]] - v[ends[:, 1]], axis=1)
    graph = csr_matrix((lengths, ends.T), shape=(len(v),) * 2)
    if material == "skin":
        # Only the two forearms reach more than 36 cm across the body.
        # The fingers that reach furthest right start at the left cuff.
        _, parts = connected_components(graph, directed=False)
        arms = [parts == i for i in np.unique(parts) if np.ptp(v[parts == i, 0]) > .36]
        assert len(arms) == 2
        arms.sort(key=lambda on: -v[on, 0].max())
        side = arms[1]
        move = arms[0] | arms[1]
        assert np.sum(move[ids]) == 4056 and not np.any(arms[0] & arms[1])
        bend = np.ones(len(v))
    else:
        # Each cuff has eighteen open edges. The neck, placket and hem
        # are different lengths. Distance *along* the shirt separates
        # the arm from the chest even at the crease of the armpit.
        border = ends[count == 1]
        rim = np.unique(border)
        seam = csr_matrix((np.ones(len(border)), border.T), shape=graph.shape)
        _, parts = connected_components(seam[rim, :][:, rim], directed=False)
        cuffs = [rim[parts == i] for i, n in enumerate(np.bincount(parts)) if n == 18]
        assert len(cuffs) == 2
        cuffs.sort(key=lambda loop: v[loop, 0].mean())
        distances = np.array([dijkstra(graph, directed=False, indices=loop, min_only=True)
                              for loop in cuffs])
        side = distances.argmin(axis=0)
        d = distances.min(axis=0)
        outside = smooth((abs(v[:, 0]) - .108) / .117)
        move = 1. - smooth((d - .271) / (.083 + .16 * outside))
        bend = 1. - smooth((d - .075) / .186)
        assert not move[v[:, 1] < .94].any()
    result = np.column_stack((np.rint(255 * (1. - move)), 128 * side.astype(int) + np.rint(127 * bend)))
    result[move == 0] = 255
    return result.astype(np.uint8)[ids]


def rig(data):
    bound = {}
    for material, colour, pos, tri in surfaces(data):
        # The tail of the turban also uses cotton.
        if material == "skin" or (material == "cotton" and pos[:, 1].min() < 1.):
            colour[:, 2:] = bind(material, pos, tri)
            bound[material] = int((colour[:, 2] < 255).sum())
    assert set(bound) == {"skin", "cotton"}
    print("Bound vertices", bound)
    return data


if __name__ == "__main__":
    path = Path("assets/meshes/father.glb")
    old = path.read_bytes()
    new = rig(bytearray(old))
    if new != old:
        path.write_bytes(new)
