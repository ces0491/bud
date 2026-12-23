"""Writes Bud level scenes (.tscn) from Python descriptions.

The scripts beside this one describe levels 4 to 8, one level each, named by
level id. Each writes `scenes/levels/<id>.tscn`, or the path given as its first
argument, so a run to another path can be compared with the committed scene.
The scene is the script's output: an edit saved from the Godot editor is lost
the next time the script runs, so change the script and run it again.

Positions are in metres and `yaw` is in degrees about +Y.
"""
import math
import os
import sys

SCRIPTS = {
    "plat": ("res://scripts/level/platform.gd", "StaticBody3D"),
    "gear": ("res://scripts/level/gear.gd", "Area3D"),
    "paw": ("res://scripts/level/paw_switch.gd", "Area3D"),
    "gate": ("res://scripts/level/gate.gd", "StaticBody3D"),
    "respawn": ("res://scripts/level/respawn_zone.gd", "Area3D"),
    "hint": ("res://scripts/level/hint_zone.gd", "Area3D"),
    "goal": ("res://scripts/level/goal_flag.gd", "Area3D"),
    "striker": ("res://scripts/level/high_striker.gd", "StaticBody3D"),
    "crate": ("res://scripts/level/scrap_crate.gd", "StaticBody3D"),
    "part": ("res://scripts/level/bud_part.gd", "Area3D"),
    "appear": ("res://scripts/level/appear_group.gd", "Node3D"),
    "slamplate": ("res://scripts/level/slam_plate.gd", "StaticBody3D"),
    "boards": ("res://scripts/level/cracked_boards.gd", "StaticBody3D"),
    "socket": ("res://scripts/level/power_socket.gd", "StaticBody3D"),
    "move": ("res://scripts/level/moving_platform.gd", "AnimatableBody3D"),
    "spin": ("res://scripts/level/rotating_platform.gd", "AnimatableBody3D"),
    "pad": ("res://scripts/level/bounce_pad.gd", "Area3D"),
    "fold": ("res://scripts/level/fold_panel.gd", "AnimatableBody3D"),
    "cart": ("res://scripts/level/magnet_cart.gd", "AnimatableBody3D"),
    "wheel": ("res://scripts/level/big_wheel.gd", "Node3D"),
    "dark": ("res://scripts/level/dark_area.gd", "Area3D"),
    "mirror": ("res://scripts/level/lamp_mirror.gd", "StaticBody3D"),
    "sensor": ("res://scripts/level/lamp_sensor.gd", "StaticBody3D"),
    "glass": ("res://scripts/level/glass_pane.gd", "StaticBody3D"),
    "bell": ("res://scripts/level/show_bell.gd", "StaticBody3D"),
    "ghost": ("res://scripts/level/popup_ghost.gd", "Node3D"),
    "checkpoint": ("res://scripts/level/checkpoint.gd", "StaticBody3D"),
    "gust": ("res://scripts/level/storm_gust.gd", "Area3D"),
    "windup": ("res://scripts/level/windup.gd", "Node3D"),
    "vent": ("res://scripts/level/steam_vent.gd", "Node3D"),
    "coil": ("res://scripts/level/spark_coil.gd", "StaticBody3D"),
    "lamp": ("res://scripts/level/decor/lamp_post.gd", "StaticBody3D"),
    "lights": ("res://scripts/level/decor/string_lights.gd", "Node3D"),
    "tent": ("res://scripts/level/decor/tent.gd", "StaticBody3D"),
    "sign": ("res://scripts/level/decor/sign_board.gd", "StaticBody3D"),
    "bigtop": ("res://scripts/level/decor/big_top.gd", "Node3D"),
    "cloud": ("res://scripts/level/decor/cloud.gd", "Node3D"),
    "motes": ("res://scripts/level/decor/floating_motes.gd", "CPUParticles3D"),
    "balloon": ("res://scripts/level/decor/hot_air_balloon.gd", "Node3D"),
    "junk": ("res://scripts/level/decor/storm_junk.gd", "Node3D"),
    "biggear": ("res://scripts/level/decor/big_gear.gd", "Node3D"),
    "stack": ("res://scripts/level/decor/smokestack.gd", "Node3D"),
}


class Finish:
    """Platform.Finish in scripts/level/platform.gd, in the same order. Kept
    in a class because IRON is also a colour below."""
    TURF, BOARDS, STAGE, IRON, PAINTED = range(5)


class Col:
    def __init__(self, r, g, b, a=1.0):
        self.v = (r, g, b, a)

    def __str__(self):
        return "Color(%s, %s, %s, %s)" % tuple(num(x) for x in self.v)


class Raw:
    def __init__(self, text):
        self.text = text

    def __str__(self):
        return self.text


class Ref:
    """A node, for NodePath properties."""

    def __init__(self, path):
        self.path = path


