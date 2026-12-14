extends StaticBody3D
## Toy gate with candy-striped bars. Each activate() call (e.g. from a
## switch) lights one lamp on top; when all lamps are lit the bars sink and
## the way is open. The node's origin is the bottom centre of the gate.

@export var width := 3.0
@export var height := 2.2
@export var switches_needed := 1
@export var bar_color := Color(1.0, 0.45, 0.5)
@export var frame_color := Color(0.6, 0.45, 1.0)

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

	var frame := Toon.make(frame_color, 0.05, 0.3, 0.8)
	var post := Toon.rounded_box(Vector3(0.36, height + 0.3, 0.5), 0.12)
	for side: float in [-1.0, 1.0]:
		_mesh(self, post, frame, Vector3(side * (width * 0.5 + 0.18), (height + 0.3) * 0.5, 0))
		_mesh(self, Toon.sphere(0.2), frame, Vector3(side * (width * 0.5 + 0.18), height + 0.4, 0))
	_mesh(self, Toon.rounded_box(Vector3(width + 0.4, 0.3, 0.45), 0.1), frame, Vector3(0, height + 0.15, 0))

	# Lamps: one per switch needed.
	for i in switches_needed:
		var lamp := Toon.make(Color(0.5, 0.5, 0.6), 0.0, 0.3, 1.0)
		var x := (i - (switches_needed - 1) * 0.5) * 0.55
		_mesh(self, Toon.sphere(0.13), lamp, Vector3(x, height + 0.38, 0.12))
		_lamps.append(lamp)

	_bars = Node3D.new()
	add_child(_bars)
	var stripe_a := Toon.make(bar_color, 0.05, 0.3, 0.9)
	var stripe_b := Toon.make(Color(1, 1, 1), 0.05, 0.3, 0.9)
	var count := maxi(2, int(width / 0.42))
	for i in count:
		var x := (i + 0.5) / count * width - width * 0.5
		var segments := 4
		for s in segments:
			var seg_h := height / segments
			_mesh(_bars, Toon.cylinder(0.08, 0.08, seg_h), stripe_a if s % 2 == 0 else stripe_b, Vector3(x, seg_h * (s + 0.5), 0))


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func activate() -> void:
	if _open or _count >= switches_needed:
		return
	_lamps[_count].set_shader_parameter("albedo", Color(0.4, 1.0, 0.6))
	_lamps[_count].set_shader_parameter("emission_strength", 1.2)
	_count += 1
	if _count < switches_needed:
		Sfx.play("click", 1.2, 0.0, 0.0)
		var left := switches_needed - _count
		get_tree().call_group("hud", "show_hint", "The gate needs %d more switch%s!" % [left, "" if left == 1 else "es"], 3.0)
		return
	_open = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(0.3)
	tw.tween_property(_bars, "scale:y", 0.02, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_shape.set_deferred("disabled", true)
		_bars.visible = false
		Fx.sparkle(self, global_position + Vector3.UP * 1.0, Color(0.5, 1.0, 0.7), 24)
		Sfx.play("reveal", 0.8, 0.0, 0.0)
	)
	Sfx.play("switch", 0.8, 0.0, 0.0)
	get_tree().call_group("hud", "show_hint", "The gate is open!", 2.5)
