@tool
class_name Checkpoint
extends StaticBody3D
## A signal lantern on an iron post. It sits dark with a red ember until
## Raff or Bud comes close, then lights teal. A character who has reached
## it comes back beside it after a fall (see PlayableCharacter.checkpoint),
## until they reach another. Each character keeps their own: Bud lighting a
## lantern doesn't move Raff's. The post is solid. The node's origin is the
## foot of the post, and the characters come back in front of it, along
## its +Z.

## The first time anyone reaches it.
signal lit(checkpoint: Checkpoint)
## Every time a character reaches it.
signal reached(checkpoint: Checkpoint, by: PlayableCharacter)

const UNLIT := Color(0.55, 0.14, 0.1)
const REACH := 1.8

@export var height := 2.4:
	set(value):
		height = value
		_queue_rebuild()

var is_lit := false

var _generated: Array[Node] = []
var _pending := false
var _flame: StandardMaterial3D
var _flame_mesh: MeshInstance3D
var _time := 0.0


func _ready() -> void:
	add_to_group("checkpoints")
	_rebuild()
	if Engine.is_editor_hint():
		return
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = REACH
	shape.height = 3.0
	cs.shape = shape
	cs.position.y = 1.0
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _flame == null:
		return
	_time += delta
	var f := 0.92 + 0.05 * sin(_time * 6.0) + 0.03 * sin(_time * 11.0)
	_flame.albedo_color = (Palette.GLOW_TEAL if is_lit else UNLIT) * f


## Where a character comes back after a fall: Raff (0) on the right, Bud (1)
## on the left, in front of the post.
func spot(index: int) -> Vector3:
	var side := 0.7 if index == 0 else -0.7
	return global_transform * Vector3(side, 0.05, 1.1)


func light_up() -> void:
	if is_lit:
		return
	is_lit = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_flame_mesh.scale = Vector3.ONE * 0.4
	tw.tween_property(_flame_mesh, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var top := global_position + Vector3.UP * (height + 0.25)
	Fx.sparkle(self, top, Palette.GLOW_TEAL, 22)
	Fx.ring_pop(self, global_position + Vector3.UP * 0.05, Palette.GLOW_TEAL, REACH * 2.0)
	Sfx.play_at("checkpoint", top)
	lit.emit(self)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayableCharacter:
		light_up()
		reached.emit(self, body as PlayableCharacter)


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
	var iron := Toon.world_metal(Color(0.16, 0.16, 0.2), 0.5)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var red := Toon.make(Palette.RED)
	_add(Toon.cylinder(0.24, 0.3, 0.26), iron, Vector3(0, 0.13, 0))
	_add(Toon.cylinder(0.06, 0.08, height), iron, Vector3(0, height * 0.5, 0))
	# Painted bands, so it reads as a signal and not a street lamp.
	for y: float in [0.6, 0.9, 1.2]:
		_add(Toon.cylinder(0.085, 0.085, 0.12), red if int(y * 10) % 2 == 0 else Toon.make(Palette.CREAM), Vector3(0, y, 0))
	# Lantern: a brass cage round a fat glass, with a cap and a ring to hang it by.
	var top := height
	_add(Toon.cylinder(0.2, 0.14, 0.08), brass, Vector3(0, top, 0))
	_flame = Toon.glow(UNLIT)
	_flame_mesh = _add(Toon.sphere(0.17), _flame, Vector3(0, top + 0.25, 0))
	_flame_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:
		var a := TAU * i / 6.0
		_add(Toon.box(Vector3(0.03, 0.46, 0.03)), brass, Vector3(cos(a) * 0.2, top + 0.25, sin(a) * 0.2))
	_add(Toon.cylinder(0.04, 0.24, 0.16), brass, Vector3(0, top + 0.54, 0))
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.05
	torus.outer_radius = 0.09
	ring.mesh = torus
	ring.material_override = brass
	ring.rotation.x = PI / 2
	ring.position = Vector3(0, top + 0.7, 0)
	add_child(ring)
	_generated.append(ring)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.18
	shape.height = height
	cs.shape = shape
	cs.position.y = height * 0.5
	add_child(cs)
	_generated.append(cs)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	add_child(m)
	_generated.append(m)
	return m
