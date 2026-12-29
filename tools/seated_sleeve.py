"""Bind just the seated child's offered hand. Run from the repo root.

The forearms are very close together at rest. Isolate one by connectivity,
then follow the fabric up the sleeve from its actual cuff. Only the spare
B and A vertex channels change. The sleeping hand, feet, rest positions,
triangles, UVs, skin tone and ambient occlusion are preserved.
"""
from pathlib import Path

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

from child_sleeves import smooth, surfaces


def weights(pos, tri, kind):
    edges = np.vstack([tri[:, [i,(i+1)%3]] for i in range(3)])
    if kind == "skin":
        nodes, dup = np.unique(pos.round(5), axis=0, return_inverse=True)
        edges = dup.reshape(-1)[edges]
        graph = csr_matrix((np.ones(len(edges)),edges.T),shape=(len(nodes),)*2)
        _, labels = connected_components(graph,directed=False)
        groups = labels[dup.reshape(-1)]
        chosen = groups[np.argmin(np.linalg.norm(pos-[-0.16,0.225,0.083],axis=1))]
        still = groups != chosen
        # A few triangles beside the tip of the little finger.
        still[np.linalg.norm(pos-[-0.047,0.075,0.224],axis=1) < 0.004] = False
        assert 1700 < sum(~still) < 1800
        assert max(pos[~still,0]) < 0.02 and min(pos[~still,1]) > 0.065
        lower = smooth((0.253-pos[:,1])/0.052)
    else:
        edges, count = np.unique(np.sort(edges,axis=1), axis=0, return_counts=True)
        rim = np.unique(edges[count==1])
        cuff = rim[(pos[rim,1] > 0.115) & (pos[rim,1] < 0.24) & (pos[rim,0] < 0)]
        assert len(cuff) == 14
        lengths = np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)
        graph = csr_matrix((lengths,edges.T), shape=(len(pos),)*2)
        d = dijkstra(graph,directed=False,indices=cuff,min_only=True)
        outer = smooth((-pos[:,0]-0.068)/0.058)
        still = smooth((d-0.135)/(0.055+0.134*outer))
        lower = smooth((0.133-d)/0.095)
        assert np.all(still[pos[:,1] < 0.095] == 1)
        assert np.all(still[pos[:,0] > 0] == 1)
    result = np.column_stack((np.rint(255*still), np.rint(127*lower)))
    result[still==1] = 255
    return result.astype(np.uint8)


def bind(data):
    for kind, col, pos, tri in surfaces(data):
        if kind in ("skin","dots"):
            col[:,2:] = weights(pos,tri,kind)
            print(kind,sum(col[:,2]!=255),"vertices bound to the offered hand")
    return data


if __name__ == "__main__":
    path = Path("assets/meshes/girl.glb")
    before = path.read_bytes()
    after = bind(bytearray(before))
    if after != before:
        path.write_bytes(after)
