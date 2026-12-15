extends Node3D
## A few fireflies wandering around this point at dusk, each blinking on its
## own slow rhythm.

@export var count := 4
@export var radius := 3.0
@export var height := 1.2
@export var color := Color(0.85, 1.0, 0.45)

var _flies: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _phases: Array[Vector3] = []
var _time := 0.0


func _ready() -> void:
	var mesh := Toon.sphere(0.045)
	for i in count:
		var mat := Toon.glow(color, 0.9)
		var fly := MeshInstance3D.new()
		fly.mesh = mesh
		fly.material_override = mat
		fly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fly)
		_flies.append(fly)
		_mats.append(mat)
		_phases.append(Vector3(randf() * TAU, randf_range(0.25, 0.5), randf_range(2.0, 4.0)))


func _process(delta: float) -> void:
	_time += delta
	for i in _flies.size():
		var ph := _phases[i]
		var t := _time * ph.y + ph.x
		_flies[i].position = Vector3(cos(t) * radius * (0.5 + 0.5 * sin(t * 0.37)),
				height + sin(t * 1.7) * 0.4,
				sin(t * 1.3) * radius * 0.7)
		var blink := clampf(sin(_time * TAU / ph.z + ph.x) * 3.0 - 1.5, 0.0, 1.0)
		_mats[i].albedo_color = Color(color, 0.15 + 0.85 * blink)
