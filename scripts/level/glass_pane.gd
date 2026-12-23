@tool
class_name GlassPane
extends StaticBody3D
## A sheet of carnival glass in a painted frame: a ticket-booth window, a
## display case, a wall in the ghost train. Too thick for Raff's punch, it
## breaks at Bud's bark (with his speaker back), which calls activate() on
## every node in `targets`. The frame stays.
## The node's origin is the bottom middle of the pane, which faces ±Z.

@export var size := Vector2(2.4, 2.4):
	set(value):
		size = value
		_queue_rebuild()
@export var targets: Array[NodePath] = []
@export var frame_color := Palette.TEAL:
	set(value):
		frame_color = value
		_queue_rebuild()

const GLASS := Color(0.7, 0.92, 0.95)

var broken := false
var punch_radius := 1.3

var _generated: Array[Node] = []
var _pending := false
var _glass: Array[Node3D] = []
var _glass_shape: CollisionShape3D
var _hint_cooldown := 0.0


func _enter_tree() -> void:
	add_to_group("barkable")
	add_to_group("punchable")


func _ready() -> void:
	_rebuild()


func _physics_process(delta: float) -> void:
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)


func bark_target() -> Vector3:
	return global_position + Vector3.UP * minf(size.y * 0.5, 1.0)


func punch_target() -> Vector3:
	return global_position + Vector3.UP * minf(size.y * 0.5, 1.0)


func punched(_by: Node3D) -> void:
	if broken:
		return
	Sfx.play_at("clank", punch_target(), 20.0, 1.8)
	Fx.sparkle(self, punch_target(), GLASS, 6)
	if _hint_cooldown <= 0.0:
		_hint_cooldown = 5.0
		var text := "Too thick to punch. Bud's bark would do it." if _bud_can_bark() \
				else "Too thick to punch through."
		get_tree().call_group("hud", "show_hint", text, 3.0)


func _bud_can_bark() -> bool:
	for c in get_tree().get_nodes_in_group("characters"):
		if c is Bud and (c as Bud).has_part("speaker"):
			return true
	return false


func barked(_by: Node3D) -> void:
	shatter()


func shatter(quiet: bool = false) -> void:
	if broken:
		return
	broken = true
	remove_from_group("barkable")
	remove_from_group("punchable")
	if _glass_shape:
		_glass_shape.disabled = true
	var parent := get_parent()
	for g in _glass:
		g.visible = false
	if not quiet:
		Sfx.play_at("glass", bark_target(), 30.0)
		Fx.sparkle(self, bark_target(), GLASS, 30)
		Fx.ring_pop(self, bark_target(), GLASS, size.x)
		# Shards that tumble to the floor and fade.
		var mat := Toon.glow(GLASS, 0.7)
		for i in 14:
			var shard := MeshInstance3D.new()
			shard.mesh = Toon.box(Vector3(randf_range(0.08, 0.26), randf_range(0.12, 0.4), 0.02))
			shard.material_override = mat
			shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(shard)
			var start := global_transform * Vector3(randf_range(-0.45, 0.45) * size.x, randf_range(0.1, 0.95) * size.y, 0)
			shard.global_position = start
			shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
			var fall := create_tween().set_parallel(true)
			var land := Vector3(start.x + randf_range(-0.9, 0.9), global_position.y + 0.02, start.z + randf_range(-0.9, 0.9))
			fall.tween_property(shard, "global_position", land, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			fall.tween_property(shard, "rotation", shard.rotation + Vector3(4, 2, 3), 0.45)
			fall.chain().tween_interval(1.5)
			fall.chain().tween_property(shard, "scale", Vector3.ZERO, 0.4)
			fall.chain().tween_callback(shard.queue_free)
	for path in targets:
		var t := get_node_or_null(path)
		if t and t.has_method("activate"):
			t.activate()


## A level loaded with this already broken, as a part's stops does.
func deactivate(instant: bool = false) -> void:
	shatter(instant)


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
	_glass.clear()
	var paint := Toon.make(frame_color)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var w := size.x
	var h := size.y
	for side: float in [-1.0, 1.0]:
		_add(Toon.rounded_box(Vector3(0.16, h + 0.16, 0.22), 0.04, 2), paint, Vector3(side * (w * 0.5 + 0.08), h * 0.5, 0))
		_add(Toon.sphere(0.07), brass, Vector3(side * (w * 0.5 + 0.08), h + 0.12, 0))
	_add(Toon.rounded_box(Vector3(w + 0.32, 0.16, 0.22), 0.04, 2), paint, Vector3(0, h + 0.08, 0))
	_add(Toon.rounded_box(Vector3(w + 0.32, 0.1, 0.22), 0.03, 2), paint, Vector3(0, 0.05, 0))
	var glass_mat := Toon.make(GLASS, 0.15, 0.9, 1.0)
	glass_mat.set_shader_parameter("gloss", 90.0)
	var pane := _add(Toon.box(Vector3(w, h - 0.1, 0.05)), glass_mat, Vector3(0, h * 0.5 + 0.05, 0))
	pane.transparency = 0.35
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.append(pane)
	for k in 2:
		var streak := _add(Toon.box(Vector3(0.08, h * 0.55, 0.06)), Toon.glow(Color(1, 1, 1), 0.3),
				Vector3(-w * 0.2 + k * 0.18, h * 0.55, 0))
		streak.rotation.z = 0.45
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glass.append(streak)
	for side: float in [-1.0, 1.0]:
		_shape(Vector3(0.16, h + 0.16, 0.22), Vector3(side * (w * 0.5 + 0.08), h * 0.5, 0))
	_shape(Vector3(w + 0.32, 0.16, 0.22), Vector3(0, h + 0.08, 0))
	_glass_shape = _shape(Vector3(w, h, 0.1), Vector3(0, h * 0.5, 0))
	if broken:
		_glass_shape.disabled = true
		for g in _glass:
			g.visible = false


func _shape(box: Vector3, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box
	cs.shape = shape
	cs.position = pos
	add_child(cs)
	_generated.append(cs)
	return cs


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	add_child(m)
	_generated.append(m)
	return m
