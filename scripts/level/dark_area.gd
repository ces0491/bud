class_name DarkArea
extends Area3D
## A room or tunnel with the lights down. Scenery inside its box goes dark
## except near Bud's lamp and where its beam lands, and while Bud is inside
## with his lamp back, his screen shines (see Bud and LampBeam). Glowing
## things (bulbs, eyes, paint that glows) stay lit, and the characters are
## never darkened, so the player can always see who they're playing.
##
## With `darkness` at 0 it's a lit room where Bud's lamp still shines, for
## mirror puzzles. deactivate() turns the lights out: the darkness fades to
## `darkness_after`. A part's `stops` can call it, as the Hall of Mirrors'
## magic lantern does when Bud takes his lamp back out of it.
##
## The node's origin is the bottom centre of the box.

@export var size := Vector3(12, 6, 12)
@export_range(0.0, 1.0) var darkness := 0.85
## What deactivate() fades the darkness to, or below 0 to leave it alone.
@export var darkness_after := -1.0

const FADE_TIME := 1.6

## The toon materials of the scenery inside the box.
var _materials: Array[ShaderMaterial] = []
var _level: float = 0.0
var _fade: Tween


func _enter_tree() -> void:
	add_to_group("dark_areas")


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position.y = size.y * 0.5
	add_child(cs)
	_level = darkness
	# Platforms and pieces build their meshes in their own _ready(), some of
	# them deferred, so gather the materials once the level has settled.
	_gather.call_deferred()


## Whether `point` (in world space) is inside the box.
func holds(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 \
			and local.y >= 0.0 and local.y <= size.y


func _gather() -> void:
	var root := owner if owner != null else get_parent()
	if root == null:
		return
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		if _on_character(g) or not holds(g.global_position):
			continue
		var m := g.material_override as ShaderMaterial
		if m != null and m.shader == Toon.SHADER and not _materials.has(m):
			_materials.append(m)
	_apply()


## Whether `node` is part of Raff or Bud.
func _on_character(node: Node) -> bool:
	while node != null:
		if node.is_in_group("characters"):
			return true
		node = node.get_parent()
	return false


func _apply() -> void:
	for m in _materials:
		m.set_shader_parameter("darkness", _level)


func current_darkness() -> float:
	return _level


## The lights go out: fades to `darkness_after`, or straight there if
## `instant` (a level loaded with the part already taken).
func deactivate(instant: bool = false) -> void:
	if darkness_after < 0.0:
		return
	if _fade:
		_fade.kill()
	if instant:
		_set_level(darkness_after)
		return
	_fade = create_tween()
	_fade.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# A flicker or two before the lights die.
	_fade.tween_method(_set_level, _level, minf(darkness_after, 0.6), 0.12)
	_fade.tween_method(_set_level, 0.6, _level, 0.1)
	_fade.tween_method(_set_level, _level, darkness_after, FADE_TIME).set_trans(Tween.TRANS_SINE)
	Sfx.play("switch", 0.6, -2.0, 0.0)


func _set_level(v: float) -> void:
	_level = v
	_apply()
