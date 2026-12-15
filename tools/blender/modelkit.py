"""Shared helpers for the scripts that build the characters' models.

A character script makes a `Model`, declares its joints, adds skinned parts
built from the shapes below, and calls `Model.export()`. Shapes are built in
Godot's axes (Y up, the character facing +Z, its left on +X) and metres, and
only converted to Blender's axes when the objects are made.

Each joint becomes a bone. In the game, ModelRig turns every bone into a pivot
at the same rest position, so the character script's joint layout is the only
copy of it. A part's weights are either one bone's name or a function from a
vertex position to {bone: weight}.

Colours here are for previews only: the game replaces each material by name
with the matching material built in the character's GDScript file.
"""

import math
import os
import re

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

V = Vector


# --- Small maths -----------------------------------------------------------------

def smoothstep(e0, e1, x):
    if e0 == e1:
        return 0.0 if x < e0 else 1.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def sgnpow(x, p):
    return math.copysign(abs(x) ** p, x)


def prof(keys):
    """A smooth function of s from (s, value) keys."""
    keys = sorted(keys)

    def f(s):
        if s <= keys[0][0]:
            return keys[0][1]
        for (s0, v0), (s1, v1) in zip(keys, keys[1:]):
            if s <= s1:
                return lerp(v0, v1, smoothstep(s0, s1, s))
        return keys[-1][1]
    return f


def catmull(points, per_segment):
    """Points along a Catmull-Rom curve through `points`, ends included."""
    pts = [V(p) for p in points]
    if per_segment <= 1:
        return pts
    if len(pts) == 2:
        return [pts[0].lerp(pts[1], k / per_segment) for k in range(per_segment + 1)]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k in range(per_segment):
            t = k / per_segment
            out.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (3 * p1 - p0 - 3 * p2 + p3) * t * t * t))
    out.append(pts[-1])
    return out


def rot(axis, angle):
    return Matrix.Rotation(angle, 3, axis)


def euler(x, y, z):
    """The basis of a Godot node with `rotation = Vector3(x, y, z)` (YXZ order)."""
    return rot('Y', y) @ rot('X', x) @ rot('Z', z)


# --- Mesh data -------------------------------------------------------------------

class Mesh:
    """Vertices, faces and one material name per face, in Godot's axes."""

    def __init__(self):
        self.v = []
        self.f = []
        self.m = []

    def vert(self, p):
        self.v.append(V(p))
        return len(self.v) - 1

    def face(self, idx, mat):
        self.f.append(tuple(idx))
        self.m.append(mat)

    def extend(self, other):
        o = len(self.v)
        self.v += [p.copy() for p in other.v]
        self.f += [tuple(i + o for i in f) for f in other.f]
        self.m += list(other.m)
        return self

    def mirrored_x(self):
        out = Mesh()
        out.v = [V((-p.x, p.y, p.z)) for p in self.v]
        out.f = [tuple(reversed(f)) for f in self.f]
        out.m = list(self.m)
        return out

    def flipped(self):
        out = Mesh()
        out.v = [p.copy() for p in self.v]
        out.f = [tuple(reversed(f)) for f in self.f]
        out.m = list(self.m)
        return out

    def moved(self, fn):
        """A copy with each vertex moved by `fn(p)`."""
        out = Mesh()
        out.v = [V(fn(p.copy())) for p in self.v]
        out.f = list(self.f)
        out.m = list(self.m)
        return out


def combine(*meshes):
    out = Mesh()
    for m in meshes:
        out.extend(m)
    return out


