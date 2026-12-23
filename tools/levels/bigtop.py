"""The Big Top (level 8, id `bigtop`): the escape through the folding tent."""
from levelgen import (BRASS, BULB, CANVAS, CREAM, Col, Finish, IRON, NEON_PINK, RED, RUST, Ref, SIGNAL, Scene, TEAL,
                      WOOD, WOOD_DARK, basics, out_path)

OUT = out_path("bigtop")
WALL = 4.6
TALL = 9.0
F_TOP = 2.6   # the far side of the cart gap
G_TOP = 7.0   # the throw ledge, 4.4 m above F
sc = Scene("BigTop")
subs = basics(sc, (0, 0.1, 8), (1.5, 0.1, 8.5), -45, lights=[
    ("RingLight", (0, 6, 2), Col(1, 0.85, 0.6), 1.3, 16),
    ("TopLight", (0, 11, -82), Col(1, 0.85, 0.6), 1.2, 14),
])

SAND = Col(0.84, 0.7, 0.48)
STRIPE = Col(0.8, 0.22, 0.2)

g = sc.group("Geometry")
# --- The ring, walled in so the gate is the only way out -------------------------
sc.box("RingFloor", g, -10, 10, -1, 0, -8, 12, Finish.PAINTED, SAND, RED)
sc.box("RingWallL", g, -10.5, -10, 0, WALL, -8.5, 12, Finish.PAINTED, CANVAS, STRIPE)
sc.box("RingWallR", g, 10, 10.5, 0, WALL, -8.5, 12, Finish.PAINTED, CANVAS, STRIPE)
sc.box("RingFrontL", g, -10.5, -1.7, 0, TALL, -8.5, -8, Finish.PAINTED, CANVAS, STRIPE)
sc.box("RingFrontR", g, 1.7, 10.5, 0, TALL, -8.5, -8, Finish.PAINTED, CANVAS, STRIPE)
sc.box("RingLintel", g, -1.7, 1.7, WALL, TALL, -8.5, -8, Finish.PAINTED, CANVAS, STRIPE)
sc.box("RewardStand", g, -5.6, -4.4, 0, 1.0, 1.4, 2.6, Finish.PAINTED, BRASS, RED)
sc.box("RewardBox", g, -5.3, -4.7, 1.0, 1.5, 1.7, 2.3, Finish.PAINTED, BRASS, BRASS)
# --- The folding seats: four boards over the drop, on a timer -------------------------
sc.box("SeatsNear", g, -3, 3, -1, 0, -12, -8.5, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("SeatsFar", g, -5, 5, -1, 0, -31, -26, Finish.BOARDS, WOOD, WOOD_DARK)
# --- Under the canvas: a dark hall with a glass screen and an eye on a shelf ----------
sc.box("HallFloor", g, -7, 7, -1, 0, -50.5, -31, Finish.PAINTED, CANVAS, RED)
sc.box("HallFrontL", g, -7, -1.7, 0, TALL, -31.5, -31, Finish.PAINTED, CANVAS, STRIPE)
sc.box("HallFrontR", g, 1.7, 7, 0, TALL, -31.5, -31, Finish.PAINTED, CANVAS, STRIPE)
sc.box("HallFrontLintel", g, -1.7, 1.7, WALL, TALL, -31.5, -31, Finish.PAINTED, CANVAS, STRIPE)
sc.box("HallWallL", g, -7, -6.5, 0, TALL, -50.5, -31.5, Finish.PAINTED, CANVAS, STRIPE)
sc.box("HallWallR", g, 6.5, 7, 0, TALL, -50.5, -31.5, Finish.PAINTED, CANVAS, STRIPE)
# Bud springs up to the balcony, level with the eye, 15.7 m from it (the beam
# reaches 18 m).
sc.box("Balcony", g, 2.5, 6.5, -1, 3.4, -34.5, -31.5, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("ScreenL", g, -6.5, 2.5, 0, TALL, -40.5, -40, Finish.PAINTED, CANVAS, STRIPE)
sc.box("ScreenR", g, 5.9, 6.5, 0, TALL, -40.5, -40, Finish.PAINTED, CANVAS, STRIPE)
sc.box("ScreenTop", g, 2.5, 5.9, WALL, TALL, -40.5, -40, Finish.PAINTED, CANVAS, STRIPE)
sc.box("HallBackL", g, -6.5, -1.7, 0, TALL, -50.5, -50, Finish.PAINTED, CANVAS, STRIPE)
sc.box("HallBackR", g, 1.7, 6.5, 0, TALL, -50.5, -50, Finish.PAINTED, CANVAS, STRIPE)
sc.box("HallBackLintel", g, -1.7, 1.7, WALL, TALL, -50.5, -50, Finish.PAINTED, CANVAS, STRIPE)
# Too narrow to stand on in front of the eye.
sc.box("EyeShelf", g, 2.6, 5.8, 0, 3.4, -50, -49.3, Finish.PAINTED, BRASS, RED)
# --- The cart gap: 7.3 m and 2.6 m up from the cart's far end, beyond Raff ----------
sc.box("GapNear", g, -4, 4, -1, 0, -56, -50.5, Finish.BOARDS, WOOD, WOOD_DARK)
sc.box("GapFar", g, -6, 6, -1, F_TOP, -78, -66.4, Finish.PAINTED, CANVAS, RED)
# --- The way out: a ledge for a throw, a lift for Raff, and the flap at the back -------
sc.box("Ledge", g, -6, 6, -1, G_TOP, -86, -78, Finish.PAINTED, SAND, RED)
# The back wall runs well past the ledge so Bud can't hover round its end.
BACK_TOP = G_TOP + 6.0
sc.box("BackL", g, -14, -1.7, -1, BACK_TOP, -86.5, -86, Finish.PAINTED, CANVAS, STRIPE)
sc.box("BackR", g, 1.7, 14, -1, BACK_TOP, -86.5, -86, Finish.PAINTED, CANVAS, STRIPE)
sc.box("BackSill", g, -1.7, 1.7, -1, G_TOP, -86.5, -86, Finish.PAINTED, CANVAS, STRIPE)
sc.box("BackLintel", g, -1.7, 1.7, G_TOP + WALL, BACK_TOP, -86.5, -86, Finish.PAINTED, CANVAS, STRIPE)
sc.box("Flap", g, -3, 3, G_TOP - 1, G_TOP, -93, -86.5, Finish.BOARDS, WOOD, WOOD_DARK)

sc.node("ResetZone", "respawn", "", (0, -7.5, -40), size=(120, 2, 160))
sc.node("HallDark", "dark", "", (0, -1, -40.75), size=(14, 10.5, 19.5), darkness=0.85)

# --- Pieces --------------------------------------------------------------------
p = sc.group("Pieces")
ring_gate = sc.node("RingGate", "gate", p, (0, 0, -8.25), width=3.4, height=WALL,
                    switches_needed=2)
sc.node("RingPlate", "slamplate", p, (4, 0, -4), targets=[Ref(ring_gate)])
sc.node("Bell", "bell", p, (-4, 6.8, -7.6), targets=[Ref(ring_gate)])
# Each board drops 0.9 s after the one before, so the drop runs away from the
# ring and a player can follow it across.
for i, name in enumerate(["FoldA", "FoldB", "FoldC", "FoldD"]):
    z = -13.75 - 3.5 * i
    sc.node(name, "fold", p, (0, -0.15, z), finish=Finish.BOARDS, size=(5, 0.3, 3.5),
            top_color=WOOD, side_color=RED, fold_angle=-90.0, fold_time=0.45,
            cycle=5.0, folded_time=1.8, phase=2.7 - 0.9 * i)
sc.node("Glass", "glass", p, (4.2, 0, -40.25), size=(3.4, 4.6))
hall_gate = sc.node("HallGate", "gate", p, (0, 0, -50.25), width=3.4, height=WALL)
sc.node("Eye", "sensor", p, (4.2, 3.4, -49.65), targets=[Ref(hall_gate)])
sc.node("Cart", "cart", p, (0, -0.3, -57.6), finish=Finish.IRON, size=(2.0, 0.6, 3.0),
        top_color=IRON, side_color=RUST, rail=(0, 0, -7.25))
lift = sc.node("Lift", "move", p, (-4.0, F_TOP - 0.25, -76.4), finish=Finish.IRON, size=(3, 0.5, 3),
               top_color=IRON, side_color=SIGNAL, offset=(0, G_TOP - F_TOP, 0), period=7.0,
               dwell=1.5, active=False)
sc.node("LiftSocket", "socket", p, (3.5, G_TOP, -85.6), targets=[Ref(lift)], conduit_height=2.0)
flap_gate = sc.node("FlapGate", "gate", p, (0, G_TOP, -86.25), width=3.4, height=WALL)
sc.node("FlapPlate", "slamplate", p, (-2.5, G_TOP, -82), targets=[Ref(flap_gate)])
sc.node("Goal", "goal", "", (0, G_TOP, -90))

# --- Gears ---------------------------------------------------------------------
gs = sc.group("Gears")
for name, pos, hidden in [
    ("Gear1", (0, 1, 4), False),
    ("Gear2Hidden", (-8.5, 0.9, 10.5), True),
    ("Gear3Crate", (7.5, 0.5, 9), False),
    ("Gear4Fold", (0, 1.2, -17.25), False),
    ("Gear5Fold", (0, 1.2, -24.25), False),
    ("Gear6Hidden", (-5.5, 0.9, -33), True),
    ("Gear7Balcony", (5.8, 4.3, -32.3), False),
    ("Gear8Cart", (0, 1.6, -61.5), False),
    ("Gear9Far", (4.5, F_TOP + 0.9, -70), False),
    ("Gear10Ledge", (-4.5, G_TOP + 0.9, -84.5), False),
]:
    sc.node(name, "gear", gs, pos, hidden=hidden or None)
cr = sc.group("Crates")
sc.node("Crate1", "crate", cr, (7.5, 0, 9), yaw=20, size=1.1, style=1)

# --- Hazards and lanterns ----------------------------------------------------------
hz = sc.group("Hazards")
sc.node("WindupRing", "windup", hz, (-6.5, 0, 6.5), patrol=(5, 0, 0), speed=1.8)
sc.node("WindupHall", "windup", hz, (-4.5, 0, -45.5), patrol=(7, 0, 0), speed=1.6)
sc.node("CoilGap", "coil", hz, (2.6, 0, -53), radius=1.4, period=4.0)
sc.node("WindupLedge", "windup", hz, (-4.5, G_TOP, -80.2), patrol=(4, 0, 0), speed=1.4)
# No lantern on the far side or the ledge: a spring from the top of a pole
# there would put Bud on the ledge without Raff's throw.
ln = sc.group("Lanterns")
sc.node("LanternSeats", "checkpoint", ln, (-3.5, 0, -28.5))
sc.node("LanternHall", "checkpoint", ln, (-4.8, 0, -48.2))
sc.node("LanternGap", "checkpoint", ln, (-3, 0, -52.2))

# --- Hints ---------------------------------------------------------------------
h = sc.group("Hints")
sc.node("BarkerOffer", "hint", h, (0, 1.5, 7), size=(14, 3, 4), once=True, duration=8.0,
        from_barker=True,
        text="There's the reward, on the stand. Leave the dog next to it and it's yours. "
        "The tent's coming down either way.")
sc.node("RingHint", "hint", h, (0, 1.5, -5), size=(14, 3, 3), once=True,
        text="The ring gate takes two: a slam on the plate and the bell above the gate.")
sc.node("RefuseHint", "hint", h, (0, 1.5, -10.2), size=(6, 3, 3), once=True, duration=5.0,
        text="Raff has left the reward on its stand.")
sc.node("FoldHint", "hint", h, (0, 1.5, -11.3), size=(6, 3, 1.2), once=True,
        text="The boards drop one after another, and rattle first. Wait for them to come back up.")
sc.node("BarkerRefused", "hint", h, (0, 1.5, -28.5), size=(10, 3, 4), once=True, duration=6.0,
        from_barker=True,
        text="Suit yourself. You can both come down with the tent.")
sc.node("HallHint", "hint", h, (0, 1.5, -33), size=(5, 3, 3), once=True,
        text="Dark under the canvas. There's an eye on a shelf at the far end, behind a glass screen.")
sc.node("BalconyHint", "hint", h, (4.5, 1.5, -36), size=(4, 3, 3), once=True,
        text="The balcony is level with the eye. Bud can spring up there.")
sc.node("BarkerLamp", "hint", h, (0, 1.5, -44), size=(12, 3, 3), once=True, duration=6.0,
        from_barker=True,
        text="I put that lamp in him myself. I'd like it back.")
sc.node("CartHint", "hint", h, (0, 1.5, -54.5), size=(8, 3, 3), once=True,
        text="An iron cart over the gap. Bud's magnet pulls it across from the far side.")
sc.node("ThrowHint", "hint", h, (0, F_TOP + 1.5, -75.5), size=(12, 3, 4), once=True,
        text="Too high for Bud's spring. As Raff, punch beside Bud to lift him and again to throw.")
sc.node("SocketHint", "hint", h, (3.5, G_TOP + 1.5, -84), size=(4, 3, 3), once=True,
        text="A socket by the back wall. While Bud's plugged in, the lift runs for Raff.")
sc.node("FlapHint", "hint", h, (-1, G_TOP + 1.5, -83.5), size=(6, 3, 2), once=True,
        text="The flap at the back is pinned shut. The plate in front of it takes a slam.")
sc.node("BarkerFlap", "hint", h, (0, G_TOP + 1.5, -87.5), size=(4, 3, 2), once=True, duration=5.0,
        from_barker=True,
        text="That's my dog you're walking out with.")

# --- Decor ---------------------------------------------------------------------
d = sc.group("Decor")
sc.node("Sign", "sign", d, (-6.8, 0, 10.6), yaw=25, text="THE BIG TOP", width=3.2,
        board_height=0.7, post_height=1.4, board_color=RED)
sc.node("RewardSign", "sign", d, (-5, 0, 3.2), text="REWARD", width=1.6, board_height=0.45,
        post_height=0.6, board_color=TEAL)
sc.node("OutSign", "sign", d, (0, G_TOP + WALL + 0.2, -85.9), text="OUT", width=1.6,
        board_height=0.5, post_height=0.0, board_color=SIGNAL)
for i, x in enumerate([-7, 7]):
    sc.node("KingPole%d" % (i + 1), "plat", d, (x, 7, 3), platform_shape=1, finish=Finish.IRON,
            size=(0.6, 14, 0.6), top_color=BRASS, side_color=STRIPE)
sc.node("LightsRing", "lights", d, (-7, 7.5, 3), end=(14, 0, 0), sag=1.4,
        colors=[BULB, NEON_PINK])
sc.node("LightsFront", "lights", d, (-7, 6.0, 3), end=(5.3, 0, -10.9), sag=1.0, pennants=True)
sc.node("LightsSeats", "lights", d, (-5, 3.6, -26.2), end=(10, 0, 0), sag=0.6)
for name, pos, light in [("LampSeatsL", (-4.6, 0, -26.4), True), ("LampSeatsR", (4.6, 0, -26.4), False),
                         ("LampGap", (3.6, 0, -50.9), True)]:
    sc.node(name, "lamp", d, pos, light=light or None)
sc.node("Motes", "motes", d, (0, 5, -40), area=(20, 10, 100))

sky = sc.group("Sky")
sc.node("Cloud1", "cloud", sky, (-24, 6, -10), scale=1.6)
sc.node("Cloud2", "cloud", sky, (26, 10, -40), scale=1.4)
sc.node("Cloud3", "cloud", sky, (-20, 14, -80), scale=1.8)
sc.node("Balloon", "balloon", sky, (14, 20, -20), colors=[RED, CREAM])
sc.node("Balloon2", "balloon", sky, (-16, 24, -60), colors=[TEAL, CREAM])
sc.node("JunkWheel", "junk", sky, (18, 2, -30), kind=2, size=2.0, spin_speed=0.07, bob=0.3)

sc.write(OUT, subs)
print("wrote", OUT)
