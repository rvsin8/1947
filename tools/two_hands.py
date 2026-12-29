"""Build the two small hands in assets/meshes/at_night.glb with Python 3 and NumPy.

Original subdivision cages, measured in mm from the long finger knuckle.
In the local frame fingers extend along X, the thumb lies on the -Z side.
Dorsal is up on the little girl's right hand, down on Kiran's left.
Both cages include the closed pose so the webs and the heels of the thumbs
change shape when the hands tighten. No imported geometry or rig.
"""
from collections import defaultdict
import json
from pathlib import Path
import struct

import numpy as np

OUTPUT = Path(__file__).resolve().parents[1] / "assets/meshes/at_night.glb"


def unit(v):
    lengths = np.linalg.norm(v, axis=-1, keepdims=True)
    assert np.all(lengths > 1e-12)
    return v / lengths


def divide(points, faces):
    """One Catmull-Clark step. The four edges round every web must agree."""
    edges = defaultdict(list)
    fans = defaultdict(list)
    for i, face in enumerate(faces):
        for a, b in zip(face, face[1:] + face[:1]):
            edges[min(a,b), max(a,b)].append(i)
            fans[a].append((i, b))
    assert len(points) + len(faces) - len(edges) == 2
    assert all(len(f) == 2 for f in edges.values())
    points = np.array(points)
    centres = np.array([np.mean(points[f], axis=0) for f in faces])
    end = len(points) + len(centres)
    nodes, halves = [], {}
    neighbours = defaultdict(list)
    for (a, b), (f, g) in edges.items():
        halves[a,b] = halves[b,a] = end + len(nodes)
        nodes.append((points[a] + points[b] + centres[f] + centres[g]) * 0.25)
        neighbours[a].append(b)
        neighbours[b].append(a)
    smooth = np.zeros_like(points)
    after = []
    for i in range(len(points)):
        n = len(fans[i])
        around = centres[[j for j, _ in fans[i]]].mean(axis=0)
        ring = points[neighbours[i]].mean(axis=0)
        smooth[i] = ((n-2)*points[i] + around + ring) / n
    for j, face in enumerate(faces):
        for i, a in enumerate(face):
            after.append([a, halves[a,face[(i+1) % len(face)]], len(points)+j, halves[a,face[i-1]]])
    return np.vstack([smooth, centres, nodes]), after


