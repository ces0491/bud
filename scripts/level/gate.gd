extends StaticBody3D
## An iron portcullis between brass-capped posts. Each activate() call (e.g.
## from a switch) lights one signal lamp on the beam; when all the lamps are
## lit the portcullis winds up into the beam and the way is open. The node's
## origin is the bottom centre of the gate.

@export var width := 3.0
@export var height := 2.2
@export var switches_needed := 1
@export var bar_color := Palette.IRON
@export var frame_color := Color(0.2, 0.2, 0.25)

const LAMP_OFF := Color(0.35, 0.1, 0.1)

var _count := 0
var _bars: Node3D
var _lamps: Array[ShaderMaterial] = []
var _shape: CollisionShape3D
var _open := false


func _ready() -> void:
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 0.4)
	_shape.shape = box
	_shape.position.y = height * 0.5
	add_child(_shape)
	# The posts and the beam stay solid after the gate opens. That also lets
	# the camera see them and find a way past instead of looking through them.
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(0.36, height + 0.3, 0.5), Vector3(side * (width * 0.5 + 0.18), (height + 0.3) * 0.5, 0))
	_solid(Vector3(width + 0.72, 0.36, 0.5), Vector3(0, height + 0.15, 0))

	var frame := Toon.world_metal(frame_color, 0.5)
	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	var post := Toon.rounded_box(Vector3(0.36, height + 0.3, 0.5), 0.06)
	for side: float in [-1.0, 1.0]:
		var x := side * (width * 0.5 + 0.18)
		_mesh(self, post, frame, Vector3(x, (height + 0.3) * 0.5, 0))
		_mesh(self, Toon.cylinder(0.24, 0.24, 0.08), brass, Vector3(x, height + 0.34, 0))
		_mesh(self, Toon.sphere(0.15), brass, Vector3(x, height + 0.48, 0))
	_mesh(self, Toon.rounded_box(Vector3(width + 0.4, 0.34, 0.45), 0.05), frame, Vector3(0, height + 0.15, 0))
	_mesh(self, Toon.box(Vector3(width + 0.42, 0.06, 0.47)), brass, Vector3(0, height + 0.02, 0))

	# Signal lamps: one per switch needed, dim red until lit.
	for i in switches_needed:
		var lamp := Toon.make(LAMP_OFF, 0.0, 0.3, 1.0)
		var x := (i - (switches_needed - 1) * 0.5) * 0.55
		_mesh(self, Toon.cylinder(0.15, 0.15, 0.05), brass, Vector3(x, height + 0.17, 0.24))
		_mesh(self, Toon.sphere(0.12), lamp, Vector3(x, height + 0.17, 0.27))
		_lamps.append(lamp)

	# The grille hangs from the beam, so scaling it down winds it up.
	_bars = Node3D.new()
	_bars.position.y = height
	add_child(_bars)
	var iron := Toon.world_metal(bar_color, 0.5)
	var count := maxi(2, int(width / 0.42))
	for i in count:
		var x := (i + 0.5) / count * width - width * 0.5
		_mesh(_bars, Toon.box(Vector3(0.09, height - 0.12, 0.09)), iron, Vector3(x, -(height - 0.12) * 0.5, 0))
		var spike := CylinderMesh.new()
		spike.top_radius = 0.06
		spike.bottom_radius = 0.0
		spike.height = 0.16
		spike.radial_segments = 4
		_mesh(_bars, spike, brass, Vector3(x, -height + 0.04, 0))
	for f: float in [0.3, 0.7]:
		_mesh(_bars, Toon.box(Vector3(width - 0.1, 0.08, 0.13)), iron, Vector3(0, -height * f, 0))


func _solid(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = pos
	add_child(cs)


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func activate() -> void:
	if _open or _count >= switches_needed:
		return
	_lamps[_count].set_shader_parameter("albedo", Palette.GLOW_TEAL)
	_lamps[_count].set_shader_parameter("emission_strength", 1.2)
	_count += 1
	if _count < switches_needed:
		Sfx.play("click", 1.2, 0.0, 0.0)
		var left := switches_needed - _count
		get_tree().call_group("hud", "show_hint", "A lamp's lit. The gate needs %s more." % ("one" if left == 1 else str(left)), 3.0)
		return
	_open = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(0.3)
	tw.tween_property(_bars, "scale:y", 0.05, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		_shape.set_deferred("disabled", true)
		_bars.visible = false
		Fx.sparkle(self, global_position + Vector3.UP * height, Palette.BULB, 24)
		Sfx.play("reveal", 0.8, 0.0, 0.0)
	)
	Sfx.play("switch", 0.8, 0.0, 0.0)
	get_tree().call_group("hud", "show_hint", "The gate's open.", 2.5)
