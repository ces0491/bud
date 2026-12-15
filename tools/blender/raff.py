"""Builds Raff's model and writes it to models/raff.glb.

Run from anywhere (tested with Blender 5.3):

    blender -b --factory-startup -P tools/blender/raff.py

modelkit.py holds the shapes, skinning and export, and its docstring explains
the conventions. The joints below are the pivots raff.gd animates. Parts that
never bend are weighted wholly to one bone. Sleeves, trousers, the neck and
the scarf tails blend between bones so they bend smoothly.
"""

import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from modelkit import (V, Frame, Mesh, Model, Surface, catmull, chain, combine, decal_fill,  # noqa: E402
                      decal_stroke, disc, ellipse, ellipsoid, lerp, limb, loop, prof, rbox, rot,
                      rrect, smoothstep, tube)

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "models", "raff.glb")

# The knuckles joint is placed for effects; nothing is skinned to it.
RAFF = Model("raff", os.path.join(REPO, "scripts", "characters", "raff.gd"),
             aliases={"gauge": "SHIRT", "vent": "VENT_GLOW", "glint": (1.0, 1.0, 1.0)},
             non_deforming={"knuckles"})
joint, J, add = RAFF.joint, RAFF.J, RAFF.add


# --- Joints ----------------------------------------------------------------------

TORSO = V((0, 0.66, 0))
HEAD = TORSO + V((0, 0.5, 0.01))

joint("body", None, (0, 0, 0))
for _side, _s in (("l", 1), ("r", -1)):
    _hip = joint("hip_" + _side, "body", (0.095 * _s, 0.64, 0))
    _knee = joint("knee_" + _side, "hip_" + _side, _hip + V((0, -0.27, 0)))
    joint("ankle_" + _side, "knee_" + _side, _knee + V((0, -0.25, 0)))
joint("torso", "body", TORSO)
for _side, _s in (("l", 1), ("r", -1)):
    _sh = joint("sh_" + _side, "torso", TORSO + V((0.25 * _s, 0.33, 0)))
    joint("el_" + _side, "sh_" + _side, _sh + V((0, -0.25, 0)))
FIST = joint("fist", "el_r", J("el_r") + V((0, -0.25, 0)))
joint("knuckles", "fist", FIST + V((0, -0.23, 0)))
joint("head", "torso", HEAD)
for _side, _s in (("l", 1), ("r", -1)):
    joint("eye_" + _side, "head", HEAD + V((0.072 * _s, 0.225, 0.164)))
    joint("brow_" + _side, "head", HEAD + V((0.075 * _s, 0.3, 0.18)))
SCARF_TAILS = [  # anchor (torso-local), segments, width
    (V((0.05, 0.42, -0.1)), 6, 0.13),
    (V((-0.03, 0.41, -0.1)), 4, 0.11),
]
SCARF_SEGMENT = 0.11
for _n, (_anchor, _count, _w) in enumerate(SCARF_TAILS):
    _parent = "torso"
    for _i in range(_count):
        _pos = TORSO + _anchor + V((0, 0, -SCARF_SEGMENT * _i))
        joint("scarf%d_%d" % (_n, _i), _parent, _pos)
        _parent = "scarf%d_%d" % (_n, _i)


# --- Raff ------------------------------------------------------------------------

def both_sides(build):
    """Calls build(side, sign) for his left (+X) and right (-X)."""
    for side, s in (("l", 1), ("r", -1)):
        build(side, s)


