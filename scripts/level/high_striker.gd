class_name HighStriker
extends StaticBody3D
## A carnival high striker: punch the pad and the puck runs up the tower to
## ring the bell. Only Raff's gauntlet hits hard enough. Ringing it calls
## activate() on every node in `targets`, and it stays rung.
## The node's origin is the bottom centre; the pad faces +Z.

@export var targets: Array[NodePath] = []
@export var tower_height := 3.2

## Read by Raff's punch: how close the hit has to land to punch_target().
var punch_radius := 0.9

const BULBS := 7
const PAD_HEIGHT := 0.8

var _rung := false
var _puck: Node3D
var _bell: Node3D
var _pad: Node3D
var _bulbs: Array[StandardMaterial3D] = []
var _hint_cooldown := 0.0
var _near: PlayableCharacter


func _enter_tree() -> void:
	add_to_group("punchable")


func _ready() -> void:
	var red := Toon.make_surface(Palette.RED)
	var cream := Toon.make_surface(Palette.CREAM)
	var wood := Toon.make_surface(Palette.WOOD_DARK)
	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	var iron := Toon.world_metal(Palette.IRON)

	# Plinth with the strike pad on a post at the front.
	_mesh(self, Toon.rounded_box(Vector3(1.3, 0.45, 1.0), 0.05), red, Vector3(0, 0.225, -0.15))
	_mesh(self, Toon.box(Vector3(1.36, 0.08, 1.06)), cream, Vector3(0, 0.42, -0.15))
	_mesh(self, Toon.cylinder(0.07, 0.09, PAD_HEIGHT - 0.4), iron, Vector3(0, 0.45 + (PAD_HEIGHT - 0.45) * 0.5, 0.2))
	_pad = Node3D.new()
	_pad.position = Vector3(0, PAD_HEIGHT, 0.24)
	add_child(_pad)
	var face := _mesh(_pad, Toon.cylinder(0.26, 0.26, 0.08), brass, Vector3.ZERO)
	face.rotation.x = PI / 2
	var eye := _mesh(_pad, Toon.cylinder(0.14, 0.14, 0.09), red, Vector3(0, 0, 0.005))
	eye.rotation.x = PI / 2
	var dot := _mesh(_pad, Toon.cylinder(0.06, 0.06, 0.1), cream, Vector3(0, 0, 0.01))
	dot.rotation.x = PI / 2

	# Tower: a painted board with a brass rail for the puck, bulbs up each side.
	var board_z := -0.4
	_mesh(self, Toon.box(Vector3(0.42, tower_height, 0.12)), wood, Vector3(0, 0.45 + tower_height * 0.5, board_z))
	var bands: Array[Color] = [Palette.TEAL, Palette.CREAM, Palette.SIGNAL, Palette.CREAM, Palette.RED]
	for i in bands.size():
		var band_h := tower_height / bands.size()
		_mesh(self, Toon.box(Vector3(0.3, band_h * 0.92, 0.13)), Toon.make_surface(bands[i]),
				Vector3(0, 0.45 + band_h * (i + 0.5), board_z + 0.005))
	_mesh(self, Toon.cylinder(0.025, 0.025, tower_height), brass, Vector3(0, 0.45 + tower_height * 0.5, board_z + 0.12))
	# One material per row of two bulbs, so lighting a row is one change.
	for i in BULBS:
		var y := 0.45 + tower_height * (i + 0.5) / BULBS
		var m := Toon.glow(Palette.BULB.darkened(0.6))
		_bulbs.append(m)
		for x: float in [-0.18, 0.18]:
			_mesh(self, Toon.sphere(0.04), m, Vector3(x, y, board_z + 0.07))
	_puck = Node3D.new()
	_puck.position = Vector3(0, 0.55, board_z + 0.12)
	add_child(_puck)
	_mesh(_puck, Toon.cylinder(0.09, 0.09, 0.12), iron, Vector3.ZERO)

	# Bell on a bracket at the top.
	var top := 0.45 + tower_height
	_mesh(self, Toon.box(Vector3(0.5, 0.08, 0.3)), iron, Vector3(0, top + 0.04, board_z))
	_bell = Node3D.new()
	_bell.position = Vector3(0, top + 0.08, board_z + 0.1)
	add_child(_bell)
	_mesh(_bell, Toon.cylinder(0.08, 0.22, 0.3), brass, Vector3(0, 0.15, 0))
	_mesh(_bell, Toon.sphere(0.06), brass, Vector3(0, 0.32, 0))

	var cs := CollisionShape3D.new()
	var plinth := BoxShape3D.new()
	plinth.size = Vector3(1.3, 0.45, 1.0)
	cs.shape = plinth
	cs.position = Vector3(0, 0.225, -0.15)
	add_child(cs)
	var tower_cs := CollisionShape3D.new()
	var tower := BoxShape3D.new()
	tower.size = Vector3(0.6, tower_height, 0.3)
	tower_cs.shape = tower
	tower_cs.position = Vector3(0, 0.45 + tower_height * 0.5, board_z)
	add_child(tower_cs)
	var post_cs := CollisionShape3D.new()
	var post := BoxShape3D.new()
	post.size = Vector3(0.55, 0.55, 0.2)
	post_cs.shape = post
	post_cs.position = Vector3(0, PAD_HEIGHT, 0.2)
	add_child(post_cs)

	# Hints when someone walks up to it.
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 2
	var zone_cs := CollisionShape3D.new()
	var zone_shape := BoxShape3D.new()
	zone_shape.size = Vector3(2.4, 2.0, 2.0)
	zone_cs.shape = zone_shape
	zone_cs.position = Vector3(0, 1.0, 1.2)
	zone.add_child(zone_cs)
	add_child(zone)
	zone.body_entered.connect(func(b: Node3D) -> void:
		if b is PlayableCharacter:
			_near = b
	)
	zone.body_exited.connect(func(b: Node3D) -> void:
		if b == _near:
			_near = null
	)


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	if _rung or _near == null or not _near.player_controlled or _hint_cooldown > 0.0:
		return
	_hint_cooldown = 6.0
	var key := "PUNCH" if DisplayServer.is_touchscreen_available() else "X / Shift / gamepad X"
	var text := "Bud can't swing hard enough for this. Swap to Raff." if _near is Bud \
			else "Hit the pad with the gauntlet (%s) to ring the bell." % key
	get_tree().call_group("hud", "show_hint", text, 3.5)


