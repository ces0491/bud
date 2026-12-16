"""Builds Bud's model and writes it to models/bud.glb.

Run from anywhere (tested with Blender 5.3):

    blender -b --factory-startup -P tools/blender/bud.py

modelkit.py holds the shapes, skinning and export, and its docstring explains
the conventions. The joints below are the pivots bud.gd animates. His legs,
ears and plug are rigid; the hose neck and the cable tail blend between bones
so they bend smoothly. The glowing jets are separate objects so the game can
show them only while he hovers, and the cans, the tail and the spring are
separate objects so it can leave them off until he gets those parts back. The
peg is what stands in for the spring until then. His face is drawn by
BudScreen on a quad that the game hangs on the "screen" joint, inside the bezel
built here.
"""

import math
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from modelkit import (V, Frame, Model, Surface, catmull, chain, decal_fill, decal_stroke, disc,  # noqa: E402
                      ellipse, ellipsoid, euler, lathe, lerp, prof, rbox, rot, rrect, smoothstep, star,
                      tube, helix)

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "models", "bud.glb")

# "screen" carries the BudScreen quad and "dish_tip" marks the dish's spin
# axis; nothing is skinned to either.
BUD = Model("bud", os.path.join(REPO, "scripts", "characters", "bud.gd"),
            aliases={"glow": "SCREEN_GLOW", "jet": "SCREEN_GLOW"}, non_deforming={"screen", "dish_tip"})
joint, J, add = BUD.joint, BUD.J, BUD.add
_size = re.search(r"const SCREEN_SIZE := Vector2\(([^,]+),([^)]+)\)", BUD.source)
SCREEN_W, SCREEN_H = float(_size.group(1)), float(_size.group(2))


# --- Joints ----------------------------------------------------------------------

BOX_C = V((0, 0.43, 0))  # the lunchbox body
BOX = V((0.34, 0.24, 0.48))
BOX_R = 0.045
HIP_Y = 0.33
HEAD = V((0, 0.6, 0.2))
EAR = HEAD + V((0.11, 0.235, -0.02))  # foot of the dish's mast
DISH_TILT = euler(0.2, 0, -0.5)
LEGS = [("leg_fl", 1, 0.15), ("leg_fr", -1, 0.15), ("leg_bl", 1, -0.16), ("leg_br", -1, -0.16)]
SPRING_LEG = "leg_bl"
TAIL_ROOT = V((0, 0.48, -0.24))
TAIL_SEGMENT = 0.055
TAIL_BONES = ["tail%d" % i for i in range(6)]
CANS = {"l": 1, "r": -1}  # soup-can jets on his left (+X) and right


def can_basis(s):
    return rot('Z', 0.25 * s)


def can_centre(s):
    return V((0.19 * s, 0.53, -0.15))


joint("body", None, (0, 0, 0))
joint("head", "body", HEAD)
joint("head_look", "head", HEAD)
SCREEN = joint("screen", "head_look", HEAD + V((0, 0.11, 0.1765)))
DISH = joint("dish", "head_look", EAR + V((0, 0.08, 0)))
joint("dish_tip", "dish", DISH + DISH_TILT @ V((0, 0.1, 0)))
FLAP = joint("flap", "head_look", HEAD + V((-0.16, 0.225, 0)))
for _name, _s, _z in LEGS:
    joint(_name, "body", (0.12 * _s, HIP_Y, _z))
_parent = "body"
for _i, _bone in enumerate(TAIL_BONES):
    joint(_bone, _parent, TAIL_ROOT + V((0, 0, -TAIL_SEGMENT * _i)))
    _parent = _bone
PLUG = joint("plug", TAIL_BONES[-1], J(TAIL_BONES[-1]) + V((0, 0, -0.075)))
for _side, _s in CANS.items():
    joint("jet_" + _side, "body", can_centre(_s) + can_basis(_s) @ V((0, -0.082, 0)))


def rounded_rect_loop(w, h, r, place):
    """Spine points round a rounded rectangle; `place(u, v)` puts each 2D
    point in 3D."""
    return [place(u, v) for u, v in rrect(w, h, r, per_corner=6)]


# --- Lunchbox --------------------------------------------------------------------

