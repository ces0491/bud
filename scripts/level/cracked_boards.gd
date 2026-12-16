@tool
class_name CrackedBoards
extends StaticBody3D
## A patch of split, sagging floorboards with a painted X on it. Solid to walk
## on; Raff's slam breaks it and drops whoever is on it through. Breaking it
## calls activate() on every node in `targets`. Fit it into a gap in the floor.
## The node's origin is the centre of the boards' top face.

signal broken

## Width (X) and depth (Z) of the patch.
@export var size := Vector2(2.4, 2.4):
	set(value):
		size = value
		_queue_rebuild()
@export var targets: Array[NodePath] = []

const THICKNESS := 0.18
const PLANK := 0.3

## Read by Raff's slam: how close the landing has to be to slam_target().
var slam_radius: float:
	get:
		return maxf(size.x, size.y) * 0.5 + 0.5

var _generated: Array[Node] = []
var _pending := false
var _broken := false
var _hint_cooldown := 0.0
var _near: PlayableCharacter


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group("slammable")


func _ready() -> void:
	_rebuild()
	if Engine.is_editor_hint():
		return
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 2
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 1.2, size.y)
	cs.shape = box
	cs.position.y = 0.6
	zone.add_child(cs)
	add_child(zone)
	zone.body_entered.connect(func(b: Node3D) -> void:
		if b is PlayableCharacter:
			_near = b
	)
	zone.body_exited.connect(func(b: Node3D) -> void:
		if b == _near:
			_near = null
	)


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
	if _broken:
		return
	var wood := Toon.make_surface(Palette.WOOD)
	var dark := Toon.make_surface(Palette.WOOD_DARK)
	var paint := Toon.make_surface(Palette.RED)
	var iron := Toon.world_metal(Palette.IRON)
	# Planks along X, a few sagging or split, with gaps between them.
	var count := maxi(int(size.y / PLANK), 1)
	var pitch := size.y / count
	for i in count:
		var z := -size.y * 0.5 + pitch * (i + 0.5)
		var sag := 0.03 if i % 3 == 1 else 0.0
		var plank := _add(Toon.box(Vector3(size.x - 0.04, THICKNESS, pitch - 0.04)), wood if i % 2 == 0 else dark,
				Vector3(0, -THICKNESS * 0.5 - sag, z))
		plank.rotation.z = 0.02 * (1 if i % 2 == 0 else -1)
		# A dark split along the middle of every other plank.
		if i % 2 == 1:
			_add(Toon.box(Vector3(size.x * 0.6, 0.012, 0.025)), Toon.make_surface(Palette.INK),
					Vector3(size.x * 0.1, 0.002 - sag, z + 0.02))
		for x: float in [-size.x * 0.5 + 0.12, size.x * 0.5 - 0.12]:
			_add(Toon.sphere(0.03), iron, Vector3(x, 0.0 - sag, z))
	# A painted X on top: slam here.
	var arm := minf(size.x, size.y) * 0.9
	for angle: float in [PI / 4, -PI / 4]:
		var stroke := _add(Toon.box(Vector3(arm, 0.012, 0.16)), paint, Vector3(0, 0.008, 0))
		stroke.rotation.y = angle
		stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, THICKNESS, size.y)
	cs.shape = shape
	cs.position.y = -THICKNESS * 0.5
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


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	if _broken or _near == null or not _near.player_controlled or _hint_cooldown > 0.0:
		return
	_hint_cooldown = 8.0
	var text := ""
	if _near is Raff and (_near as Raff).can_slam():
		var key := "PUNCH" if DisplayServer.is_touchscreen_available() else "X / Shift / gamepad X"
		text = "Rotten boards. Jump, then punch (%s) in mid-air to slam through them." % key
	elif _near is Raff:
		text = "The boards are rotten, but Raff can't hit the floor hard enough from standing."
	else:
		text = "The boards creak under Bud. They'd break under something heavier."
	get_tree().call_group("hud", "show_hint", text, 3.5)


func is_broken() -> bool:
	return _broken


## Where a slam has to land to break the boards: the middle of the top.
func slam_target() -> Vector3:
	return global_position


## Called by Raff's slam.
func slammed(by: Node3D) -> void:
	if _broken:
		return
	_broken = true
	for n in _generated:
		if n is CollisionShape3D:
			(n as CollisionShape3D).set_deferred("disabled", true)
		elif n is MeshInstance3D:
			(n as Node3D).visible = false
	_burst(by.global_position)
	Fx.dust(self, global_position, 16, true)
	Sfx.play("smash", 0.85, 0.0, 0.1)
	broken.emit()
	for path in targets:
		var n := get_node_or_null(path)
		if n and n.has_method("activate"):
			n.activate()


## Splintered planks thrown up and out from where the slam landed, then gone.
func _burst(from: Vector3) -> void:
	var wood := Toon.make_surface(Palette.WOOD)
	var dark := Toon.make_surface(Palette.WOOD_DARK)
	var root := get_tree().current_scene if get_tree().current_scene else get_tree().root
	for i in 12:
		var plank := MeshInstance3D.new()
		plank.mesh = Toon.box(Vector3(randf_range(0.5, 1.1), 0.06, PLANK * 0.8))
		plank.material_override = wood if i % 3 else dark
		root.add_child(plank)
		plank.global_position = global_position + Vector3(randf_range(-0.5, 0.5) * size.x, -0.05, randf_range(-0.5, 0.5) * size.y)
		plank.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var away := plank.global_position - from
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
		var peak := plank.global_position + away * randf_range(0.6, 1.4) + Vector3.UP * randf_range(0.6, 1.3)
		var land := peak + away * randf_range(0.3, 0.8) + Vector3.DOWN * randf_range(2.5, 4.0)
		var tw := plank.create_tween()
		tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.set_parallel(true)
		tw.tween_property(plank, "global_position", peak, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(plank, "rotation", plank.rotation + Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)), 0.7)
		tw.chain().tween_property(plank, "global_position", land, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_property(plank, "scale", Vector3.ZERO, 0.25)
		tw.chain().tween_callback(plank.queue_free)