def clean(mesh, recalc=True):
    """Welds coincident vertices and, for closed shapes, points faces outward."""
    bm = bmesh.new()
    mats = sorted(set(mesh.m))
    index = {m: i for i, m in enumerate(mats)}
    verts = [bm.verts.new(p) for p in mesh.v]
    for f, m in zip(mesh.f, mesh.m):
        if len(set(f)) < 3:
            continue
        try:
            face = bm.faces.new([verts[i] for i in f])
        except ValueError:
            continue
        face.material_index = index[m]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    out = Mesh()
    out.v = [v.co.copy() for v in bm.verts]
    for face in bm.faces:
        if face.calc_area() < 1e-12:
            continue
        out.f.append(tuple(v.index for v in face.verts))
        out.m.append(mats[face.material_index])
    bm.free()
    return out


# --- Shapes ----------------------------------------------------------------------

def tube(spine, rx, ry=None, sides=16, ref=(1, 0, 0), exp=2.0, start="flat", end="flat",
         mat="x", closed=False, wave=None, smooth=0, cap=None, tip=0.0):
    """A tube swept along `spine`.

    rx and ry are radii along the cross-section's two axes: constants or
    functions of s, the distance along the spine from 0 to 1. The first axis
    is `ref` (a vector, or a function of s) made perpendicular to the spine.
    `exp` above 2 squares the cross-section off. Ends are "flat", "round"
    (a dome as long as `cap`), "point" (a tip `tip` beyond the end) or None.
    `wave(s, a)` scales the cross-section at angle a.
    """
    pts = catmull(spine, smooth) if smooth else [V(p) for p in spine]
    if closed and (pts[0] - pts[-1]).length < 1e-6:
        pts = pts[:-1]
    n = len(pts)
    lengths = [0.0]
    for i in range(1, n):
        lengths.append(lengths[-1] + (pts[i] - pts[i - 1]).length)
    total = lengths[-1] + ((pts[0] - pts[-1]).length if closed else 0.0)
    ss = [l / total for l in lengths]
    base_ss = ss
    ry = rx if ry is None else ry

    def val(f, s):
        return f(s) if callable(f) else f

    frames = []
    for i in range(n):
        if closed:
            a, b = pts[(i - 1) % n], pts[(i + 1) % n]
        else:
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
        t = (b - a).normalized()
        r = V(ref(ss[i]) if callable(ref) else ref)
        nn = r - t * r.dot(t)
        if nn.length < 1e-6:
            nn = frames[-1][1] if frames else t.orthogonal()
        nn.normalize()
        frames.append((t, nn, t.cross(nn)))

    m = Mesh()

    def ring(center, t, nn, bb, s, scale):
        idx = []
        for j in range(sides):
            a = 2 * math.pi * j / sides
            x = sgnpow(math.cos(a), 2.0 / exp)
            y = sgnpow(math.sin(a), 2.0 / exp)
            w = wave(s, a) if wave else 1.0
            p = center + (nn * val(rx, s) * x + bb * val(ry, s) * y) * w * scale
            idx.append(m.vert(p))
        return idx

    def mat_at(s, a):
        return mat(s, a) if callable(mat) else mat

    def cap_rings(i, sign):
        """Extra rings and a tip for a rounded or pointed end (sign -1 = start)."""
        t, nn, bb = frames[i]
        s = base_ss[i]
        kind = start if sign < 0 else end
        out = []
        if kind == "round":
            length = cap if cap is not None else (val(rx, s) + val(ry, s)) * 0.5
            steps = 4
            for q in range(1, steps):
                ang = q / steps * math.pi / 2
                out.append(ring(pts[i] + t * sign * length * math.sin(ang), t, nn, bb, s, math.cos(ang)))
            tip_v = m.vert(pts[i] + t * sign * length)
        elif kind == "point":
            tip_v = m.vert(pts[i] + t * sign * tip)
        elif kind == "flat":
            tip_v = m.vert(pts[i])
        else:
            tip_v = None
        return out, tip_v

    rings = [ring(pts[i], *frames[i], ss[i], 1.0) for i in range(n)]
    start_tip = end_tip = None
    ss = list(ss)
    if not closed:
        extra, start_tip = cap_rings(0, -1)
        rings = list(reversed(extra)) + rings
        ss = [0.0] * len(extra) + ss
        extra, end_tip = cap_rings(n - 1, 1)
        rings = rings + extra
        ss = ss + [1.0] * len(extra)
    count = len(rings)
    s_of = ss
    for i in range(count if closed else count - 1):
        r0, r1 = rings[i], rings[(i + 1) % count]
        for j in range(sides):
            j1 = (j + 1) % sides
            a = 2 * math.pi * (j + 0.5) / sides
            m.face((r0[j], r0[j1], r1[j1], r1[j]), mat_at(s_of[i], a))
    if start_tip is not None:
        r = rings[0]
        for j in range(sides):
            m.face((start_tip, r[(j + 1) % sides], r[j]), mat_at(0.0, 0.0))
    if end_tip is not None:
        r = rings[-1]
        for j in range(sides):
            m.face((end_tip, r[j], r[(j + 1) % sides]), mat_at(1.0, 0.0))
    return m


