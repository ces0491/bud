@tool
extends Node3D
## Something the storm picked up: a crate, a barrel, a cartwheel or a torn
## carnival sign, turning slowly and bobbing in the wind. Decorative only.

enum Kind { CRATE, BARREL, WHEEL, SIGN }

@export var kind: Kind = Kind.CRATE:
	set(value):
		kind = value
		_queue_rebuild()
@export var size := 1.2:
	set(value):
		size = value
		_queue_rebuild()
@export var spin_speed := 0.3
@export var bob := 0.4

var _body: Node3D
var _generated: Array[Node] = []
var _pending := false
var _origin := Vector3.ZERO
var _time := 0.0
var _tumble := Vector3.ZERO


func _ready() -> void:
	_origin = position
	_time = randf() * TAU
	_tumble = Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4)).normalized()
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _body == null:
		return
	_time += delta
	position = _origin + Vector3(0, sin(_time * 0.7) * bob, 0)
	_body.rotate(_tumble, spin_speed * delta)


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
	_body = Node3D.new()
	add_child(_body)
	_generated.append(_body)
	_body.rotation = Vector3(0.4, 0.7, 0.2)
	var wood := Toon.make_surface(Palette.WOOD)
	var dark := Toon.make_surface(Palette.WOOD_DARK)
	var iron := Toon.world_metal(Palette.IRON)
	match kind:
		Kind.CRATE:
			_add(Toon.box(Vector3.ONE * size), wood, Vector3.ZERO)
			for axis in 3:
				var bar := Vector3.ONE * size * 0.1
				bar[axis] = size * 1.02
				for a: float in [-1.0, 1.0]:
					for b: float in [-1.0, 1.0]:
						var p := Vector3.ZERO
						p[(axis + 1) % 3] = a * size * 0.46
						p[(axis + 2) % 3] = b * size * 0.46
						_add(Toon.box(bar), dark, p)
		Kind.BARREL:
			var lathe: Array[float] = [0.36, 0.42, 0.45, 0.42, 0.36]
			for i in lathe.size():
				var h := size / lathe.size()
				_add(Toon.cylinder(lathe[mini(i + 1, lathe.size() - 1)] * size, lathe[i] * size, h + 0.01), wood,
						Vector3(0, -size * 0.5 + h * (i + 0.5), 0))
			for y: float in [-0.32, 0.0, 0.32]:
				var hoop := MeshInstance3D.new()
				var torus := TorusMesh.new()
				torus.inner_radius = size * (0.42 if absf(y) > 0.1 else 0.45)
				torus.outer_radius = torus.inner_radius + size * 0.04
				hoop.mesh = torus
				hoop.material_override = iron
				hoop.position.y = y * size
				_body.add_child(hoop)
		Kind.WHEEL:
			var rim := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = size * 0.42
			torus.outer_radius = size * 0.5
			rim.mesh = torus
			rim.material_override = iron
			_body.add_child(rim)
			var wheel_wood := MeshInstance3D.new()
			var inner := TorusMesh.new()
			inner.inner_radius = size * 0.36
			inner.outer_radius = size * 0.43
			wheel_wood.mesh = inner
			wheel_wood.material_override = wood
			_body.add_child(wheel_wood)
			_add(Toon.cylinder(size * 0.1, size * 0.1, size * 0.14), dark, Vector3.ZERO)
			for i in 8:
				var spoke := _add(Toon.box(Vector3(size * 0.05, size * 0.05, size * 0.8)), wood, Vector3.ZERO)
				spoke.rotation.y = TAU * i / 16.0
		Kind.SIGN:
			_add(Toon.box(Vector3(size * 1.6, size * 0.6, size * 0.06)), Toon.make_surface(Palette.RED), Vector3.ZERO)
			_add(Toon.box(Vector3(size * 1.66, size * 0.08, size * 0.08)), Toon.world_metal(Palette.BRASS), Vector3(0, size * 0.32, 0))
			_add(Toon.box(Vector3(size * 1.66, size * 0.08, size * 0.08)), Toon.world_metal(Palette.BRASS), Vector3(0, -size * 0.32, 0))
			var bulbs := Toon.glow(Palette.BULB)
			for i in 6:
				_add(Toon.sphere(size * 0.045), bulbs, Vector3((i - 2.5) * size * 0.27, size * 0.32, size * 0.06))
			var star := _add(Toon.star(size * 0.2, size * 0.09, size * 0.05), Toon.make(Palette.CREAM, 0.1), Vector3(0, 0, size * 0.04))
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_body.add_child(mi)
	return mi