def build_legs():
    # Pelvis and belt.
    add("body", tube([(0, 0.575, 0), (0, 0.745, 0)], 0.152, 0.102, sides=32, exp=2.6,
                     start="round", cap=0.04, mat="trousers"), "body")
    add("body", tube(loop((0, 0.72, 0), 0.158, 0.108, exp=2.6), 0.024, 0.008, ref=(0, 1, 0),
                     sides=8, exp=4.0, closed=True, mat="leather"), "body")
    add("body", rbox((0, 0.72, 0.113), (0.056, 0.044, 0.016), 0.007, "brass"), "body")

    def leg(side, s):
        x = 0.095 * s
        hip, knee = "hip_" + side, "knee_" + side
        spine = [(x, 0.64, 0), (x, 0.5, 0.004), (x, 0.37, 0.01), (x, 0.25, 0.012), (x, 0.168, 0.01)]
        width = prof([(0, 0.088), (0.3, 0.084), (0.58, 0.073), (0.82, 0.07), (1.0, 0.083)])
        depth = prof([(0, 0.088), (0.3, 0.08), (0.58, 0.071), (0.82, 0.069), (1.0, 0.08)])
        trousers = tube(spine, width, depth, sides=24, smooth=4, start="round", cap=0.088, mat="trousers")
        add("body", trousers, limb(hip, knee, 0.37, 0.05))
        surf = Surface(trousers)
        fr = Frame(surf, (x + 0.2 * s, 0.49, 0.0), (s, 0, 0))
        add("body", decal_fill(fr, rrect(0.085, 0.1, 0.018), "pocket", lift=0.007, dome=0.005, sink=0.004),
            limb(hip, knee, 0.37, 0.05), closed=False)
        add("body", decal_stroke(fr, [(-0.042, 0.04), (0.042, 0.04)], 0.016, "pocket", lift=0.013, dome=0.004,
                                 sink=0.004), limb(hip, knee, 0.37, 0.05), closed=False)

        # Chunky boots with pale soles and a leather cuff.
        ankle = "ankle_" + side
        spine = [(x, 0.215, -0.006), (x, 0.14, -0.01), (x, 0.088, 0.008), (x, 0.064, 0.06), (x, 0.062, 0.105)]
        bw = prof([(0, 0.074), (0.3, 0.072), (0.55, 0.078), (0.85, 0.082), (1, 0.078)])
        bd = prof([(0, 0.074), (0.3, 0.07), (0.55, 0.076), (0.85, 0.06), (1, 0.058)])
        boot = tube(spine, bw, bd, sides=24, exp=2.3, smooth=5, end="round", cap=0.058, mat="boots")
        add("body", boot, ankle)
        sole = tube([(x, 0.012, -0.045), (x, 0.012, 0.03), (x, 0.012, 0.115)],
                    prof([(0, 0.07), (0.5, 0.078), (1, 0.08)]), 0.016, sides=20, exp=4.0, smooth=3,
                    start="round", end="round", cap=0.045, mat="sole")
        add("body", sole, ankle)
        add("body", tube(loop((x, 0.205, -0.006), 0.079, 0.079), 0.02, 0.012, ref=(0, 1, 0), sides=8,
                         closed=True, mat="leather"), ankle)
        bsurf = Surface(boot)
        bfr = Frame(bsurf, (x, 0.1, 0.2), (0, 0.55, 1))
        for k in range(2):
            v = 0.012 - k * 0.032
            add("body", decal_stroke(bfr, [(-0.03, v), (0.03, v)], 0.011, "sole", lift=0.003, dome=0.003,
                                     sink=0.003), ankle, closed=False)

    both_sides(leg)