def loop(center, rx, rz, points=48, y=None, exp=2.0):
    """Spine points round a horizontal superellipse (for belts, cuffs, wraps).
    `y(a)` raises or lowers the point at angle a."""
    out = []
    for k in range(points):
        a = 2 * math.pi * k / points
        p = V((sgnpow(math.sin(a), 2.0 / exp) * rx, 0, sgnpow(math.cos(a), 2.0 / exp) * rz))
        if y:
            p.y = y(a)
        out.append(V(center) + p)
    return out


def ellipsoid(center, radii, mat, lat=12, lon=24, basis=None, shape=None):
    """An ellipsoid; `shape(unit)` may move each unit-sphere point first."""
    m = Mesh()
    basis = basis or Matrix.Identity(3)
    rings = []
    for i in range(lat + 1):
        t = math.pi * i / lat
        if i in (0, lat):
            u = V((0, math.cos(t), 0))
            u = shape(u) if shape else u
            p = V(center) + basis @ V((u.x * radii[0], u.y * radii[1], u.z * radii[2]))
            rings.append([m.vert(p)])
            continue
        row = []
        for j in range(lon):
            ph = 2 * math.pi * j / lon
            u = V((math.sin(t) * math.sin(ph), math.cos(t), math.sin(t) * math.cos(ph)))
            u = shape(u) if shape else u
            p = V(center) + basis @ V((u.x * radii[0], u.y * radii[1], u.z * radii[2]))
            row.append(m.vert(p))
        rings.append(row)
    for i in range(lat):
        a, b = rings[i], rings[i + 1]
        for j in range(lon):
            j1 = (j + 1) % lon
            if len(a) == 1:
                m.face((a[0], b[j], b[j1]), mat)
            elif len(b) == 1:
                m.face((a[j], b[0], a[j1]), mat)
            else:
                m.face((a[j], b[j], b[j1], a[j1]), mat)
    return m


def _axis_coords(h, r, seg, mid):
    out = [-h + r * k / seg for k in range(seg + 1)]
    inner = h - r
    out += [-inner + 2 * inner * k / mid for k in range(1, mid)]
    start = 1 if h - r <= -h + r + 1e-4 else 0
    out += [h - r + r * k / seg for k in range(start, seg + 1)]
    return out


def rbox(center, size, radius, mat, basis=None, seg=2, mid=1):
    """A box with rounded edges and corners (the same shape as Toon.rounded_box).
    `mid` splits each flat face into that many rows and columns, for shapes
    that will be deformed or have details laid on them."""
    h = V(size) * 0.5
    r = max(0.0005, min(radius, h.x, h.y, h.z))
    inner = h - V((r, r, r))
    coords = [_axis_coords(h[k], r, seg, mid) for k in range(3)]
    basis = basis or Matrix.Identity(3)
    m = Mesh()
    for axis in range(3):
        ua, va = (axis + 1) % 3, (axis + 2) % 3
        for sgn in (-1, 1):
            grid = {}
            for i, cu in enumerate(coords[ua]):
                for j, cv in enumerate(coords[va]):
                    p = V((0, 0, 0))
                    p[axis] = h[axis] * sgn
                    p[ua] = cu
                    p[va] = cv
                    q = V([max(-inner[k], min(inner[k], p[k])) for k in range(3)])
                    d = p - q
                    pos = q + d.normalized() * r if d.length > 1e-9 else p
                    grid[i, j] = m.vert(V(center) + basis @ pos)
            for i in range(len(coords[ua]) - 1):
                for j in range(len(coords[va]) - 1):
                    m.face((grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]), mat)
    return m


