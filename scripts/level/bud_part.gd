@tool
class_name BudPart
extends Area3D
## One of the parts the levels give back (see Parts): one of Bud's, or a
## piece for Raff's gauntlet. It turns slowly under a beam of light so it can
## be spotted from a distance. Either character can pick it up; the game
## scene records it, gives the ability back and shows its card. The game
## scene removes it when the profile already has the part.

signal collected(part_id: String, by: PlayableCharacter)

@export_enum("jets", "plug", "slam", "spring", "lamp", "speaker", "magnet", "clamp") var part_id := "jets":
	set(value):
		part_id = value
		if is_inside_tree():
			_build()
## Starts out of sight, and drops into place when something calls
## activate(), such as a high striker ringing.
@export var hidden_until_activated := false
## Rides this part was running. Taking it calls deactivate() on each of them,
## and they stay stopped on later visits.
@export var stops: Array[NodePath] = []
## Off for a ride the level can't be finished without, such as the Big
## Wheel: then a restart or a later visit, with the part already found, finds
## it running again.
@export var rides_stay_stopped := true

const BEAM_HEIGHT := 7.0

var _root: Node3D
var _beam: MeshInstance3D
var _time := 0.0
var _taken := false


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group("bud_parts")


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	cs.shape = shape
	add_child(cs)
	_build()
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	if hidden_until_activated:
		visible = false
		monitoring = false


## Drops the part in from above, for a part that starts hidden.
func activate() -> void:
	if visible or _taken:
		return
	visible = true
	var rest := _root.position
	_root.position.y += 2.5
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(_root, "position", rest, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		monitoring = true
		Fx.dust(self, global_position + Vector3.DOWN * 0.4, 8, true)
	)
	Sfx.play("pop", 0.8, 0.0, 0.0)


## Stops the rides in `stops`: slowly when the part is taken, at once when
## the level loads with the part already found (unless rides_stay_stopped is
## off).
func stop_rides(instant: bool) -> void:
	if instant and not rides_stay_stopped:
		return
	for path in stops:
		var ride := get_node_or_null(path)
		if ride and ride.has_method("deactivate"):
			ride.call("deactivate", instant)


func _build() -> void:
	if _root:
		_root.queue_free()
	if _beam:
		_beam.queue_free()
	_root = Node3D.new()
	add_child(_root)
	match part_id:
		"jets":
			_build_jets()
		"plug":
			_build_plug()
		"slam":
			_build_slam()
		"spring":
			_build_spring()
		"lamp":
			_build_lamp()
		"speaker":
			_build_speaker()
		"magnet":
			_build_magnet()
		"clamp":
			_build_clamp()
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.42
	cyl.height = BEAM_HEIGHT
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 20
	_beam.mesh = cyl
	_beam.material_override = _beam_material()
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position.y = BEAM_HEIGHT * 0.5 - 0.6
	add_child(_beam)


## Teal light, strongest at the foot of the beam and fading out upward.
func _beam_material() -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(Palette.GLOW_TEAL, 0.0), Color(Palette.GLOW_TEAL, 0.32)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 4
	tex.height = 64
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = tex
	return m


## His two soup-can jets on a strap, about three times life size.
func _build_jets() -> void:
	var chrome := Toon.make(Color(0.78, 0.8, 0.86), 0.15, 0.4, 0.9)
	var paint := Toon.make(Color(0.72, 0.2, 0.17), 0.15)
	var cream := Toon.make(Palette.CREAM, 0.15)
	var iron := Toon.make(Palette.IRON)
	var leather := Toon.make(Palette.WOOD_DARK)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.15
		_mesh(Toon.rounded_cylinder(0.13, 0.34, 0.03, 24, 2), chrome, Vector3(x, 0, 0))
		var label := paint if side < 0.0 else cream
		var stripe := cream if side < 0.0 else paint
		_mesh(Toon.cylinder(0.137, 0.137, 0.15), label, Vector3(x, 0.015, 0))
		_mesh(Toon.cylinder(0.139, 0.139, 0.035), stripe, Vector3(x, 0.015, 0))
		_mesh(Toon.cylinder(0.09, 0.13, 0.07), iron, Vector3(x, -0.2, 0))
	_mesh(Toon.rounded_box(Vector3(0.5, 0.06, 0.05), 0.02, 2), leather, Vector3(0, 0.08, 0.13))
	_mesh(Toon.rounded_box(Vector3(0.5, 0.06, 0.05), 0.02, 2), leather, Vector3(0, 0.08, -0.13))


