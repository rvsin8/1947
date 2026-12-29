"""Assign the girl_up mesh's two crossed hands and sleeves to separate arms.

Run from the repository root with NumPy and SciPy. The original vertex
positions, faces, UVs, tone and occlusion remain unchanged. Blue is the
amount of cloth that stays still. Alpha selects the arm (high bit) and
the weight of the forearm around its elbow (low seven bits).
"""
import json
import struct
from pathlib import Path

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra
from scipy.spatial import cKDTree


def smooth(x):
    u = np.clip(x, 0., 1.)
    return u * u * (3. - 2. * u)


def weights(pos, tri, fabric):
    edges = np.vstack([tri[:, [i, (i + 1) % 3]] for i in range(3)])
    ends, count = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True)
    edges = ends.astype(int)
    if fabric == "skin":
        # The fingertips lie on opposite sides of the body at rest.
        # Assign each hand by its continuous connection to the forearm.
        v, duplicate = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
        edges = duplicate.reshape(-1)[edges]
        graph = csr_matrix((np.ones(len(edges)), edges.T), shape=(len(v),)*2)
        _, connected = connected_components(graph, directed=False)
        groups = connected[duplicate.reshape(-1)]
        left = groups[np.argmin(np.linalg.norm(pos - [-.09,.7,.09], axis=1))]
        right = groups[np.argmin(np.linalg.norm(pos - [.09,.7,.09], axis=1))]
        hands = (pos[:, 1] > .46) & (pos[:, 1] < .78)
        assert left != right and np.sum(groups == left) > 1600
        assert np.sum(groups == right) > 1400
        # A few tiny disconnected triangles on the backs of the fingers.
        known = (groups == left) | (groups == right)
        other = hands & ~known
        _, nearest = cKDTree(pos[known]).query(pos[other])
        groups[other] = groups[known][nearest]
        arm = groups == right
        still = ~hands
        lower = smooth((.753 - pos[:, 1])/.086)
    else:
        # The only openings between .57 and .75 m are the two cuffs.
        rim = np.unique(ends[count == 1])
        cuffs = rim[(pos[rim, 1] > .57) & (pos[rim, 1] < .75)]
        graph = csr_matrix((np.ones(len(ends)), ends.T), shape=(len(pos),)*2)
        edge = graph[cuffs, :][:, cuffs]
        n, sides = connected_components(edge, directed=False)
        assert n == 2 and len(cuffs) == 28
        edges = ends.astype(int)
        lengths = np.linalg.norm(pos[edges[:, 0]] - pos[edges[:, 1]], axis=1)
        graph = csr_matrix((lengths, edges.T), shape=(len(pos),)*2)
        a, b = [cuffs[sides == j] for j in (0, 1)]
        if pos[a, 0].mean() > 0:
            a, b = b, a
        distances = np.stack([dijkstra(graph, directed=False, indices=f, min_only=True)
                              for f in (a, b)])
        arm = np.argmin(distances, axis=0)
        d = distances.min(axis=0)
        outer = smooth((abs(pos[:, 0]) - .066)/.046)
        still = smooth((d - .19)/(.055 + .123*outer))
        lower = smooth((.765 - pos[:, 1])/.091) * smooth((.242 - d)/.09)
        assert np.all(still[pos[:, 1] < .55] == 1.)
        assert np.all(still[pos[:, 1] > .952] == 1.)
    side = 128 * arm.astype(int)
    result = np.column_stack((np.rint(255*still), side + np.rint(127*lower)))
    result[still == 1.] = 255
    return result.astype(np.uint8)


def read_arrays(data):
    """Read a binary glTF header with a writable view of each accessor."""
    size = struct.unpack_from("<I", data, 12)[0]
    info = json.loads(data[20:20 + size].decode())
    buf = memoryview(data)[size + 28:]

    def array(index):
        entry = info["accessors"][index]
        view = info["bufferViews"][entry["bufferView"]]
        width = {"VEC2": 2, "VEC3": 3, "VEC4": 4, "SCALAR": 1}[entry["type"]]
        dtype = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[entry["componentType"]])
        return np.ndarray((entry["count"], width), dtype=dtype,
                          buffer=buf, offset=view.get("byteOffset", 0) + entry.get("byteOffset", 0),
                          strides=(view.get("byteStride", dtype.itemsize * width), dtype.itemsize))

    return info, array


def surfaces(data):
    """Yield writable arrays for the materials of a single figure."""
    info, array = read_arrays(data)
    for p in info["meshes"][0]["primitives"]:
        fabric = info["materials"][p["material"]]["name"]
        attr = p["attributes"]
        colour = array(attr["COLOR_0"])
        assert colour.dtype == np.uint8
        yield fabric, colour, array(attr["POSITION"]), array(p["indices"]).reshape(-1, 3)


def rig(data):
    for fabric, colour, pos, tri in surfaces(data):
        if fabric not in ("skin", "dots"):
            continue
        colour[:, 2:] = weights(pos, tri, fabric)
        print(fabric, np.sum(colour[:, 2] != 255), "vertices bound to the arms")
    return data


if __name__ == "__main__":
    path = Path("assets/meshes/girl_up.glb")
    old = path.read_bytes()
    new = rig(bytearray(old))
    if new != old:
        path.write_bytes(new)
