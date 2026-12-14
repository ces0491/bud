extends Node3D
## A few fluttering butterflies looping around this point.

const COLORS: Array[Color] = [Color(1.0, 0.55, 0.75), Color(1.0, 0.85, 0.3), Color(0.5, 0.75, 1.0), Color(0.7, 0.55, 1.0)]

@export var count := 3
@export var radius := 4.0
@export var height := 1.4

var _flies: Array[Node3D] = []
var _wings: Array[Array] = []
var _phases: Array[float] = []
var _time := 0.0


func _ready() -> void:
	var body_mat := Toon.make(Color(0.25, 0.2, 0.35))
	for i in count:
		var fly := Node3D.new()
		add_child(fly)
		var body := MeshInstance3D.new()
		body.mesh = Toon.capsule(0.02, 0.12)
		body.material_override = body_mat
		body.rotation.x = PI / 2
		fly.add_child(body)
		var wing_mat := Toon.make(COLORS[i % COLORS.size()], 0.15, 0.3)
		var pair: Array = []
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			fly.add_child(pivot)
			var wing := MeshInstance3D.new()
			wing.mesh = Toon.rounded_box(Vector3(0.16, 0.012, 0.13), 0.005, 2)
			wing.material_override = wing_mat
			wing.position = Vector3(0.085 * side, 0, 0)
			pivot.add_child(wing)
			pair.append(pivot)
		_flies.append(fly)
		_wings.append(pair)
		_phases.append(randf() * TAU)


func _physics_process(delta: float) -> void:
	_time += delta
	for i in _flies.size():
		var ph := _phases[i]
		var t := _time * 0.6 + ph
		var pos := Vector3(sin(t) * radius, height + sin(t * 2.3) * 0.5, cos(t * 0.8) * radius * 0.7)
		var ahead := Vector3(sin(t + 0.05) * radius, 0, cos((t + 0.05) * 0.8) * radius * 0.7)
		var fly := _flies[i]
		fly.position = pos
		var dir := ahead - Vector3(pos.x, 0, pos.z)
		if dir.length_squared() > 0.0001:
			fly.rotation.y = atan2(dir.x, dir.z)
		var flap := sin(_time * 24.0 + ph) * 1.0
		(_wings[i][0] as Node3D).rotation.z = -flap
		(_wings[i][1] as Node3D).rotation.z = flap
