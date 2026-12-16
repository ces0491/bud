@tool
class_name SlamPlate
extends StaticBody3D
## A sideshow strength test laid flat: an iron plate in a ring of bulbs, with a
## bullseye painted on it. Walking on it does nothing; Raff's slam drives it
## down, lights the ring and calls activate() on every node in `targets`. It
## stays down. The node's origin is the centre of the floor under it.

@export var targets: Array[NodePath] = []

const RADIUS := 1.0
const HEIGHT := 0.16
const BULBS := 12

## Read by Raff's slam: how close the landing has to be to slam_target().
var slam_radius := 1.5

var _pressed := false
var _plate: Node3D
var _bulbs: Array[StandardMaterial3D] = []
var _hint_cooldown := 0.0
var _near: PlayableCharacter
var _time := 0.0


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group("slammable")


func _ready() -> void:
	var iron := Toon.world_metal(Palette.IRON)
	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	_mesh(self, Toon.rounded_cylinder(RADIUS + 0.3, 0.1, 0.03), brass, Vector3(0, 0.05, 0))
	for i in BULBS:
		var a := TAU * i / BULBS
		var m := Toon.glow(Palette.BULB.darkened(0.6))
		_bulbs.append(m)
		var bulb := _mesh(self, Toon.sphere(0.07), m, Vector3(cos(a), 0, sin(a)) * (RADIUS + 0.16) + Vector3.UP * 0.12)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_plate = Node3D.new()
	_plate.position.y = HEIGHT
	add_child(_plate)
	_mesh(_plate, Toon.rounded_cylinder(RADIUS, 0.08, 0.025), iron, Vector3(0, -0.04, 0))
	var rings: Array[Color] = [Palette.RED, Palette.CREAM, Palette.RED, Palette.CREAM]
	for i in rings.size():
		var r := RADIUS * (0.82 - i * 0.2)
		var ring := _mesh(_plate, Toon.cylinder(r, r, 0.012), Toon.make_surface(rings[i]), Vector3(0, 0.006 + i * 0.002, 0))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS + 0.3
	shape.height = HEIGHT
	cs.shape = shape
	cs.position.y = HEIGHT * 0.5
	add_child(cs)

	if Engine.is_editor_hint():
		return
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 2
	var zone_cs := CollisionShape3D.new()
	var zone_shape := CylinderShape3D.new()
	zone_shape.radius = RADIUS + 0.4
	zone_shape.height = 1.2
	zone_cs.shape = zone_shape
	zone_cs.position.y = 0.6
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
	if Engine.is_editor_hint():
		return
	_time += delta
	if _pressed:
		return
	# Bulbs chase round the ring, inviting a go.
	var lit := int(_time * 10.0) % BULBS
	for i in _bulbs.size():
		_bulbs[i].albedo_color = Palette.BULB if (i - lit + BULBS) % 4 == 0 else Palette.BULB.darkened(0.6)
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	if _near == null or not _near.player_controlled or _hint_cooldown > 0.0:
		return
	_hint_cooldown = 8.0
	var text := ""
	if _near is Raff and (_near as Raff).can_slam():
		var key := "PUNCH" if DisplayServer.is_touchscreen_available() else "X / Shift / gamepad X"
		text = "A strength test. Jump, then punch (%s) in mid-air to slam down on the plate." % key
	elif _near is Raff:
		text = "The plate doesn't budge when Raff stamps on it. It wants something heavier."
	else:
		text = "Bud's far too light to shift this plate."
	get_tree().call_group("hud", "show_hint", text, 3.5)


func is_pressed() -> bool:
	return _pressed


## Where a slam has to land: the middle of the plate.
func slam_target() -> Vector3:
	return global_position + Vector3.UP * HEIGHT


## Called by Raff's slam.
func slammed(_by: Node3D) -> void:
	if _pressed:
		return
	_pressed = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(_plate, "position:y", HEIGHT - 0.08, 0.12).set_ease(Tween.EASE_OUT)
	for m in _bulbs:
		m.albedo_color = Palette.BULB
	Sfx.play("bell", 0.85, 0.0, 0.0)
	Fx.sparkle(self, global_position + Vector3.UP * 0.3, Palette.BULB, 24)
	for path in targets:
		var n := get_node_or_null(path)
		if n and n.has_method("activate"):
			n.activate()
