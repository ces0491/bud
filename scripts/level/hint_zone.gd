extends Area3D
## Invisible box that shows a HUD hint when the player-controlled character
## enters. With `from_barker` set, the text is the Barker talking over Bud's
## screen instead. With `needs_part` set, it stays quiet until that part of
## Bud's has been found.

@export_multiline var text := ""
@export var size := Vector3(3, 3, 3)
@export var duration := 4.0
@export var once := false
@export var from_barker := false
@export var needs_part := ""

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
	if not needs_part.is_empty() and not PlayerProfile.has_part(needs_part):
		return
	_shown = true
	get_tree().call_group("hud", "show_broadcast" if from_barker else "show_hint", text, duration)