def build_torso():
    lo, hi = 0.662, 1.088
    keys = [(0.662, 0.188, 0.122), (0.7, 0.193, 0.127), (0.736, 0.188, 0.124), (0.765, 0.204, 0.134),
            (0.85, 0.217, 0.143), (0.93, 0.222, 0.141), (0.985, 0.228, 0.133), (1.025, 0.205, 0.12),
            (1.058, 0.15, 0.1), (1.088, 0.085, 0.078)]

    def norm(y):
        return (y - lo) / (hi - lo)
    rx = prof([(norm(k[0]), k[1]) for k in keys])
    ry = prof([(norm(k[0]), k[2]) for k in keys])
    hem = norm(0.738)

    def wave(s, a):
        return 1.0 + 0.022 * math.cos(28 * a) if s < hem else 1.0

    jacket = tube(catmull([(0, y, 0) for y, _a, _b in keys], 3), rx, ry, sides=56, exp=2.4,
                  wave=wave, mat=lambda s, a: "jacket_dark" if s < hem else "jacket")
    add("body", jacket, "torso")
    surf = Surface(jacket)
    front = Frame(surf, (0, 0.89, 0.3), (0, 0, 1))
    # Open front: the tee shows between dark zip edges.
    add("body", decal_fill(front, [(-0.036, -0.15), (0.036, -0.15), (0.058, 0.15), (-0.058, 0.15)], "tee",
                           lift=0.004, dome=0.004, sink=0.004), "torso", closed=False)
    for s in (-1, 1):
        add("body", decal_stroke(front, [(0.04 * s, -0.152), (0.061 * s, 0.152)], 0.016, "jacket_dark",
                                 lift=0.008, dome=0.004, sink=0.004), "torso", closed=False)
        # Slanted welt pockets.
        add("body", decal_stroke(front, [(0.085 * s, -0.08), (0.165 * s, -0.035)], 0.014, "jacket_dark",
                                 lift=0.004, dome=0.003, sink=0.003), "torso", closed=False)
    add("body", rbox(front.at(0.047, -0.02, 0.012), (0.014, 0.026, 0.008), 0.003, "brass"), "torso")
    # Satchel strap over his left shoulder to the bag at his right hip.
    add("body", decal_stroke(front, [(0.12, 0.15), (0.02, 0.0), (-0.172, -0.162)], 0.042, "leather",
                             lift=0.011, dome=0.003, sink=0.004), "torso", closed=False)
    back = Frame(surf, (0, 0.89, -0.3), (0, 0, -1))
    add("body", decal_stroke(back, [(-0.12, 0.15), (-0.02, 0.0), (0.172, -0.162)], 0.042, "leather",
                             lift=0.006, dome=0.003, sink=0.004), "torso", closed=False)
    # The bag hangs flat against his right hip.
    tilt = rot('Z', -0.12)
    add("body", rbox((-0.25, 0.67, -0.01), (0.07, 0.145, 0.175), 0.028, "leather", basis=tilt), "torso")
    add("body", rbox((-0.276, 0.705, -0.01), (0.03, 0.09, 0.182), 0.012, "leather", basis=tilt), "torso")
    add("body", rbox((-0.293, 0.668, -0.01), (0.012, 0.03, 0.038), 0.004, "brass", basis=tilt), "torso")

    # Neck, skinned to blend from the torso into the head.
    def neck_w(p):
        k = smoothstep(1.13, 1.2, p.y)
        return {"torso": 1 - k, "head": k}
    add("body", tube([(0, 1.03, -0.004), (0, 1.26, 0.0)], 0.054, sides=20, mat="skin"), neck_w)

    # Popped shearling collar, open at the front, standing up behind the
    # scarf and flaring out, with points that flick out at the front.
    amax = 2.3

    def collar_point(a):
        out = V((math.sin(a), 0, -math.cos(a)))
        f = max(0.0, (abs(a) - 1.6) / (amax - 1.6))
        return V((0, 1.085 - 0.035 * f, -0.012)) + V((out.x * 0.142, 0, out.z * 0.13)) + out * 0.03 * f * f

    def collar_ref(s):
        a = lerp(-amax, amax, s)
        out = V((math.sin(a), 0, -math.cos(a)))
        return V((0, 1, 0)) * math.cos(0.55) + out * math.sin(0.55)
    angles = [lerp(-amax, amax, k / 30) for k in range(31)]
    collar = tube([collar_point(a) for a in angles], lambda s: 0.066 * (1 - 0.45 * abs(2 * s - 1) ** 4),
                  0.022, sides=14, ref=collar_ref, start="point", end="point", tip=0.02, mat="shearling")
    add("body", collar, "torso")

    # Scarf: a bulky wrap, a knot at his left, two tails streaming behind.
    def fold(s, a):
        return 1.0 + 0.07 * math.sin(2 * math.pi * s * 5)
    wrap = loop((0, 1.1, 0.0), 0.086, 0.084, points=40, y=lambda a: -0.014 * math.cos(a))
    add("body", tube(wrap, 0.05, 0.036, ref=(0, 1, 0), sides=14, closed=True, wave=fold, mat="scarf"), "torso")
    add("body", ellipsoid((0.06, 1.072, 0.098), (0.05, 0.043, 0.04), "scarf"), "torso")
    for n, (anchor, count, width) in enumerate(SCARF_TAILS):
        a = TORSO + anchor
        length = SCARF_SEGMENT * count
        spine = [a + V((0, 0, 0.04)), a + V((0, 0, -length))]
        w = lambda s, width=width: width * 0.5 * (1 - 0.22 * s)
        tail = tube(catmull(spine, 34), w, 0.011, sides=12, exp=3.0, mat="scarf")
        add("body", tail, chain(["scarf%d_%d" % (n, i) for i in range(count)], "torso", a,
                                 SCARF_SEGMENT))