## A coil of frayed cable ending in his plug, a bit over life size.
func _build_plug() -> void:
	_root.scale = Vector3.ONE * 1.3
	var rubber := Toon.make(Color(0.11, 0.11, 0.13), 0.1, 0.45)
	var tape := Toon.make(Palette.CREAM, 0.15)
	var iron := Toon.make(Palette.IRON, 0.1)
	var brass := Toon.make(Palette.BRASS, 0.3, 0.4, 0.9)
	for i in 3:
		var loop := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.17 - i * 0.012
		torus.outer_radius = 0.215 - i * 0.012
		loop.mesh = torus
		loop.material_override = rubber
		loop.position.y = -0.12 + i * 0.05
		_root.add_child(loop)
	_mesh(Toon.cylinder(0.026, 0.026, 0.06), tape, Vector3(0.19, -0.02, 0), Vector3(PI / 2, 0, 0))
	# The free end rises out of the coil to the plug.
	_mesh(Toon.cylinder(0.022, 0.022, 0.26), rubber, Vector3(0.05, 0.08, 0.0), Vector3(0, 0, 0.9))
	_mesh(Toon.rounded_box(Vector3(0.15, 0.11, 0.16), 0.035, 3), iron, Vector3(-0.08, 0.2, 0))
	for z: float in [-0.036, 0.036]:
		_mesh(Toon.rounded_box(Vector3(0.1, 0.04, 0.018), 0.006, 2), brass, Vector3(-0.19, 0.2, z))


## The high striker's iron weight, with a lug on top to bolt it on by.
func _build_slam() -> void:
	var iron := Toon.make(Palette.IRON, 0.15, 0.35, 0.6)
	var brass := Toon.make(Palette.BRASS, 0.3, 0.4, 0.9)
	var red := Toon.make(Palette.RED, 0.15)
	_mesh(Toon.rounded_cylinder(0.22, 0.3, 0.05, 24, 2), iron, Vector3.ZERO)
	_mesh(Toon.cylinder(0.226, 0.226, 0.07), red, Vector3(0, 0.02, 0))
	_mesh(Toon.cylinder(0.228, 0.228, 0.02), brass, Vector3(0, 0.07, 0))
	_mesh(Toon.cylinder(0.228, 0.228, 0.02), brass, Vector3(0, -0.03, 0))
	var lug := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.05
	ring.outer_radius = 0.085
	lug.mesh = ring
	lug.material_override = brass
	lug.position = Vector3(0, 0.22, 0)
	lug.rotation = Vector3(PI / 2, 0, 0)
	_root.add_child(lug)


## His back-leg spring, a good deal over life size, capped with iron plates.
func _build_spring() -> void:
	var chrome := Toon.make(Color(0.78, 0.8, 0.86), 0.15, 0.4, 0.9)
	var iron := Toon.make(Palette.IRON, 0.1)
	for i in 6:
		var coil := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.13
		torus.outer_radius = 0.17
		coil.mesh = torus
		coil.material_override = chrome
		coil.position.y = -0.2 + i * 0.08
		coil.rotation.x = 0.16 if i % 2 == 0 else -0.16
		_root.add_child(coil)
	_mesh(Toon.rounded_cylinder(0.19, 0.05, 0.015, 24, 2), iron, Vector3(0, -0.27, 0))
	_mesh(Toon.rounded_cylinder(0.19, 0.05, 0.015, 24, 2), iron, Vector3(0, 0.27, 0))


## His screen lamp: a brass-hooded bulb on a bracket, glowing.
func _build_lamp() -> void:
	var brass := Toon.make(Palette.BRASS, 0.3, 0.4, 0.9)
	var iron := Toon.make(Palette.IRON, 0.1)
	_mesh(Toon.cylinder(0.08, 0.22, 0.18), brass, Vector3(0, 0.12, 0))
	var bulb := MeshInstance3D.new()
	bulb.mesh = Toon.sphere(0.13)
	bulb.material_override = Toon.glow(Color(0.8, 1.0, 1.0))
	bulb.position = Vector3(0, -0.02, 0)
	_root.add_child(bulb)
	_mesh(Toon.cylinder(0.15, 0.15, 0.04), brass, Vector3(0, -0.12, 0))
	_mesh(Toon.rounded_box(Vector3(0.05, 0.3, 0.05), 0.015, 2), iron, Vector3(0, -0.28, 0))
	_mesh(Toon.rounded_cylinder(0.14, 0.04, 0.012, 20, 2), iron, Vector3(0, -0.44, 0))