## Where Raff's punch has to land: the brass pad.
func punch_target() -> Vector3:
	return _pad.global_position


## Called by Raff's punch.
func punched(_by: Node3D) -> void:
	if _rung:
		return
	_rung = true
	Sfx.play("smash", 1.4, -4.0, 0.0)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pad.position.z -= 0.08
	tw.tween_property(_pad, "position:z", _pad.position.z + 0.08, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var climb := create_tween()
	climb.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	climb.tween_method(_climb, 0.0, 1.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	climb.tween_callback(_ring)


func _climb(f: float) -> void:
	_puck.position.y = lerpf(0.55, 0.45 + tower_height - 0.1, f)
	var lit := int(f * BULBS + 0.5)
	for i in _bulbs.size():
		_bulbs[i].albedo_color = Palette.BULB if i < lit else Palette.BULB.darkened(0.6)


func _ring() -> void:
	Sfx.play("bell", 1.0, 0.0, 0.0)
	Fx.sparkle(self, _bell.global_position, Palette.BULB, 24)
	var wobble := create_tween()
	wobble.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in 4:
		wobble.tween_property(_bell, "rotation:z", 0.35 * (1 if i % 2 == 0 else -1) * (1.0 - i * 0.22), 0.08)
	wobble.tween_property(_bell, "rotation:z", 0.0, 0.1)
	for path in targets:
		var n := get_node_or_null(path)
		if n and n.has_method("activate"):
			n.activate()
