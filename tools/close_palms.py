"""Close small gaps exposed when the lightweight hands leave the folded pose.

Run after assigning sleeve weights. Only the index buffer of the skin grows.
Use existing vertices, normals and UVs. The garment meshes stay untouched.
"""
import json
import struct
from pathlib import Path

import numpy as np

from child_sleeves import read_arrays


def loops(border):
    # A pair of cuts can meet at a point. Split the walk there instead of
    # letting a new triangle bridge from one finger to its neighbour.
    outgoing = {}
    for a, b in border:
        outgoing.setdefault(a, []).append(b)
    while outgoing:
        path = [next(iter(outgoing))]
        while path[-1] in outgoing:
            at = path[-1]
            to = outgoing[at].pop()
            if not outgoing[at]:
                del outgoing[at]
            if to in path:
                begin = path.index(to)
                yield path[begin:]
                path = path[:begin]
            if not path:
                break
            path.append(to)
        assert not path


def patch(rim, pos, normals, edges):
    # Cut off one triangle at a time. Prefer short diagonals and triangles
    # facing in the direction of the original surface. The rim runs in the
    # opposite direction to the neighbouring triangles.
    rim = rim[::-1]
    while len(rim) > 3:
        middle = np.array(rim)
        a, b = np.roll(middle, 1), np.roll(middle, -1)
        area = np.cross(pos[middle] - pos[a], pos[b] - pos[a])
        length = np.linalg.norm(area, axis=1)
        unit = area / np.maximum(length[:, None], 1e-12)
        direction = (normals[a] + normals[middle] + normals[b]) / 3.
        facing = np.sum(direction * unit, axis=1)
        distance = np.linalg.norm(pos[a] - pos[b], axis=1)
        score = distance * (1. + 4. * (1. - facing))
        for i in np.argsort(score, kind="stable"):
            edge = tuple(sorted((a[i], b[i])))
            if edge not in edges:
                edges.add(edge)
                yield a[i], rim.pop(i), b[i]
                break
        else:
            raise ValueError("no free diagonal on the hand")
    yield tuple(rim)


def repair(data):
    info, array = read_arrays(data)
    skin, = (p for p in info["meshes"][0]["primitives"]
             if info["materials"][p["material"]]["name"] == "skin")
    pos, normals, colour = (array(skin["attributes"][k]) for k in ("POSITION", "NORMAL", "COLOR_0"))
    index = array(skin["indices"])
    faces = index.reshape(-1, 3)
    faces = faces[(colour[faces, 2] == 0).all(axis=1)]
    # Keep both sides of UV seams in the original. Join only for the walk.
    _, shared, ids = np.unique(pos.round(5), axis=0, return_inverse=True, return_index=True)
    faces = ids.reshape(-1)[faces]
    directed = np.vstack([faces[:, [i, (i + 1) % 3]] for i in range(3)])
    pairs, first, count = np.unique(np.sort(directed, axis=1), axis=0, return_index=True, return_counts=True)
    assert (count <= 2).all()
    edges = set(map(tuple, pairs))
    points, directions = pos[shared], normals[shared]
    triangles = []
    for rim in loops(directed[first[count == 1]]):
        triangles.extend(patch(rim, points, directions, edges))
    if not triangles:
        return data
    add = shared[np.array(triangles)].astype(index.dtype)
    assert np.max(add) < len(pos)
    print(len(triangles), "triangles on the hands")
    return append_indices(data, info, skin["indices"], add)


def append_indices(data, info, accessor, extra):
    entry = info["accessors"][accessor]
    view = info["bufferViews"][entry["bufferView"]]
    assert view["byteLength"] == entry["count"] * extra.itemsize
    size = struct.unpack_from("<I", data, 12)[0]
    body = data[28 + size:]
    old = view["byteLength"]
    view["byteLength"] += extra.nbytes
    entry["count"] += extra.size
    end = view["byteOffset"] + old
    more = extra.tobytes() + bytes(-view["byteLength"] % 4)
    pad = -old % 4
    delta = len(more) - pad
    for following in info["bufferViews"]:
        if following.get("byteOffset", 0) >= end:
            following["byteOffset"] += delta
    info["buffers"][0]["byteLength"] += delta
    body = body[:end] + more + body[end + pad:]
    header = json.dumps(info, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    total = 28 + len(header) + len(body)
    return (struct.pack("<4sIII4s", b"glTF", 2, total, len(header), b"JSON") + header
            + struct.pack("<I4s", len(body), b"BIN\0") + body)


if __name__ == "__main__":
    for name in ("father", "mother", "girl"):
        path = Path("assets/meshes", name + ".glb")
        before = path.read_bytes()
        after = repair(before)
        assert repair(after) == after
        if after != before:
            path.write_bytes(after)
