@tool
class_name PowerSocket
extends StaticBody3D
## A squat iron junction box with a socket that only Bud's tail plug fits.
## While he's plugged in it calls activate() on every node in `targets`, and
## when he pulls out it calls deactivate() on the ones that have it, so a
## lift runs only as long as Bud stays put. The socket faces local +Z.

@export var targets: Array[NodePath] = []
## How high the conduit runs up from the box, to show where the power goes.
@export var conduit_height := 2.0:
	set(value):
		conduit_height = value
		if is_inside_tree():
			_build()

## Height of the socket above the floor: where Bud's plug sits when his tail
## is held out straight.
const PLUG_HEIGHT := 0.48
const BOX := Vector3(0.62, 0.78, 0.36)

var _bud: Bud
var _visual: Node3D
var _lamp: StandardMaterial3D
var _slots: StandardMaterial3D
var _area: Area3D
var _time := 0.0
var _spark_timer := 0.0
var _hint_cooldown := 0.0
var _told_how := false


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group("sockets")


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build()
	if Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.9
	shape.height = 1.6
	cs.shape = shape
	cs.position = Vector3(0, 0.8, 0.6)
	_area.add_child(cs)
	add_child(_area)


func _build() -> void:
	for child in get_children():
		if child != _area:
			child.queue_free()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = BOX
	cs.shape = shape
	cs.position.y = BOX.y * 0.5
	add_child(cs)

	_visual = Node3D.new()
	add_child(_visual)
	var iron := Toon.world_metal(Palette.IRON, 0.5)
	var dark := Toon.make(Color(0.12, 0.12, 0.15))
	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	var hazard := Toon.make(Palette.SIGNAL)
	_mesh(Toon.rounded_box(BOX, 0.05, 3), iron, Vector3(0, BOX.y * 0.5, 0))
	# Feet, a hazard stripe and rivets so it reads as carnival kit.
	for x: float in [-0.24, 0.24]:
		_mesh(Toon.rounded_box(Vector3(0.12, 0.06, 0.42), 0.02, 2), dark, Vector3(x, 0.03, 0))
	_mesh(Toon.rounded_box(Vector3(BOX.x + 0.01, 0.07, BOX.z + 0.01), 0.02, 2), hazard, Vector3(0, BOX.y - 0.12, 0))
	for x: float in [-0.24, 0.24]:
		for y: float in [0.12, BOX.y - 0.24]:
			_mesh(Toon.sphere(0.02), brass, Vector3(x, y, BOX.z * 0.5 + 0.005))
	# Brass faceplate with two slots for the prongs.
	_mesh(Toon.rounded_cylinder(0.13, 0.03, 0.01, 24, 2), brass, Vector3(0, PLUG_HEIGHT, BOX.z * 0.5 + 0.01),
			Vector3(PI / 2, 0, 0))
	_slots = Toon.glow(Color(0.25, 0.08, 0.06))
	for x: float in [-0.035, 0.035]:
		_mesh(Toon.box(Vector3(0.022, 0.07, 0.01)), _slots, Vector3(x, PLUG_HEIGHT, BOX.z * 0.5 + 0.027))
	# Signal lamp on top: dim red while idle, teal while powered.
	_lamp = Toon.glow(Color(0.55, 0.16, 0.14))
	_mesh(Toon.cylinder(0.07, 0.08, 0.05), dark, Vector3(0.18, BOX.y + 0.025, 0))
	_mesh(Toon.sphere(0.075), _lamp, Vector3(0.18, BOX.y + 0.08, 0))
	# Conduit up the back.
	if conduit_height > 0.0:
		_mesh(Toon.cylinder(0.045, 0.045, conduit_height), dark,
				Vector3(-0.16, BOX.y + conduit_height * 0.5, -0.08))
		_mesh(Toon.cylinder(0.065, 0.065, 0.06), brass, Vector3(-0.16, BOX.y + 0.03, -0.08))


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	_visual.add_child(mi)


## The middle of the socket, where Bud's plug goes.
func plug_point() -> Vector3:
	return to_global(Vector3(0, PLUG_HEIGHT, BOX.z * 0.5 + 0.03))


## Flat direction the socket faces.
func outward() -> Vector3:
	var z := global_basis.z
	z.y = 0.0
	return z.normalized()


func is_taken() -> bool:
	return _bud != null


## Called by Bud when he plugs in.
func plug_in(bud: Bud) -> void:
	_bud = bud
	_lamp.albedo_color = Palette.GLOW_TEAL
	_slots.albedo_color = Palette.GLOW_TEAL
	Sfx.play("plug", 1.0, 0.0, 0.0)
	Fx.sparkle(self, plug_point(), Palette.BULB, 18)
	Fx.ring_pop(self, plug_point(), Palette.GLOW_TEAL, 1.4)
	for path in targets:
		var n := get_node_or_null(path)
		if n and n.has_method("activate"):
			n.activate()


## Called by Bud when he pulls his plug out.
func pull_out() -> void:
	_bud = null
	_lamp.albedo_color = Color(0.55, 0.16, 0.14)
	_slots.albedo_color = Color(0.25, 0.08, 0.06)
	Sfx.play("unplug", 1.0, 0.0, 0.0)
	Fx.sparkle(self, plug_point(), Palette.BULB, 8)
	for path in targets:
		var n := get_node_or_null(path)
		if n and n.has_method("deactivate"):
			n.deactivate()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	if _bud != null:
		# The odd spark at the plug, and a lamp that flickers with the load.
		_spark_timer -= delta
		if _spark_timer <= 0.0:
			_spark_timer = randf_range(0.35, 0.9)
			Fx.sparkle(self, plug_point(), Palette.BULB, 3)
		_lamp.albedo_color = Palette.GLOW_TEAL.darkened(0.25 if fmod(_time, 1.3) < 0.05 else 0.0)
		return
	for body in _area.get_overlapping_bodies():
		if body is PlayableCharacter and (body as PlayableCharacter).player_controlled:
			_hint_for(body as PlayableCharacter)


func _hint_for(c: PlayableCharacter) -> void:
	if _hint_cooldown > 0.0:
		return
	if not c is Bud:
		_hint_cooldown = 6.0
		get_tree().call_group("hud", "show_hint", "Only Bud's tail plug fits that socket. Swap to Bud.", 3.5)
	elif not c.has_part("plug"):
		_hint_cooldown = 6.0
		get_tree().call_group("hud", "show_hint", "A socket. Bud's tail plug would fit it, if he had his tail.", 3.5)
	elif not _told_how:
		_told_how = true
		get_tree().call_group("hud", "show_hint",
				"Press %s to plug Bud in. Walk him away to unplug." % GameInput.ability_key("PLUG"), 4.5)