def build_lunchbox():
    # Dents knocked into the tin: centre, push direction, radius, depth.
    dents = [
        (V((0.07, 0.55, 0.06)), V((0, -1, 0)), 0.04, 0.007),
        (V((-0.17, 0.47, -0.13)), V((1, 0, 0)), 0.035, 0.006),
        (V((0.17, 0.45, 0.16)), V((-1, 0, 0)), 0.03, 0.005),
    ]

    def dent(p):
        for c, n, r, d in dents:
            p = p + n * d * math.exp(-((p - c).length / r) ** 2)
        return p

    tin = rbox(BOX_C, BOX, BOX_R, "paint", seg=4, mid=8).moved(dent)
    add("body", tin, "body")
    surf = Surface(tin)

    def band(y, half_height, thick, mat, off=0.0015):
        o = off
        path = rounded_rect_loop(BOX.x + 2 * o, BOX.z + 2 * o, BOX_R + o, lambda u, v: V((u, y, v)))
        add("body", tube(path, half_height, thick, sides=12, ref=(0, 1, 0), exp=4.0, closed=True, mat=mat), "body")

    # Cream stripe round the middle, riveted on, and the lid's rolled lip.
    band(0.385, 0.022, 0.0025, "cream")
    band(0.512, 0.0035, 0.0028, "iron", off=0.001)
    for s in (-1, 1):
        for z in (-0.19, -0.065, 0.065, 0.19):
            add("body", ellipsoid((0.174 * s, 0.385, z), (0.0065, 0.0065, 0.0065), "iron", lat=6, lon=10), "body")
        # Faded carnival badge: a star in a ring.
        fr = Frame(surf, (0.17 * s, 0.458, -0.07), (s, 0, 0))
        add("body", decal_fill(fr, star(0.034, 0.014), "cream", lift=0.0015, rings=2), "body", closed=False)
        ring = ellipse(0.045, 0.045, 28)
        add("body", decal_stroke(fr, ring[0:17], 0.008, "cream", lift=0.0015, smooth=2), "body", closed=False)
        add("body", decal_stroke(fr, ring[14:] + ring[:3], 0.008, "cream", lift=0.0015, smooth=2), "body",
            closed=False)

    def blotch(rx, ry, seed):
        return [(rx * math.cos(a) * (1 + 0.22 * math.sin(3 * a + seed)),
                 ry * math.sin(a) * (1 + 0.18 * math.cos(5 * a + seed)))
                for a in (2 * math.pi * k / 24 for k in range(24))]

    for guess, normal, up, rx, ry, seed in (
            ((0.17, 0.45, 0.165), (1, 0, 0), (0, 1, 0), 0.04, 0.026, 0.4),
            ((-0.17, 0.48, 0.12), (-1, 0, 0), (0, 1, 0), 0.03, 0.02, 2.1),
            ((0.08, 0.55, -0.2), (0, 1, 0), (0, 0, 1), 0.035, 0.022, 4.0),
            ((-0.1, 0.33, -0.24), (0, 0, -1), (0, 1, 0), 0.03, 0.018, 1.3)):
        fr = Frame(surf, guess, normal, up)
        add("body", decal_fill(fr, blotch(rx, ry, seed), "rust", lift=0.0008, rings=2), "body", closed=False)

    # Carry handle along the top, with a rubber grip.
    zc, a, b = -0.025, 0.07, 0.062

    def arc(t0, t1, n):
        return [V((0, 0.552 + b * math.sin(t), zc + a * math.cos(t)))
                for t in (lerp(t0, t1, k / n) for k in range(n + 1))]
    add("body", tube(arc(0.0, math.pi, 24), 0.0105, sides=12, start="round", end="round", cap=0.008,
                     mat="iron"), "body")
    add("body", tube(arc(math.pi / 2 - 0.62, math.pi / 2 + 0.62, 12), 0.0165, sides=14, start="round",
                     end="round", cap=0.01, mat="rubber"), "body")
    for z in (zc - a, zc + a):
        add("body", rbox((0, 0.553, z), (0.036, 0.012, 0.03), 0.005, "iron"), "body")

    # Hinges along the back of the lid and a brass clasp at the front.
    for s in (-1, 1):
        add("body", tube([(0.06 * s, 0.512, -0.247), (0.12 * s, 0.512, -0.247)], 0.009, sides=12,
                         start="round", end="round", cap=0.005, mat="iron"), "body")
    add("body", rbox((0, 0.49, 0.243), (0.05, 0.036, 0.012), 0.005, "brass"), "body")
    add("body", rbox((0, 0.512, 0.247), (0.024, 0.02, 0.008), 0.004, "brass"), "body")

    # Strap over the lid that holds the soup cans on.
    o, hx, cy = 0.003, BOX.x / 2, BOX_C.y + BOX.y / 2 - BOX_R
    strap = [V((-(hx + o), 0.47, -0.15))]
    for k in range(9):
        t = math.pi - (math.pi / 2) * k / 8
        strap.append(V((-(hx - BOX_R) + math.cos(t) * (BOX_R + o), cy + math.sin(t) * (BOX_R + o), -0.15)))
    for k in range(9):
        t = math.pi / 2 - (math.pi / 2) * k / 8
        strap.append(V(((hx - BOX_R) + math.cos(t) * (BOX_R + o), cy + math.sin(t) * (BOX_R + o), -0.15)))
    strap.append(V((hx + o, 0.47, -0.15)))
    add("body", tube(strap, 0.022, 0.003, sides=10, ref=(0, 0, 1), exp=4.0, mat="rubber"), "body")

    # Ribbed hose neck up into the TV, bending with his head.
    def hose_w(p):
        k = smoothstep(0.545, 0.585, p.y)
        return {"body": 1 - k, "head_look": k}
    add("body", tube(catmull([(0, 0.515, 0.165), (0, 0.55, 0.18), (0, 0.595, 0.2)], 16), 0.046, sides=20,
                     ref=(1, 0, 0), wave=lambda s, a: 1.0 + 0.1 * math.cos(2 * math.pi * s * 7), mat="iron"),
        hose_w)

    # Rubber grommet where the tail comes out.
    ring = [TAIL_ROOT + V((math.cos(t) * 0.019, math.sin(t) * 0.019, -0.004))
            for t in (2 * math.pi * k / 24 for k in range(24))]
    add("body", tube(ring, 0.006, sides=10, ref=(0, 0, 1), closed=True, mat="rubber"), "body")