# Palette (scripts/palette.gd) and the colours the Midway uses.
CREAM = Col(0.93, 0.86, 0.7)
TEAL = Col(0.16, 0.56, 0.6)
RED = Col(0.72, 0.18, 0.17)
WOOD = Col(0.55, 0.37, 0.23)
WOOD_DARK = Col(0.3, 0.2, 0.14)
BRASS = Col(0.86, 0.63, 0.27)
IRON = Col(0.26, 0.27, 0.32)
INDIGO = Col(0.19, 0.16, 0.36)
DUSK = Col(0.36, 0.27, 0.5)
SIGNAL = Col(1.0, 0.45, 0.14)
NEON_PINK = Col(1.0, 0.3, 0.52)
CANVAS = Col(0.86, 0.8, 0.68)
ROCK = Col(0.56, 0.5, 0.45)
MOSS = Col(0.4, 0.6, 0.32)
RUST = Col(0.5, 0.28, 0.16)
BULB = Col(1.0, 0.8, 0.45)


def num(x):
    if isinstance(x, bool):
        return "true" if x else "false"
    if isinstance(x, int):
        return str(x)
    r = round(float(x), 4)
    if r == int(r):
        return str(int(r))
    return repr(r)


def rel(from_path, to_path):
    a = from_path.split("/")
    b = to_path.split("/")
    i = 0
    while i < min(len(a), len(b)) and a[i] == b[i]:
        i += 1
    return "/".join([".."] * (len(a) - i) + b[i:])


class Scene:
    def __init__(self, root_name):
        self.root = root_name
        self.ext = {}
        self.blocks = []
        self.names = set()
        self.pending_refs = []

    def res(self, key):
        if key not in self.ext:
            self.ext[key] = "%d_%s" % (len(self.ext) + 1, key)
        return self.ext[key]

    def _value(self, owner, v):
        if isinstance(v, bool):
            return num(v)
        if isinstance(v, (int, float)):
            return num(v)
        if isinstance(v, str):
            return '"%s"' % v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
        if isinstance(v, tuple):
            if len(v) == 2:
                return "Vector2(%s, %s)" % tuple(num(x) for x in v)
            if len(v) == 3:
                return "Vector3(%s, %s, %s)" % tuple(num(x) for x in v)
        if isinstance(v, Ref):
            return 'NodePath("%s")' % rel(owner, v.path)
        if isinstance(v, list):
            if all(isinstance(x, Ref) for x in v):
                return "Array[NodePath]([%s])" % ", ".join(
                    'NodePath("%s")' % rel(owner, x.path) for x in v)
            if all(isinstance(x, Col) for x in v):
                return "Array[Color]([%s])" % ", ".join(str(x) for x in v)
        if isinstance(v, (Col, Raw)):
            return str(v)
        raise TypeError("can't write %r" % (v,))

    def node(self, name, piece=None, parent="", pos=(0, 0, 0), yaw=0.0, scale=1.0,
             type=None, **props):
        """Adds a node; `piece` is a key of SCRIPTS, or None with `type`.
        `parent` is a path from the root ("" for the root). Returns its path."""
        path = (parent + "/" + name) if parent else name
        assert path not in self.names, path
        finish = props.get("finish")
        assert finish is None or isinstance(finish, int), (path, "finish takes a Finish value")
        self.names.add(path)
        if piece is not None:
            script, t = SCRIPTS[piece]
            t = type or t
        else:
            script, t = None, type
        lines = ['[node name="%s" type="%s" parent="%s"]' % (name, t, parent or ".")]
        c = math.cos(math.radians(yaw)) * scale
        s = math.sin(math.radians(yaw)) * scale
        if pos != (0, 0, 0) or yaw or scale != 1.0:
            lines.append("transform = Transform3D(%s, 0, %s, 0, %s, 0, %s, 0, %s, %s, %s, %s)" % (
                num(c), num(s), num(scale), num(-s), num(c), num(pos[0]), num(pos[1]), num(pos[2])))
        if script:
            lines.append('script = ExtResource("%s")' % self.res(piece))
        for k, v in props.items():
            if v is None:
                continue
            lines.append("%s = %s" % (k.replace("__", "/"), self._value(path, v)))
        self.blocks.append("\n".join(lines))
        return path

    def group(self, name, parent=""):
        return self.node(name, None, parent, type="Node3D")

    def box(self, name, parent, x0, x1, y0, y1, z0, z1, finish=Finish.PAINTED,
            top=None, side=None, corner=None, kind="plat", **props):
        """A platform filling the given bounds."""
        size = (x1 - x0, y1 - y0, z1 - z0)
        assert min(size) > 0, (name, size)
        centre = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
        return self.node(name, kind, parent, centre, finish=finish, size=size,
                         top_color=top, side_color=side, corner_radius=corner, **props)

    def solid(self, name, parent, rect, holes, y0, y1, **kw):
        """Fills rect (x0, x1, z0, z1) minus the hole rects with platforms,
        merging cells into as few boxes as a row sweep finds."""
        x0, x1, z0, z1 = rect
        xs = sorted({x0, x1} | {h[0] for h in holes} | {h[1] for h in holes})
        zs = sorted({z0, z1} | {h[2] for h in holes} | {h[3] for h in holes})
        xs = [x for x in xs if x0 <= x <= x1]
        zs = [z for z in zs if z0 <= z <= z1]
        filled = {}
        for i in range(len(xs) - 1):
            for j in range(len(zs) - 1):
                cx = (xs[i] + xs[i + 1]) / 2
                cz = (zs[j] + zs[j + 1]) / 2
                inside = any(h[0] <= cx <= h[1] and h[2] <= cz <= h[3] for h in holes)
                filled[(i, j)] = not inside
        # Merge along z within each x column, then merge equal columns along x.
        strips = []
        for i in range(len(xs) - 1):
            j = 0
            while j < len(zs) - 1:
                if filled[(i, j)]:
                    k = j
                    while k + 1 < len(zs) - 1 and filled[(i, k + 1)]:
                        k += 1
                    strips.append([xs[i], xs[i + 1], zs[j], zs[k + 1]])
                    j = k + 1
                else:
                    j += 1
        merged = []
        for s in strips:
            for m in merged:
                if m[1] == s[0] and m[2] == s[2] and m[3] == s[3]:
                    m[1] = s[1]
                    break
            else:
                merged.append(s)
        out = []
        for n, (a, b, c, d) in enumerate(merged):
            out.append(self.box("%s%d" % (name, n + 1), parent, a, b, y0, y1, c, d, **kw))
        return out

    def write(self, path, sub_resources=""):
        head = ["[gd_scene format=3]", ""]
        types = {"cloud_sea": ("Shader", "res://shaders/cloud_sea.gdshader"),
                 "sunny_day": ("Environment", "res://scenes/sunny_day.tres")}
        for key, rid in self.ext.items():
            if key in types:
                t, p = types[key]
            else:
                t, p = "Script", SCRIPTS[key][0]
            head.append('[ext_resource type="%s" path="%s" id="%s"]' % (t, p, rid))
        head.append("")
        if sub_resources:
            head.append(sub_resources)
        body = ['[node name="%s" type="Node3D"]' % self.root]
        for b in self.blocks:
            body.append(b)
        text = "\n".join(head) + "\n" + "\n\n".join(body) + "\n"
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        return text


