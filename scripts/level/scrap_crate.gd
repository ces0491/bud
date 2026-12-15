@tool
class_name ScrapCrate
extends StaticBody3D
## A battered shipping crate. Solid until Raff punches it, then it bursts into
## planks and is gone for good. Put a gear inside one to make a reward; keep
## the gear within the crate so it can't be reached first.
## The node's origin is the bottom centre of the crate.

signal broken

@export var size := 1.4:
	set(value):
		size = value
		_queue_rebuild()
## Paint: 0 bare wood, 1 a red band round the middle, 2 orange hazard stripes.
@export_range(0, 2) var style := 0:
	set(value):
		style = value
		_queue_rebuild()

## Read by Raff's punch: how close the hit has to land to punch_target().
var punch_radius: float:
	get:
		return size * 0.7

var _generated: Array[Node] = []
var _pending := false
var _broken := false


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group("punchable")


func _ready() -> void:
	_rebuild()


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
	var h := size * 0.5
	var wood := Toon.make_surface(Palette.WOOD)
	var batten := Toon.make_surface(Palette.WOOD_DARK)
	var iron := Toon.world_metal(Palette.IRON)
	_add(Toon.rounded_box(Vector3.ONE * size, 0.03, 2), wood, Vector3(0, h, 0))
	# Battens around every face edge, and a diagonal brace on each side.
	var t := size * 0.09
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_add(Toon.box(Vector3(t, size + 0.02, t)), batten, Vector3(x * (h - t * 0.4), h, z * (h - t * 0.4)))
		for y: float in [0.0, 1.0]:
			_add(Toon.box(Vector3(t, t, size + 0.02)), batten, Vector3(x * (h - t * 0.4), y * size + (0.5 - y) * t * 0.8, 0))
			_add(Toon.box(Vector3(size + 0.02, t, t)), batten, Vector3(0, y * size + (0.5 - y) * t * 0.8, x * (h - t * 0.4)))
	for face in 4:
		var brace := _add(Toon.box(Vector3(size * 1.2, t * 0.8, 0.03)), batten, Vector3.ZERO)
		var normal := Vector3.FORWARD.rotated(Vector3.UP, face * PI * 0.5)
		brace.basis = Basis(Vector3.UP, face * PI * 0.5) * Basis(Vector3.BACK, PI * 0.25 * (1 if face % 2 == 0 else -1))
		brace.position = normal * (h + 0.01) + Vector3.UP * h
	# Iron corner caps.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for y: float in [0.0, 1.0]:
				_add(Toon.box(Vector3.ONE * t * 1.35), iron, Vector3(x * (h - t * 0.3), y * size + (0.5 - y) * t * 1.1, z * (h - t * 0.3)))
	match style:
		1:
			var paint := Toon.make_surface(Palette.RED)
			_add(Toon.box(Vector3(size + 0.03, size * 0.16, size + 0.03)), paint, Vector3(0, h, 0))
		2:
			var stripe := Toon.make_surface(Palette.SIGNAL)
			for i in 3:
				var s := _add(Toon.box(Vector3(size * 0.1, size * 0.55, size + 0.03)), stripe, Vector3((i - 1) * size * 0.2, h, 0))
				s.rotation.z = 0.5
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * size
	cs.shape = shape
	cs.position.y = h
	add_child(cs)
	_generated.append(cs)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
	return mi


## Where Raff's punch has to land: the middle of the crate.
func punch_target() -> Vector3:
	return global_position + Vector3.UP * size * 0.5


## Called by Raff's punch.
func punched(by: Node3D) -> void:
	if _broken:
		return
	_broken = true
	var away := global_position - by.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	for n in _generated:
		if n is CollisionShape3D:
			(n as CollisionShape3D).set_deferred("disabled", true)
		elif n is MeshInstance3D:
			(n as Node3D).visible = false
	_burst(away)
	Fx.dust(self, global_position + Vector3.UP * size * 0.5, 14, true)
	Sfx.play("smash", 1.0, 0.0, 0.1)
	broken.emit()


## Planks fly out away from the punch, tumble and fall, then vanish.
func _burst(away: Vector3) -> void:
	var wood := Toon.make_surface(Palette.WOOD)
	var dark := Toon.make_surface(Palette.WOOD_DARK)
	var root := get_tree().current_scene if get_tree().current_scene else get_tree().root
	for i in 9:
		var plank := MeshInstance3D.new()
		plank.mesh = Toon.box(Vector3(size * randf_range(0.45, 0.8), 0.06, size * 0.18))
		plank.material_override = wood if i % 3 else dark
		root.add_child(plank)
		plank.global_position = global_position + Vector3(randf_range(-0.3, 0.3), size * randf_range(0.3, 0.8), randf_range(-0.3, 0.3)) * size
		plank.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var dir := (away + Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 1.4), randf_range(-0.8, 0.8))).normalized()
		var dist := randf_range(1.2, 2.6)
		var land := plank.global_position + dir * dist
		land.y = global_position.y + 0.05
		var peak := plank.global_position + dir * dist * 0.5 + Vector3.UP * randf_range(0.5, 1.2)
		var tw := plank.create_tween()
		tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.set_parallel(true)
		tw.tween_property(plank, "global_position", peak, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(plank, "rotation", plank.rotation + Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), 0.5)
		tw.chain().tween_property(plank, "global_position", land, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_interval(randf_range(0.8, 1.4))
		tw.chain().tween_property(plank, "scale", Vector3.ZERO, 0.3)
		tw.chain().tween_callback(plank.queue_free)