def build_cans():
    for side, s in CANS.items():
        c, basis = can_centre(s), can_basis(s)

        def place(p, c=c, basis=basis):
            return c + basis @ p

        # Ribbed tin with rolled rims.
        rows = [(0, -0.06), (0.041, -0.06)]
        for k in range(25):
            y = lerp(-0.054, 0.054, k / 24)
            rows.append((0.0445 + 0.0011 * math.cos(2 * math.pi * (y + 0.054) / 0.012), y))
        rows += [(0.041, 0.06), (0, 0.06)]
        add("cans", lathe(rows, mat="chrome", sides=24).moved(place), "body")
        for y in (-0.057, 0.057):
            rim = [V((math.sin(t) * 0.045, y, math.cos(t) * 0.045)) for t in (2 * math.pi * k / 24 for k in range(24))]
            add("cans", tube(rim, 0.0042, sides=6, ref=(0, 1, 0), closed=True, mat="chrome").moved(place), "body")
        label, stripe = ("paint", "cream") if s > 0 else ("cream", "paint")
        add("cans", lathe([(0, -0.022), (0.0465, -0.022), (0.0465, 0.032), (0, 0.032)], mat=label,
                          sides=28).moved(place), "body")
        add("cans", lathe([(0, -0.001), (0.0472, -0.001), (0.0472, 0.011), (0, 0.011)], mat=stripe,
                          sides=28).moved(place), "body")
        # Flared nozzle, dark inside.
        nozzle = [(0, -0.074), (0.03, -0.074), (0.041, -0.082), (0.045, -0.082), (0.046, -0.079),
                  (0.036, -0.062), (0.033, -0.058), (0, -0.058)]
        add("cans", lathe(nozzle, mat=lambda k: "bezel" if k < 2 else "iron", sides=24).moved(place), "body")
        # The flame, shown only while he hovers.
        flame = [(0, -0.081), (0.037, -0.086), (0.034, -0.13), (0.021, -0.2), (0, -0.28)]
        add("jet_" + side, lathe(flame, mat="jet", sides=16).moved(place), "jet_" + side)


# --- Legs and tail ---------------------------------------------------------------

