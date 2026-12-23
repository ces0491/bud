@tool
class_name FoldPanel
extends Platform
## A hinged panel from the Stormfair's fold-flat scenery: a bridge that
## folds out, a step that folds up from the floor, a trapdoor, a screen. It
## turns about its hinge, the edge at local +Z, between `rest_angle` and
## `fold_angle` (degrees about local X; 90 stands it up with its top facing
## +Z, -90 drops it to hang below the hinge). Attach to an AnimatableBody3D
## so riders are carried, as with the moving platform.
##
## activate() folds it, or with `toggles` flips it each time; deactivate()
## puts it back. With `cycle` above 0 it folds and unfolds on its own every
## `cycle` seconds, staying folded for `folded_time`, as the Big Top's
## collapsing floors do.
##
## With `mirror`, the top face is a mirror that Bud's lamp beam bounces off
## while the panel stands upright (see LampBeam); with `mirror_underside`
## too, the mirror is on the underside instead. A standing panel's top faces
## the side its hinge is on, so a panel hinged on the far side of a gap
## needs the underside to face back across it.
##
## The node's origin is the centre of the panel lying at 0°, as for any
## Platform. In the editor it shows flat whatever its angles.

@export var rest_angle := 0.0
@export var fold_angle := 90.0
## Start folded, at fold_angle.
@export var start_folded := false
## Each activate() flips it, instead of folding once.
@export var toggles := false
## Seconds a fold takes.
@export var fold_time := 0.55
## Fold and unfold on a timer, every this many seconds (0 for never).
@export var cycle := 0.0
@export var folded_time := 1.5
@export var phase := 0.0
@export var mirror := false:
	set(value):
		mirror = value
		_queue_rebuild()
@export var mirror_underside := false:
	set(value):
		mirror_underside = value
		_queue_rebuild()

const MIRROR_GLASS := Color(0.78, 0.9, 0.95)
## A mirror reflects while it stands at least this far up from flat.
const UPRIGHT := 0.8

var folded := false
var _base: Transform3D
var _angle := 0.0
var _tween: Tween
var _time := 0.0
var _warned := false


func _enter_tree() -> void:
	if mirror:
		add_to_group("mirrors")


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_base = transform
	folded = start_folded
	_set_angle(fold_angle if folded else rest_angle)
	reset_physics_interpolation()


func _rebuild() -> void:
	super()
	if not mirror:
		return
	# A silvered sheet on the top face (or the underside), set in a brass
	# frame.
	var face := -1.0 if mirror_underside else 1.0
	var glass := MeshInstance3D.new()
	glass.mesh = Toon.box(Vector3(size.x - 0.24, 0.02, size.z - 0.24))
	var m := Toon.make(MIRROR_GLASS, 0.35, 0.9, 1.0)
	m.set_shader_parameter("gloss", 90.0)
	glass.material_override = m
	glass.position.y = face * (size.y * 0.5 + 0.012)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	_generated.append(glass)
	var shine := MeshInstance3D.new()
	shine.mesh = Toon.box(Vector3(0.12, 0.022, size.z * 0.55))
	shine.material_override = Toon.glow(Color(1, 1, 1), 0.35)
	shine.position = Vector3(-size.x * 0.2, face * (size.y * 0.5 + 0.02), 0)
	shine.rotation.y = 0.5
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shine)
	_generated.append(shine)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	for side: float in [-1.0, 1.0]:
		_frame_bar(Vector3(side * (size.x * 0.5 - 0.06), face * (size.y * 0.5 + 0.03), 0), Vector3(0.1, 0.05, size.z), brass)
		_frame_bar(Vector3(0, face * (size.y * 0.5 + 0.03), side * (size.z * 0.5 - 0.06)), Vector3(size.x, 0.05, 0.1), brass)


func _frame_bar(pos: Vector3, bar: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.box(bar)
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)


## The hinge, in the panel's own space: the middle of its +Z edge.
func _hinge() -> Vector3:
	return Vector3(0, 0, size.z * 0.5)


func _set_angle(degrees: float) -> void:
	_angle = degrees
	var h := _hinge()
	transform = _base * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(degrees)), h) * Transform3D(Basis.IDENTITY, -h)


func current_angle() -> float:
	return _angle


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or cycle <= 0.0:
		return
	_time += delta
	var c := fposmod(_time + phase, cycle)
	var want := c >= cycle - folded_time
	# A rattle just before it goes, so a player standing on it gets a moment.
	var warn := c >= cycle - folded_time - 0.45 and not want
	if warn and not _warned:
		_warned = true
		Sfx.play_at("clank", global_position, 18.0, 1.4)
		Fx.dust(self, global_position + Vector3.UP * size.y * 0.5, 4)
	if not warn:
		_warned = false
	if want != folded:
		_fold_to(want)


func activate() -> void:
	_fold_to(not folded if toggles else not start_folded)


func deactivate(instant: bool = false) -> void:
	if instant:
		folded = start_folded
		if _tween:
			_tween.kill()
		_set_angle(fold_angle if folded else rest_angle)
		return
	_fold_to(start_folded)


## Folds to the folded or the rest angle over fold_time.
func _fold_to(to_folded: bool) -> void:
	if to_folded == folded and (_tween == null or not _tween.is_running()):
		return
	folded = to_folded
	if _tween:
		_tween.kill()
	var target := fold_angle if folded else rest_angle
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(_set_angle, _angle, target, fold_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("fold", global_position, 24.0, randf_range(0.9, 1.1))
	Fx.dust(self, global_transform * _hinge(), 6)


# --- Mirror --------------------------------------------------------------------

func is_reflecting() -> bool:
	if not mirror:
		return false
	var n := global_basis.y.normalized()
	return absf(n.y) < 1.0 - UPRIGHT and (_tween == null or not _tween.is_running())


func mirror_normal() -> Vector3:
	var n := global_basis.y * (-1.0 if mirror_underside else 1.0)
	n.y = 0.0
	return n.normalized()


func mirror_point() -> Vector3:
	return global_transform * Vector3(0, size.y * 0.5 * (-1.0 if mirror_underside else 1.0), 0)
