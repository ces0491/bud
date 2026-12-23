"""The Ghost Train (level 5, id `ghost_train`)."""
from levelgen import (BRASS, BULB, CREAM, Col, Finish, INDIGO, NEON_PINK, RED, Ref, Scene, WOOD, WOOD_DARK, basics,
                      out_path)

OUT = out_path("ghost_train")
WALL = 4.6
TALL = 9.0
sc = Scene("GhostTrain")
subs = basics(sc, (0, 0.1, 5.5), (1.5, 0.1, 6), -40, lights=[
    ("StationLight", (0, 5, 2), Col(1, 0.8, 0.5), 1.3, 14),
    ("ExitLight", (0, 8, -89), Col(1, 0.85, 0.6), 1.2, 12),
])

PLY = Col(0.24, 0.2, 0.3)
PLY_TOP = Col(0.55, 0.5, 0.62)
FLOOR = Col(0.36, 0.3, 0.34)
GREEN = Col(0.3, 0.55, 0.36)

g = sc.group("Geometry")
# Station and the shed's front.
sc.box("StationFloor", g, -6, 6, -1, 0, -4, 9, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("FrontL", g, -8, -1.8, 0, 6, -4.6, -4.0, Finish.PAINTED, CREAM, INDIGO)
sc.box("FrontR", g, 1.8, 8, 0, 6, -4.6, -4.0, Finish.PAINTED, CREAM, INDIGO)
sc.box("FrontLintel", g, -1.8, 1.8, 3.6, 6, -4.6, -4.0, Finish.PAINTED, CREAM, INDIGO)
# Tunnel.
sc.box("TunnelFloor", g, -4, 4, -1, 0, -22, -4.6, Finish.STAGE, FLOOR, PLY)
sc.box("TunnelWallL", g, -4, -3.5, 0, WALL, -22, -4.6, Finish.PAINTED, PLY_TOP, PLY)
sc.box("TunnelWallR", g, 3.5, 4, 0, WALL, -22, -4.6, Finish.PAINTED, PLY_TOP, PLY)
# The ride: a 16 m drop between two landings, crossed by the ride car.
# Spring and hover would carry Bud 17 m, so a tall arch over the middle
# leaves only the car's headroom: a jump low enough to pass under it
# falls short.
sc.box("RideFrontL", g, -5.5, -3.5, 0, WALL, -22.5, -22, Finish.PAINTED, PLY_TOP, PLY)
sc.box("RideFrontR", g, 3.5, 5.5, 0, WALL, -22.5, -22, Finish.PAINTED, PLY_TOP, PLY)
sc.box("LandingA", g, -5, 5, -1, 0, -26, -22, Finish.STAGE, FLOOR, PLY)
sc.box("RideWallL", g, -5.5, -5, 0, WALL, -48, -22.5, Finish.PAINTED, PLY_TOP, PLY)
sc.box("RideWallR", g, 5, 5.5, 0, WALL, -48, -22.5, Finish.PAINTED, PLY_TOP, PLY)
sc.box("LandingB", g, -5, 5, -1, 0, -48, -42, Finish.STAGE, FLOOR, PLY)
sc.box("RideArch", g, -5, 5, 2.2, 8.0, -34.4, -33.6, Finish.PAINTED, PLY_TOP, INDIGO)
sc.box("ArchPostL", g, -5.5, -5, WALL, 8.0, -34.4, -33.6, Finish.PAINTED, PLY_TOP, INDIGO)
sc.box("ArchPostR", g, 5, 5.5, WALL, 8.0, -34.4, -33.6, Finish.PAINTED, PLY_TOP, INDIGO)
# Organ hall: tall walls, since Bud can spring from the loft.
sc.box("OrganFrontL", g, -8, -5, 0, TALL, -48.5, -48, Finish.PAINTED, PLY_TOP, PLY)
sc.box("OrganFrontR", g, 5, 8, 0, TALL, -48.5, -48, Finish.PAINTED, PLY_TOP, PLY)
sc.box("OrganFloor", g, -7.5, 7.5, -1, 0, -62.5, -48, Finish.STAGE, FLOOR, PLY)
sc.box("OrganWallL", g, -8, -7.5, 0, TALL, -62.5, -48.5, Finish.PAINTED, PLY_TOP, PLY)
sc.box("OrganWallR", g, 7.5, 8, 0, TALL, -62.5, -48.5, Finish.PAINTED, PLY_TOP, PLY)
sc.box("Loft", g, -7.5, -2.5, 0, 3.4, -62, -48.5, Finish.STAGE, WOOD, RED)
sc.box("OrganConsole", g, -7.5, -6.3, 3.4, 4.3, -56.4, -53.6, Finish.PAINTED, WOOD, RED)
sc.box("OrganBackL", g, -8, 1.3, 0, TALL, -62.5, -62, Finish.PAINTED, PLY_TOP, PLY)
sc.box("OrganBackR", g, 4.7, 8, 0, TALL, -62.5, -62, Finish.PAINTED, PLY_TOP, PLY)
sc.box("OrganLintel", g, 1.3, 4.7, WALL, TALL, -62.5, -62, Finish.PAINTED, PLY_TOP, PLY)
# Organ pipes on the loft, taller than the walls so their tops are out of reach.
for i, (z, h) in enumerate([(-50, 8.6), (-51.2, 9.4), (-52.4, 10.2), (-53.6, 11.0), (-54.8, 11.6),
                            (-56.0, 11.0), (-57.2, 10.2), (-58.4, 9.4), (-59.6, 8.6)]):
    sc.node("Pipe%d" % (i + 1), "plat", g, (-7.0, 3.4 + h / 2, z), platform_shape=1, finish=Finish.IRON,
            size=(0.7, h, 0.7), top_color=BRASS, side_color=BRASS)
# Glass hall, with a glass-fronted booth and a bell in a glass case.
sc.box("GlassFloor", g, -6.5, 6.5, -1, 0, -80, -62.5, Finish.STAGE, FLOOR, PLY)
sc.box("GlassWallL", g, -6.5, -6, 0, WALL, -80, -62.5, Finish.PAINTED, PLY_TOP, PLY)
sc.box("GlassWallR", g, 6, 6.5, 0, WALL, -80, -62.5, Finish.PAINTED, PLY_TOP, PLY)
sc.box("BoothSideA", g, -6, -3.6, 0, WALL, -65.2, -65.0, Finish.PAINTED, PLY_TOP, GREEN)
sc.box("BoothSideB", g, -6, -3.6, 0, WALL, -68.2, -68.0, Finish.PAINTED, PLY_TOP, GREEN)
sc.box("BoothLintel", g, -3.8, -3.6, 2.6, WALL, -68.0, -65.2, Finish.PAINTED, PLY_TOP, GREEN)
sc.box("Attic", g, -6.5, 6.5, 0, 4.3, -86, -80, Finish.STAGE, WOOD, PLY)
sc.box("GableL", g, -6.5, -5, 4.3, 8.5, -80.5, -80, Finish.PAINTED, PLY_TOP, PLY)
sc.box("GableR", g, -2, 6.5, 4.3, 8.5, -80.5, -80, Finish.PAINTED, PLY_TOP, PLY)
sc.box("BellCaseFloor", g, 1.4, 3.6, 5.4, 5.6, -80, -79.3, Finish.PAINTED, PLY_TOP, RED)
sc.box("BellCaseL", g, 1.4, 1.5, 5.6, 8.0, -80, -79.3, Finish.PAINTED, PLY_TOP, RED)
sc.box("BellCaseR", g, 3.5, 3.6, 5.6, 8.0, -80, -79.3, Finish.PAINTED, PLY_TOP, RED)
sc.box("BellCaseTop", g, 1.4, 3.6, 8.0, 8.2, -80, -79.3, Finish.PAINTED, PLY_TOP, RED)
sc.box("ExitDeck", g, -4, 4, 3.3, 4.3, -92, -86, Finish.BOARDS, WOOD, WOOD_DARK)

sc.node("ResetZone", "respawn", "", (0, -7.5, -40), size=(120, 2, 160))
# The bell case and the gable stay out of the dark, so the bell can be seen
# from across the hall.
sc.node("ShedDark", "dark", "", (0, -1, -41.95), size=(16.4, 10, 74.5), darkness=0.85)

# --- Pieces --------------------------------------------------------------------
p = sc.group("Pieces")
car = sc.node("Car", "move", p, (0, -0.25, -27.6), finish=Finish.PAINTED, size=(3, 0.5, 3),
              top_color=CREAM, side_color=RED, offset=(0, 0, -12.8), period=8.0, dwell=1.5,
              active=False)
sc.node("CarGhost", "ghost", car, (0, 0.25, -0.9), period=4.0, up_time=1.2, phase=0.5)
sc.node("StartPlate", "slamplate", p, (-3, 0, -24), targets=[Ref(car)])
organ_ghosts = []
for i, (x, z, ph) in enumerate([(1.0, -52.5, 0.0), (4.0, -55.5, 1.2), (0.5, -58.5, 2.4)]):
    organ_ghosts.append(sc.node("OrganGhost%d" % (i + 1), "ghost", p, (x, 0, z), period=3.6, phase=ph))
sc.node("Speaker", "part", p, (-5.0, 3.85, -55), part_id="speaker",
        stops=[Ref(x) for x in organ_ghosts])
sc.node("GlassDoor", "glass", p, (3.0, 0, -62.25), size=(3.4, WALL))
sc.node("BoothGlass", "glass", p, (-3.7, 0, -66.6), yaw=90, size=(2.8, 2.6))
ladder = sc.node("Ladder", "fold", p, (-3.5, 4.15, -76.0), yaw=180, finish=Finish.BOARDS,
                 size=(3.0, 0.3, 8.0), top_color=WOOD, side_color=PLY, rest_angle=-32.5,
                 start_folded=True, fold_time=1.2)
sc.node("Bell", "bell", p, (2.5, 7.8, -79.8), targets=[Ref(ladder)])
sc.node("BellGlass", "glass", p, (2.5, 5.6, -79.35), size=(2.0, 2.4))
sc.node("Goal", "goal", "", (0, 4.3, -89.5))

# --- Gears ---------------------------------------------------------------------
gs = sc.group("Gears")
for name, pos, hidden in [
    ("Gear1", (0, 1, 3), False),
    ("Gear2Hidden", (-4.5, 0.9, 6.5), True),
    ("Gear3Crate", (4.4, 0.5, 5.5), False),
    ("Gear4Tunnel", (-2.8, 1, -15.5), False),
    ("Gear5Hidden", (2.8, 0.9, -20.5), True),
    ("Gear6Drop", (0, 1.4, -30), False),
    ("Gear7Landing", (-4.2, 1, -47.2), False),
    ("Gear8Loft", (-4.0, 4.4, -50.5), False),
    ("Gear9Hidden", (6.6, 0.9, -61), True),
    ("Gear10Booth", (-4.9, 1.0, -66.6), False),
]:
    sc.node(name, "gear", gs, pos, hidden=hidden or None)
cr = sc.group("Crates")
sc.node("Crate1", "crate", cr, (4.4, 0, 5.5), yaw=-15, size=1.1, style=2)

# --- Hazards and lanterns ----------------------------------------------------------
hz = sc.group("Hazards")
sc.node("GhostStation", "ghost", hz, (3.0, 0, 1.0), period=3.5)
for i, (x, z, ph) in enumerate([(-2.2, -9, 0.0), (0, -9, 1.2), (2.2, -9, 2.4),
                                (-1.1, -13.5, 0.6), (1.1, -13.5, 1.8),
                                (-2.2, -18, 2.0), (0, -18, 0.8), (2.2, -18, 0.0)]):
    sc.node("GhostTunnel%d" % (i + 1), "ghost", hz, (x, 0, z), period=3.5, phase=ph)
sc.node("GhostLanding", "ghost", hz, (2.5, 0, -45.5), period=3.2, phase=1.0)
sc.node("WindupGlass", "windup", hz, (-4.5, 0, -71), patrol=(9, 0, 0), speed=1.8)
ln = sc.group("Lanterns")
sc.node("LanternTunnel", "checkpoint", ln, (2.0, 0, -6))
sc.node("LanternRide", "checkpoint", ln, (3.2, 0, -23.6))
sc.node("LanternLanding", "checkpoint", ln, (-3.2, 0, -43.5))
sc.node("LanternOrgan", "checkpoint", ln, (6.2, 0, -50))
sc.node("LanternGlass", "checkpoint", ln, (4.2, 0, -64.2))

# --- Hints ---------------------------------------------------------------------
h = sc.group("Hints")
sc.node("BarkerIntro", "hint", h, (0, 1.5, 3), size=(12, 3, 2), once=True, duration=7.0,
        from_barker=True,
        text="Welcome aboard the Ghost Train. It's been switched on specially, and it doesn't switch off.")
sc.node("GhostHint", "hint", h, (0, 1.5, 0.5), size=(12, 3, 1.5), once=True,
        text="Something under the boards is rattling. Raff's punch lays a ghost flat for a few seconds.")
sc.node("RideHint", "hint", h, (0, 1.5, -23.2), size=(10, 3, 2), once=True,
        text="The ride's start plate is stiff. A slam from Raff would shift it. "
        "Ride at the back of the car, away from its ghost.")
sc.node("OrganHint", "hint", h, (0, 1.5, -50), size=(14, 3, 2), once=True,
        text="Somebody's playing the organ up on the loft. Too high for Raff. Bud's spring would do it.")
sc.node("BellHint", "hint", h, (0, 1.5, -66), size=(12, 3, 2), once=True, needs_part="speaker",
        text="A bell in a glass case, by the attic door. One bark for the glass, one for the bell.")
sc.node("BarkerGlass", "hint", h, (0, 1.5, -72), size=(12, 3, 2), once=True, duration=6.0,
        from_barker=True, needs_part="speaker",
        text="That glass came from the Hall of Mirrors. You'll be paying for the Hall of Mirrors as well.")

# --- Decor ---------------------------------------------------------------------
d = sc.group("Decor")
sc.node("Sign", "sign", d, (0, 4.3, -3.75), text="GHOST TRAIN", width=4.0, board_height=0.8,
        post_height=0.1, board_color=INDIGO)
sc.node("TicketSign", "sign", d, (-4.2, 0, 1.0), yaw=25, text="ONE WAY ONLY", width=2.2,
        board_height=0.55, post_height=1.1, board_color=RED)
sc.node("ArchSign", "sign", d, (0, 4.8, -33.35), text="NO REFUNDS", width=3.0,
        board_height=0.7, post_height=0.1, board_color=RED)
sc.node("NoReturnSign", "sign", d, (3.6, 0, -46.8), yaw=-35, text="NO RETURN", width=1.8,
        board_height=0.5, post_height=1.0, board_color=RED)
for name, pos, light in [("LampL", (-5, 0, 7), True), ("LampR", (5, 0, 7), False),
                         ("LampDoorL", (-5, 0, -2.6), False), ("LampDoorR", (5, 0, -2.6), True)]:
    sc.node(name, "lamp", d, pos, light=light or None)
sc.node("LightsStation", "lights", d, (-5, 2.55, 7), end=(10, 0, 0), sag=0.6, pennants=True)
sc.node("LightsTunnelA", "lights", d, (-3.5, 3.8, -8), end=(7, 0, 0), sag=0.6,
        colors=[Col(0.35, 0.95, 1.0), NEON_PINK])
sc.node("LightsTunnelB", "lights", d, (-3.5, 3.8, -16), end=(7, 0, 0), sag=0.6,
        colors=[NEON_PINK, Col(0.35, 0.95, 1.0)])
sc.node("LightsRide", "lights", d, (-5, 3.8, -34), end=(10, 0, 0), sag=1.2,
        colors=[BULB, NEON_PINK])
sc.node("LightsOrgan", "lights", d, (-2.5, 6.5, -55), end=(10, 0, 0), sag=1.0,
        colors=[BULB, Col(0.35, 0.95, 1.0)])
sc.node("TentA", "tent", d, (-4.4, 0, 4.4), yaw=20, radius=1.0, stripe_a=INDIGO)
sc.node("Motes", "motes", d, (0, 3, -42), area=(14, 5, 76), ember_color=Col(0.6, 1.0, 0.75))

sky = sc.group("Sky")
sc.node("BigTop", "bigtop", sky, (30, -5, -160), yaw=-15, tent_radius=18, wheel_radius=14)
sc.node("Cloud1", "cloud", sky, (-20, 10, -20), scale=1.4)
sc.node("Cloud2", "cloud", sky, (22, 8, -60), scale=1.3)
sc.node("Cloud3", "cloud", sky, (-18, 6, -90), scale=1.6)
sc.node("Balloon", "balloon", sky, (-14, 9, 4), colors=[GREEN, CREAM])
sc.node("JunkBarrel", "junk", sky, (12, -3, -15), kind=1, size=2.4, spin_speed=0.05, bob=0.3)

sc.write(OUT, subs)
print("wrote", OUT)
