"""The Hall of Mirrors (level 4, id `mirrors`)."""
from levelgen import (BRASS, CREAM, Col, DUSK, Finish, INDIGO, IRON, RED, Ref, Scene, TEAL, WOOD, WOOD_DARK, basics,
                      out_path)

OUT = out_path("mirrors")
WALL = 4.6
sc = Scene("Mirrors")
subs = basics(sc, (0, 0.1, 5.5), (1.5, 0.1, 6), -30, lights=[
    ("FrontLight", (0, 5, 3), Col(1, 0.8, 0.5), 1.3, 14),
])

HALL_TOP = Col(0.93, 0.86, 0.7)
HALL_SIDE = Col(0.28, 0.22, 0.46)
FLOOR_TOP = Col(0.5, 0.33, 0.22)

# --- Geometry --------------------------------------------------------------------
g = sc.group("Geometry")
# Front boardwalk and the facade.
sc.box("FrontFloor", g, -7, 7, -1, 0, -3, 9, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("FacadeL", g, -9.5, -1.7, 0, 6, -3.6, -3.0, Finish.PAINTED, CREAM, RED)
sc.box("FacadeR", g, 1.7, 9.5, 0, 6, -3.6, -3.0, Finish.PAINTED, CREAM, RED)
sc.box("Lintel", g, -1.7, 1.7, 3.4, 6, -3.6, -3.0, Finish.PAINTED, CREAM, RED)
# Foyer.
sc.box("FoyerFloor", g, -9.5, 9.5, -1, 0, -13.5, -3.6, Finish.STAGE, FLOOR_TOP, RED)
sc.box("FoyerWallL", g, -9.5, -9.0, 0, WALL, -13.0, -3.6, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("FoyerWallR", g, 9.0, 9.5, 0, WALL, -13.0, -3.6, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("FoyerBackL", g, -9.5, -1.7, 0, WALL, -13.5, -13.0, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("FoyerBackR", g, 1.7, 9.5, 0, WALL, -13.5, -13.0, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("Lantern", g, -0.8, 0.8, 0, 1.0, -8.8, -7.2, Finish.IRON, BRASS, IRON)
# Gallery: the right-back block holds an alcove with a mirror, a slit from the
# alcove's side to a sealed box, and the eye inside the box.
sc.box("GalleryFloor", g, -9.5, 9.5, -1, 0, -32, -13.5, Finish.STAGE, FLOOR_TOP, RED)
sc.box("GalleryWallL", g, -9.5, -9.0, 0, WALL, -31.5, -13.5, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("GalleryWallR", g, 9.0, 9.5, 0, WALL, -31.5, -13.5, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("GalleryBackL", g, -9.5, -5.7, 0, WALL, -32, -31.5, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("GalleryBackR", g, -2.3, 9.5, 0, WALL, -32, -31.5, Finish.PAINTED, HALL_TOP, HALL_SIDE)
ALCOVE = (3.1, 4.9, -27.3, -25.5)
SLIT = (4.9, 6.7, -26.625, -26.175)
BOX = (6.7, 8.5, -27.4, -25.8)
sc.solid("Cabinet", g, (2.0, 9.0, -31.5, -25.5), [ALCOVE, SLIT, BOX], 0, WALL,
         finish=Finish.PAINTED, top=HALL_TOP, side=DUSK)
# Fold room: a gap whose bridge has folded itself up into the gap in a wall
# on the far side, then the stage in front of the balcony. The gap is 10.2 m:
# Raff's longest double jump measures 9.2 m (_test_reach()).
sc.box("FoldFloor", g, -9.5, 9.5, -1, 0, -36.3, -32, Finish.STAGE, FLOOR_TOP, RED)
sc.box("FoldWallL", g, -9.5, -9.0, 0, WALL, -36.3, -32, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("FoldWallR", g, 9.0, 9.5, 0, WALL, -36.3, -32, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("StageFloor", g, -9.5, 9.5, -1, 0, -60, -46.5, Finish.STAGE, FLOOR_TOP, RED)
sc.box("ProsceniumL", g, -9.5, -5.6, 0, WALL, -46.5, -46.0, Finish.PAINTED, HALL_TOP, RED)
sc.box("ProsceniumR", g, -2.4, 9.5, 0, WALL, -46.5, -46.0, Finish.PAINTED, HALL_TOP, RED)
sc.box("StageWallL", g, -9.5, -9.0, 0, WALL, -60, -46.5, Finish.PAINTED, HALL_TOP, HALL_SIDE)
sc.box("StageWallR", g, 9.0, 9.5, 0, WALL, -60, -46.5, Finish.PAINTED, HALL_TOP, HALL_SIDE)
# The balcony: a block 4.3 m high, with two alcoves joined by a slit in its
# front, a slit from the left alcove back to a sealed box with the last eye,
# all under a roof at 2.6 m.
BAL = 4.3
P3 = (3.2, 5.0, -61.8, -60.0)
ALLEY = (-2.2, 3.2, -61.125, -60.675)
P4 = (-4.0, -2.2, -61.8, -60.0)
T4 = (-3.325, -2.875, -63.6, -61.8)
L4 = (-4.0, -2.2, -65.4, -63.6)
sc.solid("Balcony", g, (-9.5, 9.5, -68, -60), [P3, ALLEY, P4, T4, L4], 0, 2.6,
         finish=Finish.PAINTED, top=HALL_TOP, side=HALL_SIDE)
sc.box("BalconyTop", g, -9.5, 9.5, 2.6, BAL, -68, -60, Finish.STAGE, FLOOR_TOP, HALL_SIDE)

sc.node("ResetZone", "respawn", "", (0, -7.5, -30), size=(120, 2, 150))
sc.node("HallDark", "dark", "", (0, -1, -36), size=(19.6, 10, 64.6),
        darkness=0.0, darkness_after=0.85)

# --- Pieces --------------------------------------------------------------------
p = sc.group("Pieces")
lamp = sc.node("Lamp", "part", p, (0, 1.45, -8), part_id="lamp", stops=[Ref("HallDark")])
gate1 = sc.node("Gate1", "gate", p, (0, 0, -13.25), width=3.4, height=WALL)
sc.node("Eye1", "sensor", p, (4.2, 0, -12.65), targets=[Ref(gate1)])
# Gallery: two punches turn the alcove mirror from -45 to 45 degrees.
sc.node("AlcoveMirror", "mirror", p, (4.0, 0, -26.4), yaw=-45, turn_step=-45.0)
gate2 = sc.node("Gate2", "gate", p, (-4, 0, -31.75), width=3.4, height=WALL)
sc.node("Eye2", "sensor", p, (7.7, 0, -26.4), yaw=-90, targets=[Ref(gate2)])
# Fold room: the bridge folds down once the eye on the near edge is lit; it
# stands mirror side out until then.
bridge = sc.node("Bridge", "fold", p, (-4, -0.15, -41.15), yaw=180, finish=Finish.PAINTED,
                 size=(3.2, 0.3, 10.1), top_color=CREAM, side_color=RED,
                 start_folded=True, mirror=True, mirror_underside=True, fold_time=1.1)
sc.node("Eye3", "sensor", p, (-1.0, 0, -35.9), yaw=180, targets=[Ref(bridge)])
# Stage: two alcove mirrors, each two punches from where they need to be.
sc.node("RightMirror", "mirror", p, (4.1, 0, -60.9), yaw=45)
sc.node("LeftMirror", "mirror", p, (-3.1, 0, -60.9), yaw=45, turn_step=-45.0)
# The ramp to the balcony stands folded up on its edge until the last eye
# is lit, then folds down to 32.5 degrees.
ramp = sc.node("Ramp", "fold", p, (-7.0, BAL - 0.15, -56.0), yaw=180, finish=Finish.BOARDS,
               size=(3.0, 0.3, 8.0), top_color=WOOD, side_color=TEAL, rest_angle=-32.5,
               start_folded=True, fold_time=1.2)
sc.node("Eye4", "sensor", p, (-3.1, 0, -64.8), targets=[Ref(ramp)])
sc.node("Goal", "goal", "", (0, BAL, -64.5))

# --- Gears ---------------------------------------------------------------------
gs = sc.group("Gears")
for name, pos, hidden in [
    ("Gear1", (0, 1, 2), False),
    ("Gear2Crate", (4.5, 0.5, -0.5), False),
    ("Gear3Hidden", (-5.5, 0.9, 6.5), True),
    ("Gear4Foyer", (-5.5, 1, -6), False),
    ("Gear5Hidden", (5.5, 0.9, -5.5), True),
    ("Gear6Mirrors", (-8.0, 1, -29.5), False),
    ("Gear7Gallery", (7.6, 1, -17), False),
    ("Gear8Bridge", (-4, 1.2, -41.5), False),
    ("Gear9Stage", (7.5, 1, -57), False),
    ("Gear10Balcony", (7.5, BAL + 1, -66), False),
]:
    sc.node(name, "gear", gs, pos, hidden=hidden or None)
cr = sc.group("Crates")
sc.node("Crate1", "crate", cr, (4.5, 0, -0.5), yaw=12, size=1.1, style=1)

# --- Hazards and lanterns ----------------------------------------------------------
hz = sc.group("Hazards")
sc.node("WindupFront", "windup", hz, (-3.5, 0, 0.5), patrol=(7, 0, 0))
sc.node("WindupGallery", "windup", hz, (-7, 0, -19), patrol=(7.5, 0, 0))
sc.node("CoilStage", "coil", hz, (0.5, 0, -53), phase=1.5)
sc.node("WindupStage", "windup", hz, (-7, 0, -56), patrol=(5, 0, 0), speed=1.6)
ln = sc.group("Lanterns")
sc.node("LanternFoyer", "checkpoint", ln, (-5, 0, -11))
sc.node("LanternGallery", "checkpoint", ln, (6.8, 0, -15.2))
sc.node("LanternFold", "checkpoint", ln, (6.5, 0, -34))
sc.node("LanternStage", "checkpoint", ln, (6.5, 0, -48.5))

# --- Hints ---------------------------------------------------------------------
h = sc.group("Hints")
sc.node("BarkerIntro", "hint", h, (0, 1.5, 3.2), size=(14, 3, 2), once=True, duration=7.0,
        from_barker=True,
        text="The Hall of Mirrors is closed for packing. Anyone still inside gets folded with it.")
sc.node("EyeHint", "hint", h, (0, 1.5, -10.5), size=(14, 3, 3), once=True, needs_part="lamp",
        text="The brass eye by the gate wants light. As Bud, face it.")
sc.node("WindupHint", "hint", h, (0, 1.5, -15.5), size=(17, 3, 2), once=True, needs_part="lamp",
        text="Wind-ups don't need the lights on. Their eyes show where they are.")
sc.node("AlcoveHint", "hint", h, (4, 1.5, -22), size=(9, 3, 2.5), once=True, needs_part="lamp",
        text="The alcove has a slit in its side wall. Raff's punch turns the mirror in front of it.")
sc.node("BridgeHint", "hint", h, (0, 1.5, -34.5), size=(17, 3, 2), once=True,
        text="The bridge has folded itself up, mirror side out. There's an eye on this edge of the gap.")
sc.node("BarkerStage", "hint", h, (0, 1.5, -48.5), size=(17, 3, 2), once=True, duration=6.0,
        from_barker=True,
        text="Every stall on the Stormfair folds flat in under a minute. Mind your fingers.")
sc.node("RampHint", "hint", h, (0, 1.5, -56.5), size=(17, 3, 2), once=True,
        text="Two alcoves with a slit between them, and an eye somewhere behind. It works the ramp.")

# --- Decor ---------------------------------------------------------------------
d = sc.group("Decor")
sc.node("Sign", "sign", d, (0, 3.75, -2.7), text="HALL OF MIRRORS", width=4.4,
        board_height=0.8, post_height=0.1, board_color=INDIGO)
sc.node("LanternSign", "sign", d, (-2.4, 0, -7.4), yaw=25, text="MAGIC LANTERN", width=2.2,
        board_height=0.55, post_height=1.1)
sc.node("WaySign", "sign", d, (-6.2, 0, -33.6), yaw=60, text="THIS WAY UP", width=2.0,
        board_height=0.5, post_height=1.0, board_color=TEAL)
for name, pos, yaw in [("FunMirrorL", (-3.0, 0, -2.4), 15), ("FunMirrorR", (3.0, 0, -2.4), -15),
                       ("HallMirror1", (-6.5, 0, -16.5), 35), ("HallMirror2", (-8.3, 0, -24), 90),
                       ("HallMirror3", (-5.5, 0, -28.5), 20), ("HallMirror4", (-1.5, 0, -21.5), -25)]:
    sc.node(name, "mirror", d, pos, yaw=yaw, fixed=True)
for name, pos, light in [("LampFrontL", (-5.8, 0, 6.5), True), ("LampFrontR", (5.8, 0, 6.5), False),
                         ("LampDoorL", (-5.8, 0, -1.6), False), ("LampDoorR", (5.8, 0, -1.6), True)]:
    sc.node(name, "lamp", d, pos, light=light or None)
sc.node("LightsFront", "lights", d, (-5.8, 2.55, 6.5), end=(11.6, 0, 0), sag=0.6, pennants=True)
sc.node("LightsDoor", "lights", d, (-5.8, 2.55, -1.6), end=(11.6, 0, 0), sag=0.5)
# No string of lights inside the foyer. It's open to the sky and 4.6 m high,
# so the camera passes through whatever height one hangs at, at some tilt,
# and the wire and bulbs then fill the screen.
sc.node("TentA", "tent", d, (-5.4, 0, 3.0), yaw=30, radius=1.1, stripe_a=TEAL)
sc.node("TentB", "tent", d, (5.6, 0, 3.5), yaw=-20, radius=1.0, stripe_a=Col(0.19, 0.16, 0.36))
sc.node("Motes", "motes", d, (0, 3, -34), area=(18, 5, 60))

sky = sc.group("Sky")
sc.node("BigTop", "bigtop", sky, (-26, -5, -150), yaw=20, tent_radius=18, wheel_radius=14)
sc.node("Cloud1", "cloud", sky, (-22, 11, -30), scale=1.4)
sc.node("Cloud2", "cloud", sky, (24, 9, -12), scale=1.2)
sc.node("Cloud3", "cloud", sky, (20, 7, -70), scale=1.6)
sc.node("Balloon", "balloon", sky, (16, 10, 2), colors=[INDIGO, CREAM])
sc.node("JunkCrate", "junk", sky, (-13, -2.5, -10), size=2.2, spin_speed=0.05, bob=0.3)
sc.node("JunkWheel", "junk", sky, (13, 5, -45), kind=2, size=1.2, spin_speed=0.2, bob=0.2)

sc.write(OUT, subs)
print("wrote", OUT)