## His speaker: a brass horn on a little iron box, three times life size.
func _build_speaker() -> void:
	var brass := Toon.make(Palette.BRASS, 0.3, 0.4, 0.9)
	var iron := Toon.make(Palette.IRON, 0.1)
	var rubber := Toon.make(Color(0.11, 0.11, 0.13), 0.1, 0.45)
	_mesh(Toon.rounded_box(Vector3(0.22, 0.22, 0.22), 0.04, 2), iron, Vector3(0, -0.1, -0.1))
	_mesh(Toon.cylinder(0.24, 0.06, 0.4), brass, Vector3(0, 0.02, 0.18), Vector3(PI / 2, 0, 0))
	_mesh(Toon.cylinder(0.2, 0.2, 0.02), rubber, Vector3(0, 0.02, 0.39), Vector3(PI / 2, 0, 0))


## His magnet: a red horseshoe with chrome tips, about three times life size.
func _build_magnet() -> void:
	var red := Toon.make(Palette.RED, 0.15)
	var chrome := Toon.make(Color(0.78, 0.8, 0.86), 0.15, 0.4, 0.9)
	var shoe := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.12
	torus.outer_radius = 0.24
	shoe.mesh = torus
	shoe.material_override = red
	shoe.rotation.x = PI / 2
	shoe.scale = Vector3(1.0, 0.7, 1.0)
	_root.add_child(shoe)
	# Cover the bottom of the ring so it reads as a horseshoe.
	for side: float in [-1.0, 1.0]:
		_mesh(Toon.rounded_box(Vector3(0.12, 0.22, 0.09), 0.03, 2), red, Vector3(side * 0.18, -0.12, 0))
		_mesh(Toon.rounded_box(Vector3(0.125, 0.07, 0.095), 0.02, 2), chrome, Vector3(side * 0.18, -0.25, 0))
	_mesh(Toon.box(Vector3(0.24, 0.24, 0.1)), Toon.make(Palette.INDIGO), Vector3(0, -0.12, 0))


## A gondola clamp for Raff's gauntlet: two brass jaws on a pin.
func _build_clamp() -> void:
	_root.scale = Vector3.ONE * 1.5
	var brass := Toon.make(Palette.BRASS, 0.3, 0.4, 0.9)
	var iron := Toon.make(Palette.IRON, 0.1)
	for side: float in [-1.0, 1.0]:
		_mesh(Toon.rounded_box(Vector3(0.06, 0.3, 0.08), 0.02, 2), brass, Vector3(side * 0.12, 0.0, 0), Vector3(0, 0, side * 0.2))
		_mesh(Toon.rounded_box(Vector3(0.1, 0.05, 0.09), 0.015, 2), brass, Vector3(side * 0.07, -0.16, 0))
	_mesh(Toon.cylinder(0.04, 0.04, 0.32), iron, Vector3(0, 0.13, 0), Vector3(0, 0, PI / 2))


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	_root.add_child(mi)


func _physics_process(delta: float) -> void:
	if _taken or not visible:
		return
	_time += delta
	_root.rotation.y += 1.2 * delta
	_root.position.y = sin(_time * 2.0) * 0.08
	if Engine.is_editor_hint():
		return
	if fmod(_time, 1.6) < delta:
		Fx.sparkle(self, global_position + Vector3.UP * 0.1, Palette.GLOW_TEAL, 3)


func _on_body_entered(body: Node3D) -> void:
	if _taken or not body is PlayableCharacter:
		return
	_taken = true
	remove_from_group("bud_parts")
	set_deferred("monitoring", false)
	collected.emit(part_id, body as PlayableCharacter)
	stop_rides(false)
	Sfx.play("part", 1.0, 0.0, 0.0)
	Fx.sparkle(self, _root.global_position, Palette.GLOW_TEAL, 30)
	Fx.ring_pop(self, _root.global_position, Palette.BULB, 2.4)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_parallel(true)
	tw.tween_property(_root, "position:y", _root.position.y + 1.2, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_root, "rotation:y", _root.rotation.y + TAU * 2.0, 0.4)
	tw.tween_property(_beam, "scale", Vector3(0.0, 1.0, 0.0), 0.4)
	tw.chain().tween_property(_root, "scale", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
