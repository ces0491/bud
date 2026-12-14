class_name Fx
extends RefCounted
## One-shot particle effects: dust puffs, sparkles, confetti and ring pops.

static var _soft_mat: StandardMaterial3D
static var _dust_mesh: SphereMesh
static var _spark_mesh: SphereMesh
static var _confetti_mesh: BoxMesh
static var _fade: Gradient
static var _puff_curve: Curve
static var _shrink_curve: Curve


static func dust(at: Node, pos: Vector3, amount: int = 6, spread_out: bool = false) -> void:
	_init_shared()
	var p := _make(amount, 0.55)
	p.mesh = _dust_mesh
	p.color = Color(1.0, 0.98, 0.94)
	p.color_ramp = _fade
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.scale_amount_curve = _puff_curve
	p.direction = Vector3.UP
	p.spread = 90.0 if spread_out else 60.0
	p.flatness = 0.7 if spread_out else 0.0
	p.initial_velocity_min = 1.5 if spread_out else 0.6
	p.initial_velocity_max = 3.0 if spread_out else 1.6
	p.damping_min = 4.0
	p.damping_max = 6.0
	p.gravity = Vector3(0, 0.6, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	_launch(at, p, pos + Vector3.UP * 0.1)


static func sparkle(at: Node, pos: Vector3, color: Color, amount: int = 18) -> void:
	_init_shared()
	var p := _make(amount, 0.7)
	p.mesh = _spark_mesh
	p.color = color
	p.color_ramp = _fade
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.scale_amount_curve = _shrink_curve
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.5
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.gravity = Vector3(0, -3.0, 0)
	_launch(at, p, pos)


static func confetti(at: Node, pos: Vector3, amount: int = 40) -> void:
	_init_shared()
	var p := _make(amount, 1.4)
	p.mesh = _confetti_mesh
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	colors.colors = PackedColorArray([
		Color(1, 0.4, 0.5), Color(1, 0.8, 0.25), Color(0.4, 0.85, 0.45),
		Color(0.35, 0.65, 1), Color(0.7, 0.5, 1), Color(1, 0.6, 0.85)])
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	p.color_initial_ramp = colors
	p.scale_amount_curve = _shrink_curve
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 10.0
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.gravity = Vector3(0, -9.0, 0)
	_launch(at, p, pos)


## Expanding, fading ring that lies flat on the ground.
static func ring_pop(at: Node, pos: Vector3, color: Color, max_scale: float = 2.2) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.5
	ring.mesh = torus
	var mat := Toon.glow(color, 0.9)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root_of(at).add_child(ring)
	ring.global_position = pos
	ring.scale = Vector3.ONE * 0.3
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_scale, 1.0, max_scale), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color", Color(color, 0.0), 0.35)
	tw.chain().tween_callback(ring.queue_free)


static func _make(amount: int, lifetime: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.material_override = _soft_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _launch(at: Node, p: CPUParticles3D, pos: Vector3) -> void:
	_root_of(at).add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


static func _root_of(at: Node) -> Node:
	var tree := at.get_tree()
	return tree.current_scene if tree.current_scene != null else tree.root


static func _init_shared() -> void:
	if _soft_mat != null:
		return
	_soft_mat = StandardMaterial3D.new()
	_soft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_soft_mat.vertex_color_use_as_albedo = true
	_soft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_dust_mesh = SphereMesh.new()
	_dust_mesh.radius = 0.13
	_dust_mesh.height = 0.26
	_dust_mesh.radial_segments = 10
	_dust_mesh.rings = 5

	_spark_mesh = SphereMesh.new()
	_spark_mesh.radius = 0.06
	_spark_mesh.height = 0.12
	_spark_mesh.radial_segments = 8
	_spark_mesh.rings = 4

	_confetti_mesh = BoxMesh.new()
	_confetti_mesh.size = Vector3(0.1, 0.02, 0.14)

	_fade = Gradient.new()
	_fade.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	_fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])

	_puff_curve = Curve.new()
	_puff_curve.add_point(Vector2(0.0, 0.5))
	_puff_curve.add_point(Vector2(0.3, 1.0))
	_puff_curve.add_point(Vector2(1.0, 0.0))

	_shrink_curve = Curve.new()
	_shrink_curve.add_point(Vector2(0.0, 1.0))
	_shrink_curve.add_point(Vector2(1.0, 0.0))
