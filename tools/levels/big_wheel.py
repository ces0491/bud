"""The Big Wheel (level 6, id `big_wheel`)."""
from levelgen import CREAM, Col, Finish, IRON, RED, RUST, Ref, SIGNAL, Scene, TEAL, WOOD, WOOD_DARK, basics, out_path

OUT = out_path("big_wheel")
sc = Scene("BigWheel")
subs = basics(sc, (0, 0.1, 6), (1.5, 0.1, 6.5), -30, lights=[
    ("PlazaLight", (0, 5, 3), Col(1, 0.85, 0.6), 1.2, 14),
    ("TowerLight", (14, 22, -17), Col(1, 0.85, 0.6), 1.2, 12),
])

g = sc.group("Geometry")
# The plaza and the walkway out to the boarding pier in front of the wheel.
sc.box("Plaza", g, -8, 8, -1, 0, -3, 10, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("Walkway", g, -2.5, 2.5, -1, 0, -20.95, -3, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("WheelBase", g, -9, 9, -2, -1, -26, -21.05, Finish.STAGE, IRON, RUST)
# The top deck, in front of the gondola at the top of the wheel. Nothing
# reaches it but the wheel. Gondolas pass behind it and never under it.
sc.box("Deck", g, -3, 3, 13.5, 14.0, -20.95, -15.5, Finish.BOARDS, WOOD, RED)
sc.box("DeckRailS", g, -3, 3, 14.0, 15.1, -15.5, -15.2, Finish.PAINTED, CREAM, RED)
sc.box("DeckRailW", g, -3.3, -3, 14.0, 15.1, -20.95, -15.2, Finish.PAINTED, CREAM, RED)
# The gantry east to the drive tower, whose top is 4.4 m up: too high for
# Bud's spring (3.8 m), so Raff throws him.
sc.box("Gantry", g, 3, 8, 13.5, 14.0, -19.5, -16.5, Finish.BOARDS, WOOD, RED)
sc.box("Tower", g, 11, 17, 10, 18.4, -21, -14, Finish.PAINTED, CREAM, RED)
sc.box("MotorHouse", g, 14.2, 17, 18.4, 21.4, -21, -18.6, Finish.PAINTED, IRON, TEAL)
# The way out: a 10.4 m gap to a ledge 2.6 m higher, crossed on an iron cart
# that Bud pulls over from the far side. From the cart's far end the ledge is
# still 7.3 m off and 2.6 m up, beyond Raff (_test_reach()).
sc.box("Exit", g, 27.4, 33, 17, 21.0, -21, -14, Finish.PAINTED, CREAM, TEAL)
# The flag waits in a roofed ticket booth behind a gate that only Raff's slam
# opens, since one character at the goal ends the level: without it Bud could
# spring over from the tower alone and skip the lift and the cart.
BOOTH_TOP = 21.0 + 4.6
sc.box("BoothBack", g, 32.6, 33, 21.0, BOOTH_TOP, -19.6, -15.4, Finish.PAINTED, CREAM, RED)
sc.box("BoothSideL", g, 30, 32.6, 21.0, BOOTH_TOP, -19.6, -19.2, Finish.PAINTED, CREAM, RED)
sc.box("BoothSideR", g, 30, 32.6, 21.0, BOOTH_TOP, -15.8, -15.4, Finish.PAINTED, CREAM, RED)
sc.box("BoothLintel", g, 30, 30.4, 23.2, BOOTH_TOP, -19.2, -15.8, Finish.PAINTED, CREAM, RED)
sc.box("BoothRoof", g, 29.8, 33.2, BOOTH_TOP, BOOTH_TOP + 0.3, -19.8, -15.2, Finish.PAINTED, RED, CREAM)

sc.node("ResetZone", "respawn", "", (8, -7.5, -10), size=(140, 2, 120))

# --- Pieces --------------------------------------------------------------------
p = sc.group("Pieces")
wheel = sc.node("Wheel", "wheel", p, (0, 8.4, -22), radius=7.0, gondolas=8, period=26.0,
                ground_depth=9.4)
sc.node("Clamp", "part", p, (-1.6, 14.45, -16.6), part_id="clamp")
lift = sc.node("Lift", "move", p, (9.5, 13.75, -18), finish=Finish.IRON, size=(3, 0.5, 3),
               top_color=IRON, side_color=SIGNAL, offset=(0, 4.4, 0), period=7.0, dwell=1.5,
               active=False)
sc.node("LiftSocket", "socket", p, (12.6, 18.4, -20.6), targets=[Ref(lift)], conduit_height=2.0)
sc.node("Magnet", "part", p, (15.6, 18.95, -17.4), part_id="magnet", stops=[Ref(wheel)],
        rides_stay_stopped=False)
sc.node("Cart", "cart", p, (18.6, 18.1, -17.5), finish=Finish.IRON, size=(3, 0.6, 2.0),
        top_color=IRON, side_color=RUST, rail=(7.25, 0, 0))
booth_gate = sc.node("BoothGate", "gate", p, (30.2, 21.0, -17.5), yaw=90, width=3.4, height=2.2)
sc.node("BoothPlate", "slamplate", p, (28.7, 21.0, -15.3), targets=[Ref(booth_gate)])
sc.node("Goal", "goal", "", (31.9, 21.0, -17.5))

# --- Gears ---------------------------------------------------------------------
gs = sc.group("Gears")
for name, pos, hidden in [
    ("Gear1", (0, 1, 2), False),
    ("Gear2Hidden", (-6.5, 0.9, 8.5), True),
    ("Gear3Crate", (5.5, 0.5, 7), False),
    ("Gear4Walk", (0, 1, -6), False),
    ("Gear5Ride", (7.0, 8.0, -22), False),
    ("Gear6Deck", (-2.2, 14.9, -19.8), False),
    ("Gear7Gantry", (5.5, 15.0, -18), False),
    ("Gear8Hidden", (16.2, 18.9, -14.6), True),
    ("Gear9Cart", (22.5, 19.6, -17.5), False),
    ("Gear10Exit", (28.2, 21.9, -20.2), False),
]:
    sc.node(name, "gear", gs, pos, hidden=hidden or None)
cr = sc.group("Crates")
sc.node("Crate1", "crate", cr, (5.5, 0, 7), yaw=20, size=1.1, style=1)

# --- Hazards and lanterns ----------------------------------------------------------
hz = sc.group("Hazards")
sc.node("WindupPlaza", "windup", hz, (-4, 0, 3), patrol=(8, 0, 0), speed=2.0)
sc.node("CoilWalk", "coil", hz, (0, 0, -10), radius=2.0, period=4.0)
sc.node("GustGantry", "gust", hz, (5.0, 15.5, -18), size=(4, 4, 4), direction=(0, 0, 1),
        strength=6.0, period=6.0)
sc.node("WindupTower", "windup", hz, (12.2, 18.4, -15.4), patrol=(3.4, 0, 0), speed=1.6)
# No lantern or sign on the deck: a full spring from the top of one would
# carry Bud onto the tower without Raff's throw. Falls from up there go back
# to the pier while the wheel still turns.
ln = sc.group("Lanterns")
sc.node("LanternPier", "checkpoint", ln, (-1.8, 0, -15))
sc.node("LanternTower", "checkpoint", ln, (13.6, 18.4, -14.8))

# --- Hints ---------------------------------------------------------------------
h = sc.group("Hints")
sc.node("BarkerIntro", "hint", h, (0, 1.5, 3), size=(16, 3, 2), once=True, duration=7.0,
        from_barker=True,
        text="The Big Wheel. Best view on the Stormfair, and the only way up is round.")
sc.node("WindupHint", "hint", h, (0, 1.5, 0.5), size=(16, 3, 1.5), once=True,
        text="A wind-up on patrol. Raff's punch scraps it. Bud's scan jams it for a few seconds.")
sc.node("RideHint", "hint", h, (0, 1.5, -18.5), size=(5, 3, 2), once=True,
        text="The gondolas stay level all the way round. Hop on at the bottom and step off at the top.")
sc.node("ThrowHint", "hint", h, (7.0, 15.5, -18), size=(2, 3, 3), once=True, needs_part="clamp",
        text="Too high for Bud's spring. As Raff, punch beside Bud to lift him and again to throw.")
sc.node("SocketHint", "hint", h, (12.6, 19.9, -19.6), size=(3, 3, 2.5), once=True,
        text="A socket by the edge. While Bud's plugged in, the lift runs for Raff.")
sc.node("BarkerTower", "hint", h, (14, 19.9, -16), size=(6, 3, 4), once=True, duration=6.0,
        from_barker=True,
        text="That motor's been turning the wheel all season. I'd leave it where it is.")
sc.node("CartHint", "hint", h, (16, 19.9, -17.5), size=(2, 3, 5), once=True, needs_part="magnet",
        text="An iron cart, and a ledge too high for Raff. Bud's magnet pulls iron toward him, from either side.")
sc.node("BoothHint", "hint", h, (28.4, 22.5, -17.5), size=(2, 3, 6), once=True,
        text="The flag's locked in the ticket booth. The plate outside it takes a slam.")

# --- Decor ---------------------------------------------------------------------
d = sc.group("Decor")
sc.node("Sign", "sign", d, (0, 0, -2.4), text="THE BIG WHEEL", width=4.2, board_height=0.8,
        post_height=2.6, board_color=TEAL)
sc.node("TicketSign", "sign", d, (-6.2, 0, 1.0), yaw=30, text="HOLD ON", width=1.8,
        board_height=0.5, post_height=1.1, board_color=RED)
for name, pos, light in [("LampL", (-7, 0, 8), True), ("LampR", (7, 0, 8), False),
                         ("LampWalkL", (-2.2, 0, -3.6), False), ("LampWalkR", (2.2, 0, -3.6), True)]:
    sc.node(name, "lamp", d, pos, light=light or None)
sc.node("LightsPlaza", "lights", d, (-7, 2.55, 8), end=(14, 0, 0), sag=0.8, pennants=True)
sc.node("LightsWalk", "lights", d, (-2.2, 3.4, -3.6), end=(4.4, 0, 0), sag=0.3)
sc.node("TentA", "tent", d, (-6.0, 0, 5.5), yaw=20, radius=1.1, stripe_a=TEAL)
sc.node("TentB", "tent", d, (6.4, 0, 2.5), yaw=-30, radius=1.0, stripe_a=SIGNAL)
sc.node("BoothSign", "sign", d, (30.0, 23.2, -17.5), yaw=90, text="TICKETS", width=2.4,
        board_height=0.5, post_height=0.0, board_color=TEAL)
sc.node("Motes", "motes", d, (6, 12, -15), area=(30, 20, 30))

sky = sc.group("Sky")
sc.node("BigTop", "bigtop", sky, (-40, -6, -120), yaw=20, tent_radius=18, wheel_radius=12)
sc.node("Cloud1", "cloud", sky, (-22, 6, -10), scale=1.5)
sc.node("Cloud2", "cloud", sky, (30, 10, 5), scale=1.3)
sc.node("Cloud3", "cloud", sky, (-15, 16, -45), scale=1.8)
sc.node("Cloud4", "cloud", sky, (40, 14, -40), scale=1.4)
sc.node("Balloon", "balloon", sky, (-12, 18, -8), colors=[RED, CREAM])
sc.node("Balloon2", "balloon", sky, (24, 26, -30), colors=[TEAL, CREAM])
sc.node("JunkCrate", "junk", sky, (20, 4, 2), kind=0, size=2.2, spin_speed=0.06, bob=0.3)

sc.write(OUT, subs)
print("wrote", OUT)