def disc(center, radius, depth, mat, axis, bevel=0.004, sides=24, face_mat=None):
    """A short rounded cylinder whose axis points along `axis`."""
    t = V(axis).normalized()
    c = V(center)
    keys = [(0.0, radius - bevel), (0.25, radius), (0.75, radius), (1.0, radius - bevel)]
    spine = [c - t * depth * 0.5, c - t * depth * 0.25, c + t * depth * 0.25, c + t * depth * 0.5]
    ref = t.orthogonal()
    m = tube(spine, prof(keys), sides=sides, ref=ref, mat=mat, start="flat", end="flat")
    if face_mat:
        # The outward cap takes the face material.
        n = len(m.f)
        for k in range(n - sides, n):
            m.m[k] = face_mat
    return m


def lathe(profile, center=(0, 0, 0), mat="x", basis=None, sides=24):
    """`profile`, a list of (radius, height) points, turned about the Y axis
    (as rotated by `basis`) and moved to `center`. A radius of 0 makes a pole,
    so a profile that starts and ends on the axis gives a closed solid. `mat`
    is a name, or a function of the profile segment's index."""
    m = Mesh()
    basis = basis or Matrix.Identity(3)
    c = V(center)
    rows = []
    for r, h in profile:
        if r < 1e-9:
            rows.append([m.vert(c + basis @ V((0, h, 0)))])
            continue
        row = []
        for j in range(sides):
            a = 2 * math.pi * j / sides
            row.append(m.vert(c + basis @ V((math.sin(a) * r, h, math.cos(a) * r))))
        rows.append(row)
    for k in range(len(rows) - 1):
        a, b = rows[k], rows[k + 1]
        mk = mat(k) if callable(mat) else mat
        if len(a) == 1 and len(b) == 1:
            continue
        for j in range(sides):
            j1 = (j + 1) % sides
            if len(a) == 1:
                m.face((a[0], b[j1], b[j]), mk)
            elif len(b) == 1:
                m.face((a[j], a[j1], b[0]), mk)
            else:
                m.face((a[j], a[j1], b[j1], b[j]), mk)
    return m


def helix(center, coil_radius, wire_radius, turns, height, mat, sides=8, per_turn=24):
    """A coil spring standing on the Y axis, centred on `center`."""
    count = max(2, int(turns * per_turn))
    spine = []
    for k in range(count + 1):
        t = k / count
        a = 2 * math.pi * turns * t
        spine.append(V(center) + V((math.cos(a) * coil_radius, (t - 0.5) * height, math.sin(a) * coil_radius)))
    return tube(spine, wire_radius, sides=sides, ref=(0, 1, 0), start="round", end="round", mat=mat)


# --- Decals ----------------------------------------------------------------------

class Surface:
    """A shape to project details onto, with smooth normals at any hit."""

    def __init__(self, mesh):
        bm = bmesh.new()
        verts = [bm.verts.new(p) for p in mesh.v]
        for f in mesh.f:
            try:
                bm.faces.new([verts[i] for i in f])
            except ValueError:
                pass
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.faces.ensure_lookup_table()
        bm.normal_update()
        self.tris = [[v.co.copy() for v in f.verts] for f in bm.faces]
        self.norms = [[v.normal.copy() for v in f.verts] for f in bm.faces]
        self.bvh = BVHTree.FromBMesh(bm)
        bm.free()

    def cast(self, origin, direction):
        loc, _n, idx, _d = self.bvh.ray_cast(V(origin), V(direction).normalized())
        if loc is None:
            return None
        w = poly_3d_calc(self.tris[idx], loc)
        n = V((0, 0, 0))
        for k in range(3):
            n += self.norms[idx][k] * w[k]
        return loc, n.normalized()


