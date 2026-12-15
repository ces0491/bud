@tool
extends Node3D
## A distant floating island: a turf top over a jagged rock underside, with
## a few storm-bent trees. Bobs gently. Decorative only.

@export var radius := 3.0:
	set(value):
		radius = value
		_queue_rebuild()
@export var grass_color := Palette.MOSS:
	set(value):
		grass_color = value
		_queue_rebuild()
@export var side_color := Palette.ROCK:
	set(value):
		side_color = value
		_queue_rebuild()
@export var trees := 2:
	set(value):
		trees = value
		_queue_rebuild()
@export var seed_value := 1:
	set(value):
		seed_value = value
		_queue_rebuild()
@export var bob := 0.4

var _generated: Array[Node] = []
var _pending := false
var _origin := Vector3.ZERO
var _time := 0.0


func _ready() -> void:
	_origin = position
	_time = randf() * TAU
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	position = _origin + Vector3(0, sin(_time * 0.35) * bob, 0)


func _queue_rebuild() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_pending = false
	for n in _generated:
		if is_instance_valid(n):
			n.queue_free()
	_generated.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rock := Toon.make_surface(side_color)
	var deep := Toon.make_surface(side_color.darkened(0.3))
	_mesh(Toon.rounded_cylinder(radius + 0.08, 0.4, 0.18), Toon.make_surface(grass_color), Vector3(0, -0.2, 0))
	_mesh(Toon.rounded_cylinder(radius, 1.0, 0.25), rock, Vector3(0, -0.85, 0))
	# Jagged underside: a main spike and a few lesser ones around it.
	var spikes := 4
	for i in spikes + 1:
		var main := i == 0
		var a := rng.randf() * TAU
		var d := 0.0 if main else rng.randf_range(0.35, 0.6) * radius
		var top_r := radius * (0.85 if main else rng.randf_range(0.3, 0.45))
		var h := radius * (1.7 if main else rng.randf_range(0.7, 1.1))
		var cone := CylinderMesh.new()
		cone.top_radius = top_r
		cone.bottom_radius = 0.0
		cone.height = h
		cone.radial_segments = 7 if main else 5
		var mi := _mesh(cone, deep if i % 2 else rock, Vector3(cos(a) * d, -1.3 - h * 0.5, sin(a) * d))
		mi.rotation.y = rng.randf() * TAU
	var leaf := Toon.make_surface(Color(0.2, 0.34, 0.3))
	var bark := Toon.make_surface(Color(0.27, 0.2, 0.17))
	for i in trees:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 0.6) * radius
		var base := Vector3(cos(a) * d, 0, sin(a) * d)
		var h := rng.randf_range(1.2, 2.0)
		var lean := Vector3(0.35, 1.0, 0.0).normalized()
		var trunk := _mesh(Toon.cylinder(0.08, 0.16, h), bark, base + lean * h * 0.5)
		trunk.basis = Basis(Quaternion(Vector3.UP, lean))
		var crown := base + lean * h
		for k in 2:
			var clump := _mesh(Toon.sphere(rng.randf_range(0.6, 0.85)), leaf, crown + Vector3(k * 0.6, -k * 0.15, 0))
			clump.scale = Vector3(1.3, 0.55, 1.0)


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
	return mi
