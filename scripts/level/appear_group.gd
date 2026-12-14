extends Node3D
## Child platforms stay hidden below until activate() is called; then they
## pop up into place one by one. Arrange the children in the editor where
## they should end up.

@export var delay_between := 0.3
@export var rise_height := 4.0

var _homes: Array[Vector3] = []
var _active := false


func _ready() -> void:
	for child in get_children():
		var c := child as Node3D
		_homes.append(c.position)
		c.position.y -= rise_height
		c.visible = false
		_set_solid(c, false)


func _set_solid(n: Node3D, on: bool) -> void:
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 1 if on else 0


func activate() -> void:
	if _active:
		return
	_active = true
	var kids := get_children()
	for i in kids.size():
		var c := kids[i] as Node3D
		await get_tree().create_timer(delay_between).timeout
		c.visible = true
		var tw := c.create_tween()
		tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(c, "position", _homes[i], 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_set_solid.bind(c, true))
		tw.tween_callback(func() -> void: Fx.dust(c, c.global_position + Vector3.UP * 0.5, 6, true))
		Sfx.play("pop", 0.85 + i * 0.08, 0.0, 0.0)