def build_arms():
    def sleeve(side, s):
        x = 0.25 * s
        sh, el = "sh_" + side, "el_" + side
        bottom = 0.7 if side == "r" else 0.745
        spine = [(x, 0.99, 0), (x, 0.87, 0), (x, 0.74, 0), (x, bottom, 0)]
        rx = prof([(0, 0.076), (0.3, 0.072), (0.75, 0.064), (1, 0.061)])
        ry = prof([(0, 0.073), (0.3, 0.069), (0.75, 0.062), (1, 0.059)])
        add("body", tube(spine, rx, ry, sides=24, smooth=4, start="round", cap=0.076, mat="jacket"),
            limb(sh, el, 0.74, 0.04))

    both_sides(sleeve)

    # Left arm: sleeve rolled up over the orange lining, bare forearm,
    # fingerless glove.
    x = 0.25
    w_el = limb("sh_l", "el_l", 0.74, 0.04)
    add("body", tube(loop((x, 0.738, 0), 0.058, 0.058, points=32), 0.02, 0.018, ref=(0, 1, 0), sides=10,
                     closed=True, mat="scarf"), w_el)
    add("body", tube([(x, 0.75, 0), (x, 0.535, 0)], prof([(0, 0.05), (1, 0.042)]), sides=20, mat="skin"), "el_l")
    add("body", tube([(x, 0.548, 0), (x, 0.508, 0)], 0.05, 0.048, sides=20, mat="glove"), "el_l")
    palm = tube([(x, 0.52, 0), (x, 0.48, 0.002), (x, 0.445, 0.004)], prof([(0, 0.03), (0.5, 0.028), (1, 0.024)]),
                prof([(0, 0.039), (0.5, 0.046), (1, 0.045)]), sides=16, exp=2.6, smooth=3, end="round",
                cap=0.02, mat="glove")
    add("body", palm, "el_l")
    for z, reach in ((0.029, 1.0), (0.0, 1.05), (-0.029, 0.9)):
        k = reach
        spine = [(x - 0.002, 0.452, z), (x - 0.004, 0.452 - 0.038 * k, z), (x - 0.014, 0.452 - 0.064 * k, z),
                 (x - 0.03, 0.452 - 0.074 * k, z * 0.95)]
        add("body", tube(spine, 0.0148, sides=10, smooth=3, end="round", cap=0.014, mat="skin"), "el_l")
    add("body", tube([(x - 0.012, 0.505, 0.036), (x - 0.016, 0.477, 0.056), (x - 0.024, 0.455, 0.06)], 0.0155,
                     sides=10, smooth=3, end="round", cap=0.015, mat="skin"), "el_l")

    # Right arm: the salvaged gauntlet, deliberately too big for him.
    x = -0.25
    g = [(x, 0.752, 0), (x, 0.63, 0), (x, 0.505, 0)]
    shell = tube(g, prof([(0, 0.088), (0.5, 0.101), (1, 0.113)]), sides=32, smooth=3, mat="brass")
    add("body", shell, "el_r")
    add("body", tube(loop((x, 0.744, 0), 0.092, 0.092, points=40), 0.016, 0.011, ref=(0, 1, 0), sides=8, exp=3,
                     closed=True, mat="gunmetal"), "el_r")
    add("body", tube(loop((x, 0.516, 0), 0.117, 0.117, points=40), 0.019, 0.012, ref=(0, 1, 0), sides=8, exp=3,
                     closed=True, mat="gunmetal"), "el_r")
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6
        r = 0.106
        add("body", ellipsoid((x + math.sin(a) * r, 0.58, math.cos(a) * r), (0.012, 0.012, 0.012), "gunmetal",
                              lat=6, lon=10), "el_r")
    for z in (-0.045, 0.045):
        add("body", tube([(x - 0.1, 0.728, z), (x - 0.116, 0.535, z)], 0.0135, sides=10, start="round",
                         end="round", cap=0.012, mat="gunmetal"), "el_r")
        add("body", tube([(x - 0.108, 0.64, z), (x - 0.11, 0.615, z)], 0.019, sides=10, mat="brass"), "el_r")
    # Pressure gauge on the front.
    gz = 0.104
    add("body", disc((x, 0.655, gz), 0.031, 0.016, "brass", (0, 0, 1), face_mat="gauge"), "el_r")
    add("body", rbox((x + 0.006, 0.66, gz + 0.0095), (0.004, 0.022, 0.003), 0.0012, "gunmetal",
                     basis=rot('Z', -0.7)), "el_r")

    # The fist hangs knuckles-down so they lead when he punches.
    f = FIST
    c = f + V((0, -0.09, 0))
    add("body", rbox(c, (0.2, 0.2, 0.22), 0.05, "gunmetal"), "fist")
    add("body", rbox(c + V((-0.103, 0, 0)), (0.026, 0.165, 0.19), 0.011, "brass"), "fist")
    add("body", disc(c + V((-0.117, 0, 0)), 0.058, 0.012, "gunmetal", (-1, 0, 0)), "fist")
    add("body", disc(c + V((-0.122, 0, 0)), 0.044, 0.012, "vent", (-1, 0, 0)), "fist")
    for k in (-1, 0, 1):
        add("body", rbox(c + V((-0.129, 0, k * 0.022)), (0.006, 0.07, 0.008), 0.0025, "gunmetal"), "fist")
    for i in range(4):
        z = -0.078 + i * 0.052
        add("body", rbox(c + V((-0.035, -0.115, z)), (0.12, 0.045, 0.047), 0.014, "brass"), "fist")
        add("body", rbox(c + V((0.088, -0.07, z)), (0.056, 0.1, 0.046), 0.016, "gunmetal"), "fist")
        add("body", rbox(c + V((0.118, -0.03, z)), (0.012, 0.03, 0.03), 0.005, "brass"), "fist")
    add("body", tube([c + V((0.025, 0.05, 0.115)), c + V((0.07, -0.045, 0.12))], 0.036, sides=14, start="round",
                     end="round", cap=0.034, mat="gunmetal"), "fist")