def build_legs():
    for name, s, z in LEGS:
        hip = V((0.12 * s, HIP_Y, z))

        def at(dy, hip=hip):
            return hip + V((0, dy, 0))

        add("body", ellipsoid(hip, (0.05, 0.05, 0.05), "chrome", lat=12, lon=20), name)
        if name == SPRING_LEG:
            add("spring", disc(at(-0.045), 0.045, 0.016, "iron", (0, 1, 0)), name)
            add("spring", helix(at(-0.155), 0.036, 0.011, 5.5, 0.2, "chrome"), name)
            add("spring", disc(at(-0.265), 0.045, 0.016, "iron", (0, 1, 0)), name)
            # Until he has the spring back: a length of rusty pipe, taped on.
            add("peg", lathe([(0, -0.03), (0.02, -0.03), (0.02, -0.265), (0, -0.265)], hip, "rust", sides=14), name)
            add("peg", lathe([(0, -0.1), (0.023, -0.1), (0.023, -0.135), (0, -0.135)], hip, "cream", sides=14), name)
        else:
            # Piston: an iron sleeve over a chrome rod.
            sleeve = [(0, -0.02), (0.04, -0.02), (0.044, -0.03), (0.044, -0.06), (0.041, -0.063), (0.041, -0.068),
                      (0.043, -0.071), (0.04, -0.15), (0.036, -0.156), (0, -0.156)]
            add("body", lathe(sleeve, hip, "iron", sides=20), name)
            add("body", lathe([(0, -0.152), (0.04, -0.152), (0.044, -0.158), (0.044, -0.166), (0.038, -0.17),
                               (0, -0.17)], hip, "chrome", sides=20), name)
            add("body", lathe([(0, -0.168), (0.021, -0.168), (0.021, -0.265), (0, -0.265)], hip, "chrome", sides=16),
                name)
        add("body", lathe([(0, -0.262), (0.026, -0.262), (0.028, -0.27), (0.026, -0.29), (0, -0.29)], hip, "iron",
                          sides=16), name)
        # Rubber paw: a flat sole and three toes pushed out at the front.
        def paw(u):
            y = u.y if u.y > -0.45 else -0.45 + (u.y + 0.45) * 0.12
            toes = 0.13 * smoothstep(0.25, 0.9, u.z) * math.cos(3 * math.pi * u.x) * max(0.0, 1 - abs(u.y) * 1.2)
            return V((u.x, y, u.z * (1 + toes)))
        add("body", ellipsoid((0.12 * s, 0.016, z + 0.014), (0.05, 0.034, 0.064), "rubber", lat=12, lon=24,
                              shape=paw), name)


def build_tail():
    # A frayed cable patched with tape, ending in a plug that sparks.
    w = chain(TAIL_BONES, "body", TAIL_ROOT, TAIL_SEGMENT)
    spine = catmull([TAIL_ROOT + V((0, 0, 0.015)), TAIL_ROOT + V((0, 0, -0.305))], 30)
    add("tail", tube(spine, 0.015, sides=12, ref=(1, 0, 0), mat="rubber"), w)
    tape = catmull([TAIL_ROOT + V((0, 0, -0.12)), TAIL_ROOT + V((0, 0, -0.148))], 4)
    add("tail", tube(tape, 0.0175, sides=12, ref=(1, 0, 0), wave=lambda s, a: 1.0 + 0.04 * math.sin(3 * a),
                     mat="cream"), w)
    boot = [PLUG + V((0, 0, 0.06)), PLUG + V((0, 0, 0.042)), PLUG + V((0, 0, 0.026))]
    add("tail", tube(boot, prof([(0, 0.016), (1, 0.022)]), sides=14, ref=(1, 0, 0), mat="rubber"), "plug")
    add("tail", rbox(PLUG, (0.05, 0.038, 0.055), 0.013, "iron", seg=3), "plug")
    for k in (-1, 0, 1):
        add("tail", rbox(PLUG + V((0, 0, k * 0.013)), (0.054, 0.042, 0.005), 0.0025, "iron"), "plug")
    for x in (-0.012, 0.012):
        add("tail", rbox(PLUG + V((x, 0, -0.04)), (0.006, 0.014, 0.032), 0.002, "brass"), "plug")


# --- Head ------------------------------------------------------------------------

