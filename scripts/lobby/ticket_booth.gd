@tool
class_name TicketBooth
extends StaticBody3D
## A striped fairground ticket booth with a lit window, a brass grille, a
## bell on the counter and a TICKETS sign on the roof. Decorative; the lobby
## shows the settings beside it. The node's origin is the centre of its
## floor, and the window faces +Z.

const BODY := Vector3(1.7, 2.1, 1.3)
const SignBoardScript := preload("res://scripts/level/decor/sign_board.gd")


func _ready() -> void:
	var red := Toon.make(Palette.RED, 0.0, 0.25, 0.3)
	var cream := Toon.make(Palette.CREAM, 0.0, 0.25, 0.3)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var wood := Toon.make_surface(Palette.WOOD_DARK)
	# Plinth, then the body in vertical stripes.
	_add(Toon.box(Vector3(BODY.x + 0.16, 0.18, BODY.z + 0.16)), wood, Vector3(0, 0.09, 0))
	var stripes := 7
	for i in stripes:
		var w := BODY.x / stripes
		_add(Toon.box(Vector3(w, BODY.y, BODY.z)), red if i % 2 == 0 else cream, Vector3(-BODY.x * 0.5 + w * (i + 0.5), 0.18 + BODY.y * 0.5, 0))
	# The window: a warm lit opening behind brass bars, over a counter.
	var win_y := 0.18 + BODY.y * 0.58
	_add(Toon.box(Vector3(1.0, 0.72, 0.04)), Toon.glow(Color(1.0, 0.74, 0.42)), Vector3(0, win_y, BODY.z * 0.5 + 0.005))
	_add(Toon.box(Vector3(1.14, 0.08, 0.08)), brass, Vector3(0, win_y + 0.4, BODY.z * 0.5 + 0.03))
	_add(Toon.box(Vector3(1.14, 0.08, 0.08)), brass, Vector3(0, win_y - 0.4, BODY.z * 0.5 + 0.03))
	for i in 7:
		var x := -0.45 + i * 0.15
		_add(Toon.cylinder(0.012, 0.012, 0.72), brass, Vector3(x, win_y, BODY.z * 0.5 + 0.04))
	_add(Toon.box(Vector3(1.3, 0.06, 0.34)), wood, Vector3(0, win_y - 0.44, BODY.z * 0.5 + 0.15))
	# A bell on the counter and a roll of tickets beside it.
	_add(Toon.sphere(0.07), brass, Vector3(0.38, win_y - 0.38, BODY.z * 0.5 + 0.17)).scale = Vector3(1, 0.7, 1)
	var roll := _add(Toon.cylinder(0.07, 0.07, 0.1), Toon.make(Palette.SIGNAL), Vector3(-0.38, win_y - 0.34, BODY.z * 0.5 + 0.16))
	roll.rotation.z = PI / 2.0
	# Roof and a scalloped awning over the window.
	var top := 0.18 + BODY.y
	_add(Toon.rounded_box(Vector3(BODY.x + 0.3, 0.12, BODY.z + 0.3), 0.04), wood, Vector3(0, top + 0.06, 0))
	for i in 6:
		var w := (BODY.x + 0.2) / 6.0
		var flap := _add(Toon.box(Vector3(w, 0.04, 0.5)), red if i % 2 == 0 else cream, Vector3(-(BODY.x + 0.2) * 0.5 + w * (i + 0.5), win_y + 0.62, BODY.z * 0.5 + 0.22))
		flap.rotation.x = 0.42
		var scallop := _add(Toon.cylinder(w * 0.5, w * 0.5, 0.03), red if i % 2 == 0 else cream, flap.position + Vector3(0, -0.1, 0.24))
		scallop.rotation.x = PI / 2.0
	var sign_board := SignBoardScript.new()
	sign_board.set("text", "TICKETS")
	sign_board.set("width", 1.6)
	sign_board.set("board_height", 0.5)
	sign_board.set("post_height", 0.12)
	sign_board.position = Vector3(0, top + 0.12, 0.2)
	add_child(sign_board)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(BODY.x, top, BODY.z)
	cs.shape = shape
	cs.position.y = top * 0.5
	add_child(cs)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	add_child(m)
	return m