# --- Head ------------------------------------------------------------------------

HEAD_CENTRE = HEAD + V((0, 0.21, 0))
HEAD_SIZE = V((0.188, 0.224, 0.192))


def head_shape(u):
    """Moves a unit-sphere point to shape the head: a narrower jaw, fuller
    cheeks, a longer skull at the back and a slightly pointed chin."""
    x, y, z = u.x, u.y, u.z
    low = max(0.0, -y)
    x *= 1.0 - 0.2 * low ** 1.7
    cheek = math.exp(-((y + 0.32) / 0.25) ** 2) * max(0.0, z) ** 2
    x *= 1.0 + 0.07 * cheek
    if z < 0:
        z *= 1.0 + 0.09 * smoothstep(-0.6, 0.6, y)
    else:
        z *= 0.96 + 0.06 * math.exp(-((y - 0.28) / 0.25) ** 2)
        z += 0.07 * smoothstep(0.55, 0.95, low) * z
    return V((x, y, z))


def head_point(u):
    s = head_shape(u)
    return HEAD_CENTRE + V((s.x * HEAD_SIZE.x, s.y * HEAD_SIZE.y, s.z * HEAD_SIZE.z))


def build_head():
    head = ellipsoid(HEAD_CENTRE, HEAD_SIZE, "skin", lat=40, lon=56, shape=head_shape)
    add("body", head, "head")
    surf = Surface(head)
    face = Frame(surf, HEAD + V((0, 0.17, 0.4)), (0, 0, 1))
    # Nose: a small upturned button, half sunk into the face.
    add("body", ellipsoid(face.o + face.n * 0.002, (0.019, 0.021, 0.021), "skin", lat=10, lon=16), "head")

    def ear(side, s):
        def cup(u):
            dent = math.exp(-((u.y / 0.55) ** 2 + (u.z / 0.55) ** 2) * 2) * max(0.0, u.x * s)
            return V((u.x * (1 - 0.7 * dent), u.y, u.z))
        add("body", ellipsoid(HEAD + V((0.19 * s, 0.2, -0.01)), (0.026, 0.05, 0.034), "skin", lat=10, lon=16,
                              basis=rot('Y', 0.35 * s), shape=cup), "head")

    both_sides(ear)
    build_hair()
    build_face(surf)