def build_head():
    # Old TV in yellowed plastic, a little narrower at the back.
    c = HEAD + V((0, 0.1, 0.04))
    size = V((0.34, 0.27, 0.25))
    z0, z1 = c.z - size.z / 2, c.z + size.z / 2

    def taper(p):
        k = lerp(0.93, 1.0, (p.z - z0) / (z1 - z0))
        return V((c.x + (p.x - c.x) * k, p.y, p.z))

    casing = rbox(c, size, 0.045, "plastic", seg=4, mid=4).moved(taper)
    add("body", casing, "head_look")
    surf = Surface(casing)

    # The tube bulging out of the back, narrowing to the rear, with vents on top.
    zf, zb = c.z - 0.105, c.z - 0.205

    def narrow(p):
        k = lerp(1.0, 0.72, (zf - p.z) / (zf - zb))
        return V((c.x + (p.x - c.x) * k, c.y + (p.y - c.y) * k, p.z))
    bulge = rbox(V((c.x, c.y, (zf + zb) / 2)), (0.25, 0.2, zf - zb), 0.04, "plastic", seg=3, mid=2).moved(narrow)
    add("body", bulge, "head_look")
    top = Frame(Surface(bulge), c + V((0, 0.1, -0.16)), (0, 1, 0), up=(0, 0, 1))
    for v in (-0.027, -0.009, 0.009, 0.027):
        add("body", decal_stroke(top, [(-0.045, v), (0.045, v)], 0.008, "bezel", lift=0.0008), "head_look",
            closed=False)

    # Bezel round the screen; the screen itself is drawn in the game.
    o = 0.012
    z = SCREEN.z - 0.0045
    path = rounded_rect_loop(SCREEN_W + 2 * o, SCREEN_H + 2 * o, 0.03, lambda u, v: V((u, SCREEN.y + v, z)))
    add("body", tube(path, 0.01, 0.014, sides=12, ref=(0, 0, 1), exp=3.0, closed=True, mat="bezel"), "head_look")
    # Rubber dog nose under the screen.
    nose_c = V((0, SCREEN.y - SCREEN_H / 2 - o - 0.008, SCREEN.z + 0.01))

    def nose(u):
        return V((u.x * (1 + 0.28 * u.y), u.y, u.z * (0.8 if u.z < 0 else 1.0)))
    add("body", ellipsoid(nose_c, (0.032, 0.021, 0.02), "rubber", lat=10, lon=18, shape=nose), "head_look")

    # Speaker grille on his left, channel knobs on his right.
    grille = Frame(surf, HEAD + V((0.17, 0.09, 0.05)), (1, 0, 0))
    for i in range(4):
        for j in range(3):
            add("body", decal_fill(grille, ellipse(0.0048, 0.0048, 10, ((i - 1.5) * 0.019, (j - 1) * 0.019)),
                                   "bezel", lift=0.0008, rings=1), "head_look", closed=False)
    for y, r in ((0.15, 0.026), (0.08, 0.018)):
        fr = Frame(surf, HEAD + V((-0.17, y, 0.07)), (-1, 0, 0))
        add("body", disc(fr.o + fr.n * 0.007, r, 0.018, "bezel", fr.n), "head_look")
        add("body", rbox(fr.o + fr.n * 0.017 + fr.ey * r * 0.45, (0.004, r * 0.8, 0.004), 0.0015, "chrome"),
            "head_look")

    # Left ear: a radar dish on a mast, spun about its tilted axis.
    mast = [(0, -0.01), (0.02, -0.01), (0.02, 0.006), (0.013, 0.012), (0.011, 0.078), (0.016, 0.081), (0.016, 0.09),
            (0, 0.09)]
    add("body", lathe(mast, EAR, "iron", sides=16), "head_look")

    def tilt(p):
        return DISH + DISH_TILT @ p
    bowl = [(0, -0.004), (0.016, -0.004), (0.024, 0.004), (0.05, 0.014), (0.072, 0.026), (0.086, 0.037), (0.088, 0.041),
            (0.083, 0.042), (0.07, 0.034), (0.048, 0.025), (0.025, 0.019), (0, 0.017)]
    add("body", lathe(bowl, mat=lambda k: "chrome" if k <= 6 else "iron", sides=32).moved(tilt), "dish")
    for k in range(3):
        a = 2 * math.pi * k / 3
        foot = V((math.sin(a) * 0.06, 0.03, math.cos(a) * 0.06))
        add("body", tube([foot, V((0, 0.084, 0))], 0.0032, sides=8, mat="iron").moved(tilt), "dish")
    add("body", lathe([(0, 0.078), (0.01, 0.078), (0.011, 0.09), (0, 0.092)], mat="iron", sides=12).moved(tilt),
        "dish")
    add("body", ellipsoid((0, 0.1, 0), (0.012, 0.012, 0.012), "glow", lat=8, lon=12).moved(tilt), "dish")

    # Right ear: a bent flap of sheet metal on a bolt, rusty at the tip.
    spine = [FLAP + V((-0.014, 0.008, 0)), FLAP + V((-0.016, -0.06, 0.003)), FLAP + V((-0.024, -0.14, 0.006))]
    flap = tube(spine, prof([(0, 0.028), (0.35, 0.048), (0.8, 0.052), (1, 0.04)]), 0.0042, sides=14, ref=(0, 0, 1),
                exp=4.5, smooth=6, start="round", end="round", cap=0.03,
                mat=lambda s, a: "rust" if s > 0.88 else "paint")
    add("body", flap, "flap")
    add("body", disc(FLAP + V((-0.021, 0, 0)), 0.014, 0.008, "iron", (-1, 0, 0)), "flap")


def main():
    build_lunchbox()
    build_cans()
    build_legs()
    build_tail()
    build_head()
    BUD.export(OUT)


main()