class Frame:
    """A patch of a surface around a point, with tangent axes for 2D layouts:
    u runs to the right and v up, seen from outside. The point is found by
    casting along -normal through `guess`, so `guess` should be on or near the
    surface when the normal is tilted. `up` must not be parallel to `normal`."""

    def __init__(self, surface, guess, normal, up=(0, 1, 0)):
        self.s = surface
        nd = V(normal).normalized()
        hit = surface.cast(V(guess) + nd * 0.3, -nd)
        if hit is None:
            raise RuntimeError("decal missed its surface at %s" % (tuple(guess),))
        self.o, n = hit
        self.n = nd.lerp(n, 0.5).normalized()
        self.ex = V(up).cross(self.n).normalized()
        self.ey = self.n.cross(self.ex)

    def at(self, u, v, h):
        q = self.o + self.ex * u + self.ey * v
        hit = self.s.cast(q + self.n * 0.25, -self.n)
        if hit is None:
            return q + self.n * h
        loc, n = hit
        return loc + n * h


def _orient(m, fr):
    """Flips a decal whose faces point into the surface."""
    total = 0.0
    for f in m.f:
        a, b, c = m.v[f[0]], m.v[f[1]], m.v[f[2]]
        total += (b - a).cross(c - a).dot(fr.n)
    return m if total >= 0 else m.flipped()


def decal_fill(fr, outline, mat, lift=0.0015, dome=0.0, rings=3, sink=None):
    """A filled shape laid on the surface. `outline` is a list of (u, v)."""
    pts = [V((u, v)) for u, v in outline]
    c = sum(pts, V((0, 0))) / len(pts)
    m = Mesh()
    centre = m.vert(fr.at(c.x, c.y, lift + dome))
    rows = []
    for k in range(1, rings + 1):
        t = k / rings
        rows.append([m.vert(fr.at(*(c + (p - c) * t), lift + dome * (1 - t * t))) for p in pts])
    if sink is not None:
        rows.append([m.vert(fr.at(p.x, p.y, -sink)) for p in pts])
    n = len(pts)
    for j in range(n):
        m.face((centre, rows[0][j], rows[0][(j + 1) % n]), mat)
    for a, b in zip(rows, rows[1:]):
        for j in range(n):
            j1 = (j + 1) % n
            m.face((a[j], b[j], b[j1], a[j1]), mat)
    return _orient(m, fr)


def decal_stroke(fr, path, width, mat, lift=0.0015, dome=0.0, sink=None, smooth=6, taper=None):
    """A line of `width` laid along `path` (a list of (u, v)), with round ends."""
    pts = catmull([V((u, v, 0)) for u, v in path], smooth)
    n = len(pts)
    lengths = [0.0]
    for i in range(1, n):
        lengths.append(lengths[-1] + (pts[i] - pts[i - 1]).length)
    total = lengths[-1]
    across = [-1.0, -0.75, -0.35, 0.0, 0.35, 0.75, 1.0]
    m = Mesh()
    grid = []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
        t = (b - a).normalized()
        side = V((-t.y, t.x, 0))
        s = lengths[i] / total
        w = (width(s) if callable(width) else width) * 0.5
        if taper:
            w *= taper(s)
        d = min(lengths[i], total - lengths[i])
        e = min(1.0, d / max(w, 1e-6))
        w *= math.sqrt(max(0.0, e * (2 - e)))
        row = []
        for u in across:
            q = p + side * w * u
            if abs(u) == 1.0 and sink is not None:
                h = -sink
            else:
                h = lift + dome * (1 - u * u)
            row.append(m.vert(fr.at(q.x, q.y, h)))
        grid.append(row)
    for i in range(n - 1):
        for k in range(len(across) - 1):
            m.face((grid[i][k], grid[i][k + 1], grid[i + 1][k + 1], grid[i + 1][k]), mat)
    return _orient(m, fr)