class Hand:
    def __init__(self, small):
        self.small = small
        self.sign = -1 if small else 1
        self.faces = []
        self.points = []
        self.palm()

    def point(self, open_at, shut_at, shade=1, flush=0, across=0.5, along=0, back=0):
        self.points.append([*open_at, *shut_at, shade, flush, back, across, along])
        return len(self.points)-1

    def join(self, a, b, omit=()):
        assert len(a) == len(b)
        for i in range(len(a)):
            if i not in omit:
                j = (i+1) % len(a)
                self.faces.append([a[i], a[j], b[j], b[i]])

    def palm(self):
        rings = []
        # Wrist through heel, thumb joint, knuckles and webbing.
        for j, (x, width, r) in enumerate([
            (-104,22,18), (-82,22,16), (-67,23,15), (-51,27,16),
            (-33,30,14), (-18,32,12), (-4,32,11.1), (11,31,9.7)
        ]):
            side = []
            for i in range(20):
                col = min(i, 18-i) if i != 19 else 0
                u = col*0.25 - 1
                z = width*u
                y_sign = 0 if i in (9,19) else 1 if i < 9 else -1
                k = max((j-4)/3, 0)
                first = (j in (2,3,4) and i in (0,18,19))
                y = y_sign*r*(1-(0.47 if first else 0.37)*u*u)
                if j == 7 and col%2 == 0:
                    y *= 0.63
                y += self.sign*(k*(4*u*u-1.2) + (3 if first else 0))
                x0 = x - k*(6.5*u*u+2.8*u)
                if j == 7 and col%2 == 0:
                    x0 += 3
                v = 0.0 if j<2 else (0.52 if first else k)
                # The pad under the thumb rises. On the other side the
                # end knuckle tucks in towards the palm.
                move = self.sign*(max(-u,0)**2*(6 if first else 3)+u*u)*v
                if self.small:
                    move *= 0.5
                if j == 3 and i == 19:
                    continue  # centre of the opening, never used
                shade = [0.37,0.60,0.95,1,1,1,1,0.94][j]
                if j == 7 and col%2 == 0:
                    shade = 0.78
                side.append(self.point((x0,y,z),(x0,y+move,z*(1-v*0.036)),
                                       shade, 0.46*k + (0.32 if y_sign==self.sign else 0)))
            if j == 3:
                side.append(None)
            if rings:
                self.join(rings[-1], side, (18,19) if j in (3,4) else ())
            else:
                self.faces.append(side[::-1])
            rings.append(side)
        self.thumb([rings[2][0],rings[3][0],rings[4][0],rings[4][19],
                    rings[4][18],rings[3][18],rings[2][18],rings[2][19]])
        last = rings[-1]
        side = [last[19]] + [self.point((x,y,z),(x,y,z),0.54) for x,y,z in
                             [(13.5,0,-15),(14,0,0),(10,0,14)]] + [last[9]]
        for i in range(4):
            f = i*2
            self.finger(i, [last[f],last[f+1],last[f+2],side[i+1],
                            last[16-f],last[17-f],last[18-f],side[i]])

    def digit(self, root, a, b, widths, thumb=False):
        # Eight vertices in each section, aligned along the bone and its
        # nail. Both poses keep exactly the same vertices at the fingertips.
        def cross(points):
            path = np.array(points)
            forward = unit(np.gradient(path,axis=0))
            side = unit(np.cross(forward,[0,1,0]))
            up = unit(np.cross(side,forward))
            return np.stack([side,up],axis=2)

        bases = cross(a),cross(b)
        around = np.array([[-0.78,0.78],[0,1.11],[0.78,0.78],[1.09,0],
                           [0.78,-0.78],[0,-1.11],[-0.78,-0.78],[-1.09,0]])
        for j, (r,v) in enumerate(widths):
            section = []
            for u,h in around:
                at = []
                for index,centre in enumerate([a[j],b[j]]):
                    at.append(centre + bases[index][j] @ ([u*r, h*r*(0.91 if v>0.5 else 1)]))
                dorsal = h if self.small or thumb else -h
                shade = min(1,0.86 + v*1.30)
                blush = 0.34 if v<0.35 else 0.28+0.70*(v-0.35)
                section.append(self.point(*at,shade,blush,0.5+u*0.38,v,max(0,dorsal)))
            self.join(root, section)
            root = section
        self.faces.append(root)

    def finger(self, i, root):
        z = [-23.0,-7.1,8.3,22.8][i]
        r = [8.18,8.21,7.54,6.83][i]
        tip = [59,66,60,45][i]
        start = [13,14,12,8][i]
        spread = [-0.066,-0.021,0.013,0.056][i]
        # arc, radius and location on the nail/knuckle texture
        sections = [(0.05,1.04,0.032),(0.20,1,0.091),(0.335,0.984,0.137),
                    (0.39,1.015,0.175),(0.45,0.965,0.211),(0.58,0.915,0.294),
                    (0.655,0.91,0.354),(0.709,0.89,0.43),(0.773,0.87,0.55),
                    (0.848,0.872,0.72),(0.913,0.852,0.896),
                    (0.971,0.63,0.99),(1.0,0.265,1.09)]
        def span(s, grip):
            x = start + (tip-start)*s
            out = z+spread*(tip-start)*s
            if self.small:
                y = -0.53*(z/18)**2 + 6.5*s*(1-s) - s*(1.1+0.5*i)
                y -= grip*(2.3 + i*0.49)*s*s
                x -= grip*s*s*1.4
            else:
                y = 0.72*(z/16)**2-4.6*s*(1-s)+max(s-0.50,0)**2*(14-1.9*i)
                y += grip*s*s*(3.1 if i in (0,3) else 1.7)
                if i in (0,3):
                    out += spread*s*61
            out -= grip*s*z*0.053
            return x,y,out
        self.digit(root, *[[span(u,pose) for u,_,_ in sections] for pose in [0,1]],
                   [(r*size,v) for u,size,v in sections])

    def thumb(self, root):
        if self.small:
            a = [(-45,-6,-28),(-38,-8,-33),(-30,-9,-36),(-23,-10,-39),
                 (-19,-11,-40),(-15,-12,-41),(-10,-13,-42),(-6,-13.7,-42),
                 (-2,-14,-42),(1,-14,-42),(3,-13.9,-42),(4,-13.6,-42)]
            b = [(x,y-6*j/11,z+3*(j/11)**2) for j,(x,y,z) in enumerate(a)]
        else:
            a = [(-46,8,-28),(-40,12,-33),(-34,16,-36),(-28,19,-38),
                 (-23,20.5,-39),(-18,22,-39.5),(-13,23,-39),(-9,23,-38.5),
                 (-5,22.5,-37),(-2,22,-36),(0,21.5,-35),(1,21,-34.5)]
            b = [(-44,11,-26),(-38,17,-29),(-33,24,-30),(-28,29,-29.5),
                 (-23,32,-28),(-19,34,-25),(-15,35,-21),(-12,35,-17.3),
                 (-9,34.7,-13.5),(-7,34.2,-10),(-6,33.8,-8),(-5.5,33.5,-7)]
        radii = [13.5,11.8,10.3,9.63,9.72,9.3,9.09,9.12,9.01,8.4,6.5,2.8]
        self.digit(root,a,b,list(zip(radii,[0.04,0.08,0.13,0.19,0.29,0.36,0.445,0.56,0.74,0.89,1.01,1.08])),True)


