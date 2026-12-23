"""The Rigging (level 7, id `rigging`)."""
from levelgen import (BRASS, BULB, CREAM, Col, DUSK, Finish, IRON, NEON_PINK, RED, RUST, Ref, SIGNAL, Scene, TEAL, WOOD,
                      WOOD_DARK, basics, out_path)

OUT = out_path("rigging")
WALL = 4.6
UP = 3.4  # the gasbag decks
sc = Scene("Rigging")
subs = basics(sc, (0, 0.1, 5), (1.5, 0.1, 5.5), -40, lights=[
    ("StartLight", (0, 5, 3), Col(1, 0.85, 0.6), 1.2, 14),
    ("TopLight", (0, 9, -84), Col(1, 0.85, 0.6), 1.3, 14),
])

CANVAS_TOP = Col(0.9, 0.86, 0.76)
BAG = Col(0.62, 0.55, 0.48)

g = sc.group("Geometry")
# Start deck and the spar out over the clouds, with gusts across it.
sc.box("StartDeck", g, -5, 5, -1, 0, -3, 9, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("Spar", g, -0.8, 0.8, -0.6, 0, -21, -3, Finish.BOARDS, WOOD, WOOD_DARK)
# The bell deck, then an 11.2 m gap: Bud hovers it, Raff waits for the
# bridge that the bell brings down (his longest jump is 9.2 m).
sc.box("BellDeck", g, -4, 4, -1, 0, -27, -21, Finish.BOARDS, WOOD, WOOD_DARK)
sc.node("BellMast", "plat", g, (3.6, 3.75, -22.0), platform_shape=1, finish=Finish.IRON,
        size=(0.5, 7.5, 0.5), top_color=BRASS, side_color=IRON)
# The cart deck, below a 3.4 m ledge that Bud springs onto. The iron cart
# runs up a sloped rail from the deck to the ledge.
sc.box("CartDeck", g, -5, 5, -1, 0, -50, -38.2, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("Ledge", g, -5, 5, -1, UP, -62, -50, Finish.PAINTED, CANVAS_TOP, RED)
# The gasbag: a dark room with a mirror alcove, a slit and a sealed eye box
# in a cabinet (as in the Hall of Mirrors' gallery), roofed so a throw onto
# it can't look down into the box.
sc.box("BagFloor", g, -6.5, 6.5, -1, UP, -76, -62, Finish.PAINTED, BAG, RED)
sc.box("BagFrontL", g, -6.5, -1.7, UP, UP + WALL, -62.5, -62, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("BagFrontR", g, 1.7, 6.5, UP, UP + WALL, -62.5, -62, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("BagFrontLintel", g, -1.7, 1.7, UP + 3.6, UP + WALL, -62.5, -62, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("BagWallL", g, -6.5, -6, UP, UP + WALL, -76, -62.5, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("BagWallR", g, 6, 6.5, UP, UP + WALL, -76, -62.5, Finish.PAINTED, CANVAS_TOP, BAG)
ALCOVE = (0.1, 1.9, -68.8, -67.0)
SLIT = (1.9, 3.7, -68.125, -67.675)
BOX = (3.7, 5.5, -68.9, -67.3)
sc.solid("Cabinet", g, (-1.0, 6.0, -73.0, -67.0), [ALCOVE, SLIT, BOX], UP, UP + WALL,
         finish=Finish.PAINTED, top=CANVAS_TOP, side=DUSK)
sc.box("CabinetRoof", g, -1.0, 6.0, UP + WALL, UP + WALL + 0.3, -73.0, -67.0, Finish.PAINTED, CANVAS_TOP, DUSK)
# The top: walls 8.6 m high, since Bud springs from the 4.4 m throw ledge at
# the back. The gate between holds the last two switches.
TOP = UP + 8.6
sc.box("TopFloor", g, -6.5, 6.5, -1, UP, -92.5, -76, Finish.PAINTED, BAG, RED)
sc.box("DividerL", g, -6.5, -1.7, UP, TOP, -76.5, -76, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("DividerR", g, 1.7, 6.5, UP, TOP, -76.5, -76, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("DividerLintel", g, -1.7, 1.7, UP + WALL, TOP, -76.5, -76, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("TopWallL", g, -6.5, -6, UP, TOP, -92.5, -76.5, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("TopWallRA", g, 6, 6.5, UP, TOP, -92.5, -84.7, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("TopWallRB", g, 6, 6.5, UP, TOP, -81.3, -76.5, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("TopWallRLintel", g, 6, 6.5, UP + WALL, TOP, -84.7, -81.3, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("TopWallBack", g, -6.5, 6.5, UP, TOP, -93, -92.5, Finish.PAINTED, CANVAS_TOP, BAG)
sc.box("ThrowLedge", g, -6, 6, UP, UP + 4.4, -92.5, -86, Finish.PAINTED, CANVAS_TOP, RED)
sc.box("Gangway", g, 6.5, 18, UP - 1, UP, -84.5, -81.5, Finish.BOARDS, WOOD, WOOD_DARK)

sc.node("ResetZone", "respawn", "", (0, -7.5, -45), size=(120, 2, 160))
sc.node("BagDark", "dark", "", (0, UP - 1, -69), size=(13, 10, 14), darkness=0.85)

# --- Pieces --------------------------------------------------------------------
p = sc.group("Pieces")
bridge = sc.node("Bridge", "fold", p, (0, -0.15, -32.6), finish=Finish.BOARDS, size=(3, 0.3, 11.2),
                 top_color=WOOD, side_color=RED, start_folded=True, fold_time=1.1)
sc.node("Bell", "bell", p, (3.6, 7.2, -22.6), targets=[Ref(bridge)])
sc.node("Cart", "cart", p, (0, 0.3, -42.5), finish=Finish.IRON, size=(2.0, 0.6, 3.0),
        top_color=IRON, side_color=RUST, rail=(0, 2.8, -5.95))
gate3 = sc.node("BagGate", "gate", p, (0, UP, -76.25), width=3.4, height=WALL)
sc.node("Mirror", "mirror", p, (1.0, UP, -67.9), yaw=-45, turn_step=-45)
sc.node("Eye", "sensor", p, (4.7, UP, -67.9), yaw=-90, targets=[Ref(gate3)])
gate4 = sc.node("TopGate", "gate", p, (6.25, UP, -83), yaw=90, width=3.4, height=WALL,
                switches_needed=2)
sc.node("SlamPlate", "slamplate", p, (-3, UP, -80), targets=[Ref(gate4)])
sc.node("PawPlate", "paw", p, (0, UP + 4.4, -89), targets=[Ref(gate4)])
sc.node("Goal", "goal", "", (16, UP, -83))

# --- Gears ---------------------------------------------------------------------
gs = sc.group("Gears")
for name, pos, hidden in [
    ("Gear1", (0, 1, 3.5), False),
    ("Gear2Hidden", (-4, 0.9, 7.5), True),
    ("Gear3Crate", (3.8, 0.5, 6.5), False),
    ("Gear4Spar", (0, 1, -12), False),
    ("Gear5Bridge", (0, 1.2, -33), False),
    ("Gear6Hidden", (4, 0.9, -48.5), True),
    ("Gear7Cart", (0, 2.6, -45.5), False),
    ("Gear8Bag", (-4.5, UP + 1, -74), False),
    ("Gear9Ledge", (-4, UP + 5.3, -90), False),
    ("Gear10Gangway", (12, UP + 0.9, -83), False),
]:
    sc.node(name, "gear", gs, pos, hidden=hidden or None)
cr = sc.group("Crates")
sc.node("Crate1", "crate", cr, (3.8, 0, 6.5), yaw=-20, size=1.1, style=0)

# --- Hazards and lanterns ----------------------------------------------------------
hz = sc.group("Hazards")
sc.node("GustA", "gust", hz, (0, 1.6, -8), size=(8, 4, 4), direction=(1, 0, 0), strength=6.0,
        period=5.5)
sc.node("GustB", "gust", hz, (0, 1.6, -15.5), size=(8, 4, 4), direction=(-1, 0, 0),
        strength=6.0, period=5.5, phase=2.75)
sc.node("WindupCart", "windup", hz, (-3.5, 0, -40.5), patrol=(7, 0, 0), speed=1.8)
sc.node("CoilTop", "coil", hz, (2.5, UP, -79.5), radius=2.0, period=4.5)
sc.node("WindupTop", "windup", hz, (-4.5, UP, -84), patrol=(6, 0, 0), speed=1.6)
# Lanterns stand well back from ledges: their poles are 2.4 m, and either
# character standing on top of one could jump from there.
ln = sc.group("Lanterns")
sc.node("LanternBell", "checkpoint", ln, (-3.0, 0, -23))
sc.node("LanternCart", "checkpoint", ln, (-4.0, 0, -39.4))
sc.node("LanternLedge", "checkpoint", ln, (-4.0, UP, -52))
sc.node("LanternTop", "checkpoint", ln, (-4.5, UP, -77.8))

# --- Hints ---------------------------------------------------------------------
h = sc.group("Hints")
sc.node("BarkerIntro", "hint", h, (0, 1.5, 2), size=(10, 3, 2), once=True, duration=7.0,
        from_barker=True,
        text="Mind the ropes up there. Some of them are holding the fair up.")
sc.node("GustHint", "hint", h, (0, 1.5, -4), size=(4, 3, 2), once=True,
        text="The wind comes across the spar in gusts. The canvas flaps just before one.")
sc.node("BellHint", "hint", h, (0, 1.5, -25), size=(8, 3, 3), once=True,
        text="The bridge is up, and its bell's on the mast. Too high to reach, near enough to bark at.")
sc.node("CartHint", "hint", h, (0, 1.5, -46), size=(10, 3, 3), once=True,
        text="An iron cart at the foot of a rail up to the ledge. Bud can spring up there and pull it.")
sc.node("BarkerBag", "hint", h, (0, UP + 1.5, -63.5), size=(10, 3, 2), once=True, duration=6.0,
        from_barker=True,
        text="No naked flames in the gasbags. That includes the dog.")
sc.node("EyeHint", "hint", h, (0, UP + 1.5, -65.5), size=(10, 3, 2), once=True,
        text="An eye in a box, a slit, and a mirror in the alcove. Raff's punch turns it.")
sc.node("TopHint", "hint", h, (0, UP + 1.5, -78.5), size=(10, 3, 2), once=True,
        text="The gate takes two: a slam on the plate down here and a paw on the plate up on the ledge.")
sc.node("BarkerTop", "hint", h, (0, UP + 1.5, -82), size=(10, 3, 2), once=True, duration=6.0,
        from_barker=True,
        text="That's the Big Top past the gate. I'll see you both in the ring.")

# --- Decor ---------------------------------------------------------------------
d = sc.group("Decor")
sc.node("Sign", "sign", d, (-3.6, 0, -1.6), yaw=20, text="THE RIGGING", width=2.6,
        board_height=0.6, post_height=1.2, board_color=TEAL)
for i, (x, z) in enumerate([(-4.6, 8.6), (4.6, 8.6), (-3.6, -21.4), (-4.6, -38.6), (4.6, -38.6)]):
    sc.node("Mast%d" % (i + 1), "plat", d, (x, 5.5, z), platform_shape=1, finish=Finish.IRON,
            size=(0.4, 11, 0.4), top_color=BRASS, side_color=WOOD_DARK)
sc.node("LightsStart", "lights", d, (-4.6, 6.0, 8.6), end=(9.2, 0, 0), sag=1.2, pennants=True)
sc.node("RopeA", "lights", d, (-4.6, 9.0, 8.6), end=(1.0, 0, -30), sag=1.5,
        colors=[BULB, NEON_PINK])
sc.node("RopeB", "lights", d, (4.6, 9.0, 8.6), end=(-1.0, 0, -47.2), sag=2.0,
        colors=[BULB, Col(0.35, 0.95, 1.0)])
sc.node("Motes", "motes", d, (0, 6, -45), area=(20, 10, 100))

sky = sc.group("Sky")
sc.node("BigTop", "bigtop", sky, (42, -8, -105), yaw=-40, tent_radius=22, wheel_radius=12)
sc.node("Gasbag1", "balloon", sky, (-9, 16, -20), scale=2.2, colors=[CREAM, RED])
sc.node("Gasbag2", "balloon", sky, (10, 19, -55), scale=2.6, colors=[CREAM, TEAL])
sc.node("Gasbag3", "balloon", sky, (-11, 22, -88), scale=2.4, colors=[CREAM, SIGNAL])
sc.node("Cloud1", "cloud", sky, (-24, 4, -10), scale=1.6)
sc.node("Cloud2", "cloud", sky, (26, 8, -35), scale=1.4)
sc.node("Cloud3", "cloud", sky, (-20, 12, -70), scale=1.8)
sc.node("JunkWheel", "junk", sky, (16, 2, -20), kind=2, size=2.0, spin_speed=0.07, bob=0.3)

sc.write(OUT, subs)
print("wrote", OUT)
