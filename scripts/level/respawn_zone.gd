extends Area3D
## Invisible box that counts as a fall: the character you control goes back
## to its last lantern, the partner to its last safe spot. Use it for floors
## you shouldn't stand on (like the workbench far below).

@export var size := Vector3(60, 2, 60)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayableCharacter:
		(body as PlayableCharacter).call_deferred("_respawn")