def normals(at, tri):
    result = np.zeros_like(at)
    faces = np.cross(at[tri[:,1]]-at[tri[:,0]], at[tri[:,2]]-at[tri[:,0]])
    for i in range(3):
        np.add.at(result,tri[:,i],faces)
    assert (at*result).sum() > 0
    return unit(result)


def write(path):
    blob = bytearray()
    accessors, views, meshes, nodes = [], [], [], []

    def add(values, index=False):
        at = len(blob)
        data = np.asarray(values, dtype="<u2" if index else "<f4")
        blob.extend(data.tobytes())
        views.append(dict(buffer=0, byteOffset=at, byteLength=data.nbytes))
        accessors.append(dict(bufferView=len(views)-1, componentType=5123 if index else 5126,
                              count=len(data), type="SCALAR" if index else "VEC%d"%data.shape[1],
                              min=np.atleast_1d(data.min(axis=0)).tolist(),
                              max=np.atleast_1d(data.max(axis=0)).tolist()))
        while len(blob)%4:
            blob.append(0)
        return len(accessors)-1

    for index, name in enumerate(("Kiran","LittleSister")):
        cage = Hand(index==1)
        pts, quads = divide(cage.points,cage.faces)
        pts, quads = divide(pts,quads)
        assert len(pts)<65536
        tri = np.array(quads)[:,[0,1,2,0,2,3]].reshape(-1,3)
        a, b = pts[:,:3]*0.001, pts[:,3:6]*0.001
        normal, closed = normals(a,tri), normals(b,tri)
        color = np.clip(pts[:,6:9],0,1)
        uv = pts[:,9:].copy()
        uv[:,1] = 1-uv[:,1]
        attrs = dict(POSITION=add(a), NORMAL=add(normal), COLOR_0=add(color), TEXCOORD_0=add(uv))
        target = dict(POSITION=add(b-a), NORMAL=add(closed-normal))
        primitive = dict(attributes=attrs, indices=add(tri.ravel(),True), targets=[target])
        meshes.append(dict(name=name, primitives=[primitive], weights=[0.0], extras=dict(targetNames=["Close"])))
        nodes.append(dict(name=name, mesh=index))
        print(name, len(pts), "vertices", len(tri), "triangles")
    meta = dict(asset={"version":"2.0","generator":"tools/two_hands.py"},
                scene=0,scenes=[{"nodes":[0,1]}],nodes=nodes,meshes=meshes,
                buffers=[{"byteLength":len(blob)}],bufferViews=views,accessors=accessors)
    desc = json.dumps(meta,separators=(",",":")).encode()
    desc += b" "*(-len(desc)%4)
    with path.open("wb") as f:
        f.write(struct.pack("<4sIII4s", b"glTF",2,28+len(desc)+len(blob),len(desc),b"JSON"))
        f.write(desc)
        f.write(struct.pack("<I4s",len(blob),b"BIN\x00"))
        f.write(blob)


if __name__ == "__main__":
    write(OUTPUT)