def build_hair():
    # The cap follows the skull, standing proud on top and at the back and
    # tucking under the skin along the hairline.
    m = Mesh()
    lat, lon = 34, 48
    rows = []
    for i in range(lat + 1):
        t = math.pi * i / lat
        row = []
        for j in range(lon if 0 < i < lat else 1):
            ph = 2 * math.pi * j / lon
            u = V((math.sin(t) * math.sin(ph), math.cos(t), math.sin(t) * math.cos(ph)))
            back = (1 - u.z) / 2
            front = smoothstep(0.55, 0.95, u.z) * (1 - smoothstep(0.35, 0.7, abs(u.x)))
            temple = smoothstep(0.1, 0.5, u.z) * (1 - front)
            tufts = 0.08 * (0.5 + 0.5 * math.cos(7 * ph)) * smoothstep(0.2, 0.6, u.z)
            hairline = (lerp(0.2, -0.55, smoothstep(0.45, 1.0, back)) + 0.45 * front + 0.2 * temple
                        - tufts)
            mask = smoothstep(hairline - 0.03, hairline + 0.12, u.y)
            p = head_point(u)
            n = (p - HEAD_CENTRE)
            n = V((n.x / HEAD_SIZE.x ** 2, n.y / HEAD_SIZE.y ** 2, n.z / HEAD_SIZE.z ** 2)).normalized()
            bulk = 0.016 + 0.03 * smoothstep(-0.2, 0.9, u.y) * (0.7 + 0.5 * back)
            off = -0.008 + mask * (bulk + 0.008)
            row.append((m.vert(p + n * off), mask))
        rows.append(row)
    for i in range(lat):
        a, b = rows[i], rows[i + 1]
        for j in range(lon):
            j1 = (j + 1) % lon
            quad = []
            if len(a) == 1:
                quad = [a[0], b[j], b[j1]]
            elif len(b) == 1:
                quad = [a[j], b[0], a[j1]]
            else:
                quad = [a[j], b[j], b[j1], a[j1]]
            if max(q[1] for q in quad) > 0.02:
                m.face([q[0] for q in quad], "hair")
    add("body", m, "head", closed=False)

    # Locks: the fringe sweeps across to his left and flicks out; the rest
    # rakes up and back.
    def lock(points, width, thick, ref, smooth=4):
        pts = [HEAD + V(p) for p in points]
        add("body", tube(pts, lambda s: width * (1 - s) ** 0.75 + 0.002, lambda s: thick * (1 - s) ** 0.6 + 0.002,
                         sides=10, ref=ref, smooth=smooth, start="round", cap=thick, end="point", tip=0.01,
                         mat="hair"), "head")

    fringe = (0, 0.6, 1)
    lock([(-0.13, 0.42, 0.02), (-0.11, 0.44, 0.12), (-0.05, 0.415, 0.18), (0.03, 0.385, 0.2)], 0.05, 0.02, fringe)
    lock([(-0.06, 0.45, 0.02), (-0.02, 0.46, 0.13), (0.06, 0.425, 0.185), (0.15, 0.38, 0.17)], 0.06, 0.022, fringe)
    lock([(0.02, 0.46, 0.0), (0.07, 0.46, 0.12), (0.14, 0.425, 0.16), (0.22, 0.39, 0.11)], 0.055, 0.022, fringe)
    lock([(0.1, 0.44, 0.04), (0.17, 0.44, 0.11), (0.23, 0.42, 0.1), (0.275, 0.44, 0.04)], 0.045, 0.02, (1, 0.3, 0.6))
    side = (1, 0, 0)
    lock([(0.0, 0.42, 0.03), (0.02, 0.53, -0.02), (0.04, 0.59, -0.14)], 0.06, 0.04, side)
    lock([(-0.09, 0.41, 0.0), (-0.14, 0.5, -0.06), (-0.2, 0.53, -0.16)], 0.055, 0.035, (1, 0.6, 0))
    lock([(0.09, 0.41, 0.0), (0.15, 0.49, -0.05), (0.21, 0.51, -0.15)], 0.055, 0.035, (1, -0.6, 0))
    lock([(0.0, 0.39, -0.1), (0.0, 0.45, -0.2), (0.01, 0.44, -0.3)], 0.06, 0.04, side)
    for s in (-1, 1):
        lock([(0.15 * s, 0.33, -0.06), (0.23 * s, 0.36, -0.13), (0.28 * s, 0.35, -0.21)], 0.045, 0.03, (0, 1, 0))
        lock([(0.08 * s, 0.3, -0.16), (0.12 * s, 0.29, -0.24), (0.15 * s, 0.25, -0.3)], 0.045, 0.03, (0, 1, 0))