def ellipse(rx, ry, n=24, centre=(0, 0), angle=0.0):
    ca, sa = math.cos(angle), math.sin(angle)
    out = []
    for k in range(n):
        a = 2 * math.pi * k / n
        x, y = math.cos(a) * rx, math.sin(a) * ry
        out.append((centre[0] + x * ca - y * sa, centre[1] + x * sa + y * ca))
    return out


def rrect(w, h, r, centre=(0, 0), angle=0.0, per_corner=4):
    ca, sa = math.cos(angle), math.sin(angle)
    hx, hy = w / 2 - r, h / 2 - r
    out = []
    for cx, cy, a0 in ((hx, hy, 0), (-hx, hy, 0.5), (-hx, -hy, 1.0), (hx, -hy, 1.5)):
        for k in range(per_corner + 1):
            a = math.pi * (a0 + 0.5 * k / per_corner)
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
            out.append((centre[0] + x * ca - y * sa, centre[1] + x * sa + y * ca))
    return out


def star(outer, inner, points=5, centre=(0, 0), angle=0.0):
    """A star outline with its first point straight up (before `angle`)."""
    out = []
    for k in range(points * 2):
        a = math.pi / 2 + angle + math.pi * k / points
        r = outer if k % 2 == 0 else inner
        out.append((centre[0] + math.cos(a) * r, centre[1] + math.sin(a) * r))
    return out


# --- Weights ---------------------------------------------------------------------

def limb(upper, lower, joint_y, blend):
    """Upper bone above the joint, lower bone below, blended across it."""
    def w(p):
        k = smoothstep(joint_y + blend, joint_y - blend, p.y)
        return {upper: 1 - k, lower: k}
    return w


def chain(bones, root, anchor, segment, axis=(0, 0, -1)):
    """Weights along a chain of bones `segment` apart, running from `anchor`
    along `axis`; the part before the anchor blends into `root`."""
    axis = V(axis).normalized()
    count = len(bones)

    def w(p):
        # In Python floats: Vector arithmetic rounds to single precision.
        d = sum((p[k] - anchor[k]) * axis[k] for k in range(3)) / segment
        if d <= 0.0:
            k = smoothstep(-0.3, 0.0, d)
            return {root: 1 - k, bones[0]: k}
        i = min(int(d), count - 1)
        f = d - i
        if f < 0.2 and i > 0:
            k = 0.5 + f / 0.4
            return {bones[i]: k, bones[i - 1]: 1 - k}
        if f > 0.8 and i < count - 1:
            k = (f - 0.8) / 0.4
            return {bones[i + 1]: k, bones[i]: 1 - k}
        return {bones[i]: 1.0}
    return w


# --- Model -----------------------------------------------------------------------

def to_blender(p):
    return V((p.x, -p.z, p.y))


