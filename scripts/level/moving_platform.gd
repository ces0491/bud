@tool
extends ToyPlatform
## A ToyPlatform that glides back and forth by `offset` (attach to an
## AnimatableBody3D so riders are carried along). If `active` is false it
## waits until activate() is called, e.g. by a switch.

@export var offset := Vector3(0, 0, -5)
@export var period := 5.0
@export var active := true
## Seconds to pause at each end of the trip.
@export var dwell := 0.6

var _origin := Vector3.ZERO
var _t := 0.0
var _light: MeshInstance3D
var _light_mat: StandardMaterial3D


func _ready() -> void:
	super()
	_origin = position
	if Engine.is_editor_hint():
		return
	# Little status light: grey while waiting, green when running.
	_light_mat = Toon.glow(Color(0.4, 1.0, 0.6) if active else Color(0.6, 0.6, 0.7))
	_light = MeshInstance3D.new()
	_light.mesh = Toon.sphere(0.12)
	_light.material_override = _light_mat
	_light.position = Vector3(0, size.y * 0.5 + 0.05, 0)
	add_child(_light)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not active:
		return
	_t += delta
	var travel := maxf(period * 0.5 - dwell, 0.1)
	var cycle := fmod(_t, period)
	var half := period * 0.5
	var p := 0.0
	if cycle < half:
		p = clampf((cycle - dwell * 0.5) / travel, 0.0, 1.0)
	else:
		p = 1.0 - clampf((cycle - half - dwell * 0.5) / travel, 0.0, 1.0)
	p = 0.5 - 0.5 * cos(p * PI)
	position = _origin + offset * p


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	if _light_mat:
		_light_mat.albedo_color = Color(0.4, 1.0, 0.6)
	Sfx.play("switch", 1.2, 0.0, 0.0)
	Fx.sparkle(self, global_position + Vector3.UP * 0.6, Color(0.5, 1.0, 0.7), 16)
