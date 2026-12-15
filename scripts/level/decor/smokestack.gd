@tool
extends Node3D
## A riveted iron smokestack with brass bands, puffing smoke that the wind
## carries off along +X. The node's origin is the base of the stack.

@export var height := 8.0:
	set(value):
		height = value
		_queue_rebuild()
@export var radius := 0.6:
	set(value):
		radius = value
		_queue_rebuild()
@export var color := Palette.IRON:
	set(value):
		color = value
		_queue_rebuild()

var _generated: Array[Node] = []
var _pending := false


func _ready() -> void:
	_rebuild()


func _queue_rebuild() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_pending = false
	for n in _generated:
		if is_instance_valid(n):
			n.queue_free()
	_generated.clear()
	var iron := Toon.world_metal(color, 0.4)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	var soot := Toon.make_surface(Color(0.1, 0.09, 0.11))
	_add(Toon.cylinder(radius * 0.92, radius, height), iron, Vector3(0, height * 0.5, 0))
	for f: float in [0.12, 0.45, 0.78]:
		_add(Toon.cylinder(radius * 1.06, radius * 1.06, radius * 0.22), brass, Vector3(0, height * f, 0))
	# Flared cap, sooty inside.
	_add(Toon.cylinder(radius * 1.3, radius * 0.92, radius * 0.5), iron, Vector3(0, height + radius * 0.25, 0))
	_add(Toon.cylinder(radius * 1.1, radius * 1.1, 0.05), soot, Vector3(0, height + radius * 0.5, 0))
	if Engine.is_editor_hint():
		return
	var smoke := CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 5.0
	smoke.preprocess = 5.0
	smoke.local_coords = false
	smoke.position.y = height + radius * 0.5
	smoke.direction = Vector3(0.3, 1, 0)
	smoke.spread = 12.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 1.6
	smoke.gravity = Vector3(0.6, 0.1, 0)
	smoke.damping_min = 0.2
	smoke.damping_max = 0.4
	# Soft round billboards: solid spheres read as a chain of grey balls.
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * radius * 2.6
	smoke.mesh = puff
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _soft_dot()
	smoke.material_override = mat
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(0.32, 0.3, 0.36, 0.0), Color(0.32, 0.3, 0.36, 0.4), Color(0.26, 0.25, 0.33, 0.0)])
	smoke.color_ramp = fade
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 2.2))
	smoke.scale_amount_curve = grow
	add_child(smoke)
	_generated.append(smoke)


## A white dot that fades to clear at its edge.
static func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
