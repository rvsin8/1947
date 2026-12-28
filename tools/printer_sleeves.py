"""Bind the working hand of the two women at the printing bench.

Run from the project root with NumPy and SciPy. The taller figure also
plays Bimla. Her free arm takes the weight of a parcel when she reaches
for the shawl. Only blue and alpha, the two unused vertex channels, are
written. Both base figures keep their original pose elsewhere.
"""
from pathlib import Path

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

from child_sleeves import smooth, surfaces


def bind(figure, material, pos, tri):
    v, ix = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
    ix = ix.reshape(-1)
    edges = np.vstack([tri[:, [i, (i + 1) % 3]] for i in range(3)])
    ends, count = np.unique(np.sort(ix[edges], axis=1), axis=0, return_counts=True)
    length = np.linalg.norm(v[ends[:, 0]] - v[ends[:, 1]], axis=1)
    graph = csr_matrix((length, ends.T), shape=(len(v),)*2)
    if material in ("skin", "glass"):
        # The hands cross. Follow the surface from the crook of the
        # elbow or the higher set of bracelets to avoid the lower hand.
        _, part = connected_components(graph, directed=False)
        if material == "glass":
            move = v[:, 1] > 1.025
            assert np.sum(move) == 232
        else:
            elbow = [-.195, 1.056, .092] if figure == "mother" else [-.216, .985, .132]
            move = part == part[np.argmin(np.linalg.norm(v - elbow, axis=1))]
            assert np.all(v[move, 1] > .93) and 1650 <= np.sum(move) <= 1800
        forearm = np.ones(len(v))
    else:
        rim = np.unique(ends[count == 1])
        cuffs = rim[(v[rim, 1] > .79) & (v[rim, 1] < 1.11)]
        n, group = connected_components(graph[cuffs, :][:, cuffs], directed=False)
        assert n == 2 and len(cuffs) == 32
        hand = group[np.argmin(v[cuffs, 0])]
        edge = cuffs[group == hand]
        d = dijkstra(graph, indices=edge, directed=False, min_only=True)
        # A larger region on the outside of the shoulder moves with
        # the arm. Stop at the armhole on the inside.
        outer = smooth((-v[:, 0] - .10)/.115)
        move = 1. - smooth((d - .158)/(.063 + .19 * outer))
        forearm = 1. - smooth((d - .012)/.095)
        assert np.max(move[v[:, 1] < .74]) == 0.
    if figure == "mother":
        # Pack the second sleeve in the high bit, as on the child.
        # Select the complete forearm by connectivity. The fingers
        # reach a long way past the midline in the original pose.
        if material == "glass":
            second = ~move
            arm = np.ones(len(v))
        elif material == "skin":
            point = np.argmin(np.linalg.norm(v - [.128, 1.035, .102], axis=1))
            second = part == part[point]
            assert len(v[second]) == 1819 and np.all(v[second, 1] > .895)
            arm = np.ones(len(v))
        else:
            other = cuffs[group != hand]
            d = dijkstra(graph, indices=other, directed=False, min_only=True)
            outer = smooth((v[:, 0] - .102) / .113)
            second = 1. - smooth((d - .169)/(.083 + .198 * outer))
            arm = 1. - smooth((d - .021)/.078)
            assert np.max(second[v[:, 1] < .73]) == 0.
        take = second > move
        move = np.maximum(move, second)
        forearm = (128 * take + np.rint(127 * np.where(take, arm, forearm))) / 255.
    channels = np.rint(255 * np.column_stack((1. - move, 1. - forearm))).astype(np.uint8)
    channels[move == 0.] = 255
    return channels[ix]


def rig(figure):
    path = Path("assets/meshes", figure + ".glb")
    old = path.read_bytes()
    data = bytearray(old)
    for material, colour, pos, tri in surfaces(data):
        if material in ("skin", "glass", "sprig") or (material == "cotton" and pos[:, 1].max() > 1.):
            colour[:, 2:] = bind(figure, material, pos, tri)
            print(figure, material, np.sum(colour[:, 2] != 255), "vertices on the working arm")
    if data != old:
        path.write_bytes(data)


if __name__ == "__main__":
    for name in ["mother", "aunt"]:
        rig(name)