def out_path(level_id):
    """The first command-line argument if there is one, otherwise the level's
    scene in the repo."""
    if len(sys.argv) > 1:
        return sys.argv[1]
    repo = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    return os.path.join(repo, "scenes", "levels", level_id + ".tscn")


def basics(sc, raff_spawn, bud_spawn, sea_z, lights=()):
    """The parts every level has: spawns, the sunny environment, sun and fill,
    lamps, and the cloud sea. Call first."""
    sc.node("RaffSpawn", None, "", raff_spawn, type="Marker3D")
    sc.node("BudSpawn", None, "", bud_spawn, type="Marker3D")
    env = sc.res("sunny_day")
    sc.blocks.append('[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\n'
                     'environment = ExtResource("%s")' % env)
    sc.blocks.append(
        '[node name="Sun" type="DirectionalLight3D" parent="."]\n'
        'transform = Transform3D(0.66896474, -0.5533361, 0.4962917, 0, 0.6676922, 0.7444375, '
        '-0.7432942, -0.49800244, 0.44666252, 0, 12, 0)\n'
        'light_color = Color(1, 0.95, 0.86, 1)\nlight_energy = 1.3\nshadow_enabled = true\n'
        'directional_shadow_max_distance = 60.0')
    sc.blocks.append(
        '[node name="Fill" type="DirectionalLight3D" parent="."]\n'
        'transform = Transform3D(-0.6757246, 0.35666686, -0.645124, 0, 0.87515485, 0.48384297, '
        '0.7371542, 0.32694462, -0.59136367, 0, 10, 0)\n'
        'light_color = Color(0.62, 0.74, 1, 1)\nlight_energy = 0.35\nlight_specular = 0.0')
    for name, pos, color, energy, rng in lights:
        sc.node(name, None, "", pos, type="OmniLight3D", light_color=color,
                light_energy=energy, omni_range=rng)
    sea = sc.res("cloud_sea")
    sc.blocks.append(
        '[node name="CloudSea" type="MeshInstance3D" parent="."]\n'
        'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -9, %s)\n'
        'cast_shadow = 0\nmesh = SubResource("PlaneMesh_sea")\n'
        'surface_material_override/0 = SubResource("Mat_sea")' % num(sea_z))
    sc.names.update({"RaffSpawn", "BudSpawn", "WorldEnvironment", "Sun", "Fill", "CloudSea"})
    return ('[sub_resource type="ShaderMaterial" id="Mat_sea"]\nrender_priority = 0\n'
            'shader = ExtResource("%s")\n\n[sub_resource type="PlaneMesh" id="PlaneMesh_sea"]\n'
            'size = Vector2(2000, 2000)\n' % sea)