class Model:
    """A character's joints and parts, exported as one skinned glTF file.

    Preview colours come from the `const NAME := Color(...)` lines of
    `palette_source`, the character's GDScript file: a material called
    "brass" takes BRASS. `aliases` maps other material names to a constant's
    name or to an (r, g, b) colour.
    """

    def __init__(self, name, palette_source, aliases=None, non_deforming=()):
        self.name = name
        self.joints = {}  # name -> (parent name or None, rest position)
        self.parts = {}  # object name -> list of (Mesh, weights)
        self.non_deforming = set(non_deforming)
        self.aliases = dict(aliases or {})
        with open(palette_source, encoding="utf-8") as f:
            self.source = f.read()
        self.palette = {key: [float(x) for x in args.split(",")][:3]
                        for key, args in re.findall(r"const ([A-Z_]+) := Color\(([^)]*)\)", self.source)}
        self._materials = {}

    def joint(self, name, parent, pos):
        self.joints[name] = (parent, V(pos))
        return self.joints[name][1].copy()

    def J(self, name):
        return self.joints[name][1].copy()

    def add(self, obj, mesh, weights, closed=True):
        """Adds `mesh` to the object `obj`, skinned by `weights`. `closed`
        shapes have their faces turned outward."""
        self.parts.setdefault(obj, []).append((clean(mesh, closed), weights))

    def material(self, name):
        if name in self._materials:
            return self._materials[name]
        alias = self.aliases.get(name, name.upper())
        rgb = list(alias) if isinstance(alias, (tuple, list)) else self.palette.get(alias, [1, 0, 1])
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*rgb, 1.0)
        bsdf = mat.node_tree.nodes.get("Principled BSDF") if mat.node_tree else None
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.8
        self._materials[name] = mat
        return mat

    def _armature(self):
        arm = bpy.data.armatures.new("Armature")
        ob = bpy.data.objects.new("Armature", arm)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT')
        for name, (_parent, pos) in self.joints.items():
            b = arm.edit_bones.new(name)
            b.head = to_blender(pos)
            b.tail = to_blender(pos + V((0, 0.04, 0)))
            b.use_deform = name not in self.non_deforming
        for name, (parent, _pos) in self.joints.items():
            if parent:
                arm.edit_bones[name].parent = arm.edit_bones[parent]
                arm.edit_bones[name].use_connect = False
        bpy.ops.object.mode_set(mode='OBJECT')
        return ob

    def _object(self, name, parts, armature):
        mesh = Mesh()
        weights = []
        for part, w in parts:
            mesh.extend(part)
            for p in part.v:
                weights.append({w: 1.0} if isinstance(w, str) else w(p))
        mats = sorted(set(mesh.m))
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(to_blender(p)) for p in mesh.v], [], [list(f) for f in mesh.f])
        for m in mats:
            me.materials.append(self.material(m))
        me.polygons.foreach_set("material_index", [mats.index(m) for m in mesh.m])
        me.validate()
        me.update()
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(55))
        # Bones and objects share glTF's node namespace, so the object names
        # carry a suffix to keep names like "body" free for the bones.
        ob = bpy.data.objects.new(name + "_mesh", me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = armature
        mod = ob.modifiers.new("Armature", 'ARMATURE')
        mod.object = armature
        groups = {}
        for i, w in enumerate(weights):
            for bone, value in w.items():
                if value <= 1e-4:
                    continue
                if bone not in groups:
                    if bone not in self.joints:
                        raise RuntimeError("no bone named %s" % bone)
                    groups[bone] = ob.vertex_groups.new(name=bone)
                groups[bone].add([i], value, 'REPLACE')
        return len(mesh.v), len(mesh.f)

    def export(self, path):
        """Makes the armature and objects in an empty scene and writes `path`."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        armature = self._armature()
        total_f = 0
        for name, parts in self.parts.items():
            nv, nf = self._object(name, parts, armature)
            total_f += nf
            print("%s: %-14s %6d verts %6d faces" % (self.name, name, nv, nf))
        print("%s: %d faces in all" % (self.name, total_f))
        os.makedirs(os.path.dirname(path), exist_ok=True)
        bpy.ops.export_scene.gltf(
            filepath=path, export_format='GLB', use_selection=False, export_yup=True, export_apply=False,
            export_skins=True, export_animations=False, export_materials='EXPORT', export_normals=True,
            export_texcoords=False, export_def_bones=False, export_cameras=False, export_lights=False,
            export_extras=False, export_morph=False)
        print("%s: wrote %s" % (self.name, path))
