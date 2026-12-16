@tool
class_name PosterBoard
extends StaticBody3D
## A fairground noticeboard pasted with bills: a HOW TO PLAY header and four
## posters, one each for Raff, Bud, the controls and the storm. Decorative;
## the lobby puts the actual instructions on screen in front of it. The
## node's origin is the ground between the posts, and the board faces +Z.

const WIDTH := 3.2
const HEIGHT := 2.0
const BOTTOM := 0.55

const POSTERS: Array[Dictionary] = [
	{"title": "RAFF", "color": Palette.SIGNAL, "at": Vector2(-0.95, 0.35), "tilt": -0.05},
	{"title": "BUD", "color": Palette.TEAL, "at": Vector2(0.15, 0.4), "tilt": 0.04},
	{"title": "CONTROLS", "color": Palette.CREAM, "at": Vector2(-0.45, -0.5), "tilt": 0.03},
	{"title": "MIND\nTHE STORM", "color": Palette.RED, "at": Vector2(0.95, -0.35), "tilt": -0.06},
]


func _ready() -> void:
	var wood := Toon.make_surface(Palette.WOOD_DARK)
	var board := Toon.make_surface(Color(0.36, 0.25, 0.2))
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var mid := BOTTOM + HEIGHT * 0.5
	for x: float in [-1.0, 1.0]:
		_add(self, Toon.box(Vector3(0.16, BOTTOM + HEIGHT + 0.25, 0.16)), wood, Vector3(x * (WIDTH * 0.5 + 0.02), (BOTTOM + HEIGHT + 0.25) * 0.5, -0.05))
	_add(self, Toon.rounded_box(Vector3(WIDTH, HEIGHT, 0.1), 0.03), board, Vector3(0, mid, 0))
	for y: float in [-1.0, 1.0]:
		_add(self, Toon.box(Vector3(WIDTH + 0.1, 0.07, 0.14)), brass, Vector3(0, mid + y * HEIGHT * 0.5, 0))
	# A little pitched roof to keep the rain off the bills.
	for side: float in [-1.0, 1.0]:
		var slope := _add(self, Toon.box(Vector3(WIDTH + 0.5, 0.06, 0.42)), Toon.make_surface(Palette.RED), Vector3(0, BOTTOM + HEIGHT + 0.2, side * 0.13))
		slope.rotation.x = side * 0.45
	_label(self, "HOW TO PLAY", 0.32, Palette.BULB, Vector3(0, BOTTOM + HEIGHT - 0.22, 0.06))
	for p in POSTERS:
		var at: Vector2 = p["at"]
		var poster := Node3D.new()
		poster.position = Vector3(at.x, mid - 0.12 + at.y, 0.055)
		poster.rotation.z = float(p["tilt"])
		add_child(poster)
		var color: Color = p["color"]
		_add(poster, Toon.box(Vector3(0.92, 0.74, 0.01)), Toon.make_surface(Palette.CREAM.darkened(0.08)), Vector3.ZERO)
		_add(poster, Toon.box(Vector3(0.82, 0.64, 0.012)), Toon.make_surface(color), Vector3(0, 0, 0.002))
		var ink := Palette.INK if color == Palette.CREAM else Palette.CREAM
		_label(poster, String(p["title"]), 0.16, ink, Vector3(0, 0, 0.01))
		for x: float in [-0.38, 0.38]:
			_add(poster, Toon.sphere(0.025), brass, Vector3(x, 0.3, 0.012))
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH + 0.3, BOTTOM + HEIGHT, 0.3)
	cs.shape = shape
	cs.position.y = (BOTTOM + HEIGHT) * 0.5
	add_child(cs)


func _label(parent: Node3D, text: String, height: float, color: Color, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = UiStyle.font()
	l.font_size = 96
	l.pixel_size = height / 96.0
	l.modulate = color
	l.outline_modulate = Palette.INK
	l.outline_size = 10 if color != Palette.INK else 0
	l.shaded = false
	l.position = pos
	parent.add_child(l)


func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m
