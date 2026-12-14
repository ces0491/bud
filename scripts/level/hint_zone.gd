extends Area3D
## Invisible box that shows a HUD hint when the player-controlled character enters.

@export_multiline var text := ""
@export var size := Vector3(3, 3, 3)
@export var duration := 4.0
@export var once := false

var _shown := false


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
	if not body is PlayableCharacter or not (body as PlayableCharacter).player_controlled:
		return
	if once and _shown:
		return
	_shown = true
	get_tree().call_group("hud", "show_hint", text, duration)