def build_face(surf):
    # Eyes: almond whites set into the face, big pupils, a heavy upper lash.
    def eye(side, s):
        pos = J("eye_" + side)
        fr = Frame(surf, pos, (0.25 * s, 0, 1))
        white = [(0.058 * math.cos(a) * s, 0.044 * math.sin(a) * (0.82 if math.sin(a) < 0 else 1.0)
                  + 0.006 * math.cos(a) * s) for a in (2 * math.pi * k / 28 for k in range(28))]
        add("eye_" + side, decal_fill(fr, white, "eye_white", lift=0.002, dome=0.007, rings=4), "eye_" + side,
            closed=False)
        add("eye_" + side, decal_fill(fr, ellipse(0.027, 0.032, 20, (0, -0.003)), "pupil", lift=0.0085,
                                      dome=0.002), "eye_" + side, closed=False)
        add("eye_" + side, decal_fill(fr, ellipse(0.0075, 0.0075, 12, (0.009, 0.012)), "glint", lift=0.0108),
            "eye_" + side, closed=False)
        lid = [(-0.058 * s, 0.014), (-0.03 * s, 0.041), (0.018 * s, 0.047), (0.06 * s, 0.024)]
        add("eye_" + side, decal_stroke(fr, lid, prof([(0, 0.007), (0.45, 0.0125), (1, 0.011)]), "pupil",
                                        lift=0.0095, dome=0.002), "eye_" + side, closed=False)
        # Crosses for when he's knocked out.
        cross = Mesh()
        for a in (math.pi / 4, -math.pi / 4):
            d = V((math.cos(a), math.sin(a))) * 0.042
            cross.extend(decal_stroke(fr, [(-d.x, -d.y), (d.x, d.y)], 0.022, "pupil", lift=0.003, dome=0.002))
        add("xeye_" + side, cross, "head", closed=False)

        # Brows: thick at the inner end, tapering out, following the forehead.
        bpos = J("brow_" + side)
        bfr = Frame(surf, bpos, (0.2 * s, 0, 1))
        path = [(-0.058 * s, -0.004), (-0.01 * s, 0.006), (0.035 * s, 0.006), (0.058 * s, -0.004)]
        spine = [bfr.at(u, v, 0.006) for u, v in path]
        add("body", tube(spine, prof([(0, 0.017), (0.6, 0.013), (1, 0.006)]), 0.009, sides=10, ref=(0, 1, 0),
                         smooth=4, start="round", end="round", cap=0.007, mat="hair"), "brow_" + side)

    both_sides(eye)

    mouth = Frame(surf, HEAD + V((0, 0.1, 0.4)), (0, 0, 1))
    shapes = {
        "smirk": decal_stroke(mouth, [(-0.034, -0.004), (0.0, 0.0), (0.03, 0.008), (0.047, 0.022)],
                              prof([(0, 0.012), (0.7, 0.017), (1, 0.013)]), "mouth"),
        "flat": decal_stroke(mouth, [(-0.028, 0.0), (0.028, 0.0)], 0.016, "mouth"),
        "wobble": decal_stroke(mouth, [(-0.04, -0.005), (-0.013, 0.006), (0.013, -0.006), (0.04, 0.005)], 0.015,
                               "mouth"),
        "open": decal_fill(mouth, ellipse(0.024, 0.031, 24, (0, -0.008)), "mouth"),
    }
    grin = [(0.047 * math.cos(a), 0.006 + 0.12 * 0.047 * math.cos(a) - 0.034 * math.sin(a))
            for a in (math.pi * k / 16 for k in range(17))]
    shapes["grin"] = combine(
        decal_fill(mouth, grin, "mouth"),
        decal_stroke(mouth, [(-0.036, -0.0043), (0.036, 0.0043)], 0.012, "eye_white", lift=0.0025))
    shapes["grit"] = combine(
        decal_fill(mouth, rrect(0.088, 0.04, 0.01), "mouth"),
        decal_fill(mouth, rrect(0.076, 0.028, 0.007), "eye_white", lift=0.0025),
        decal_stroke(mouth, [(-0.035, 0.0), (0.035, 0.0)], 0.0035, "mouth", lift=0.0032))
    for name, shape in shapes.items():
        add("mouth_" + name, shape, "head", closed=False)

    # Sticking plaster high on his left cheekbone.
    cheek = Frame(surf, HEAD + V((0.112, 0.176, 0.152)), (0.45, 0, 1))
    add("face", decal_fill(cheek, rrect(0.048, 0.02, 0.006, angle=0.45), "plaster", lift=0.0025, dome=0.002,
                           sink=0.002), "head", closed=False)


def main():
    build_legs()
    build_torso()
    build_arms()
    build_head()
    RAFF.export(OUT)


main()
