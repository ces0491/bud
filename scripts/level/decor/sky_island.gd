@tool
extends Node3D
## Small decorative floating island in the distance: frosted grass top,
## rocky underside and a couple of lollipop trees. Bobs gently.

const TREE_COLORS: Array[Color] = [
	Color(0.45, 0.88, 0.5), Color(1.0, 0.6, 0.75), Color(1.0, 0.78, 0.35), Color(0.75, 0.6, 1.0)]

@export var radius := 3.0:
	set(value):
		radius = value
		_queue_rebuild()
@export var grass_color := Color(0.5, 0.88, 0.42):
	set(value):
		grass_color = value
		_queue_rebuild()
@export var side_color := Color(1.0, 0.8, 0.55):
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

	_mesh(Toon.rounded_cylinder(radius + 0.08, 0.45, 0.2), Toon.make_surface(grass_color), Vector3(0, -0.22, 0))
	_mesh(Toon.rounded_cylinder(radius, 1.2, 0.3), Toon.make_surface(side_color), Vector3(0, -0.8, 0))
	var rock_h := radius * 1.6
	var rock := CylinderMesh.new()
	rock.top_radius = radius * 0.95
	rock.bottom_radius = 0.0
	rock.height = rock_h
	rock.radial_segments = 24
	_mesh(rock, Toon.make(Color(0.88, 0.62, 0.48), 0.0, 0.15, 0.2), Vector3(0, -1.4 - rock_h * 0.5, 0))

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in trees:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 0.6) * radius
		var base := Vector3(cos(a) * d, 0, sin(a) * d)
		var h := rng.randf_range(1.0, 1.8)
		var r := rng.randf_range(0.7, 1.1)
		_mesh(Toon.cylinder(0.14, 0.18, h), Toon.make(Color(0.72, 0.48, 0.32)), base + Vector3(0, h * 0.5, 0))
		var leaf := Toon.make(TREE_COLORS[rng.randi() % TREE_COLORS.size()], 0.03, 0.3, 0.6)
		_mesh(Toon.sphere(r), leaf, base + Vector3(0, h + r * 0.7, 0))
		_mesh(Toon.sphere(r * 0.6), leaf, base + Vector3(r * 0.55, h + r * 0.4, 0))


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
