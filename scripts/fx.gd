class_name Fx
extends RefCounted
## One-shot effects: dust puffs, sparkles, confetti, ring pops, the burst
## and smear of a punch, and the brief freeze when a hit lands.

static var _soft_mat: StandardMaterial3D
static var _dust_mesh: SphereMesh
static var _spark_mesh: SphereMesh
static var _confetti_mesh: BoxMesh
static var _streak_mesh: BoxMesh
static var _star_mesh: ArrayMesh
static var _fade: Gradient
static var _puff_curve: Curve
static var _shrink_curve: Curve
## How many hit-stops are running, so the last one to end restores the clock.
static var _stops := 0


static func dust(at: Node, pos: Vector3, amount: int = 6, spread_out: bool = false) -> void:
	_init_shared()
	var p := _make(amount, 0.55)
	p.mesh = _dust_mesh
	p.color = Color(0.82, 0.76, 0.7)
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
	# Carnival ticket colours.
	colors.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	colors.colors = PackedColorArray([
		Palette.RED, Palette.SIGNAL, Palette.CREAM,
		Palette.TEAL, Palette.BRASS, Palette.NEON_PINK])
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


## A blow struck at `pos` along `dir`: a ring thrown out along the blow and
## streaks of sparks flying on past, and, if it hit something (`flash`), a
## hot comic-book star.
static func impact(at: Node, pos: Vector3, dir: Vector3, color: Color, size: float = 1.0, flash: bool = true) -> void:
	_init_shared()
	var root := _root_of(at)
	if flash:
		_star(root, pos, size)

	# A torus's axis is its Y, so turn Y onto the blow.
	var along := dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.4
	torus.outer_radius = 0.5
	ring.mesh = torus
	var ring_mat := Toon.glow(color, 0.9)
	ring.material_override = ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	ring.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), pos + along * 0.15)
	ring.scale = Vector3.ONE * 0.3 * size
	var rt := ring.create_tween()
	rt.set_parallel(true)
	rt.tween_property(ring, "scale", Vector3(1.9, 1.0, 1.9) * size, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	rt.tween_property(ring, "global_position", ring.global_position + along * 0.5 * size, 0.22).set_ease(Tween.EASE_OUT)
	rt.tween_property(ring_mat, "albedo_color", Color(color, 0.0), 0.22)
	rt.chain().tween_callback(ring.queue_free)

	var p := _make(int(12 * size), 0.24)
	p.mesh = _streak_mesh
	p.color = color.lightened(0.3)
	p.color_ramp = _fade
	p.scale_amount_curve = _shrink_curve
	p.particle_flag_align_y = true
	p.direction = along
	p.spread = 38.0
	p.initial_velocity_min = 9.0
	p.initial_velocity_max = 15.0
	p.damping_min = 18.0
	p.damping_max = 26.0
	p.gravity = Vector3(0, -4.0, 0)
	_launch(at, p, pos)


## A comic-book star at `pos`, white at the heart and orange at the points,
## that pops open facing the camera and fades.
static func _star(root: Node, pos: Vector3, size: float) -> void:
	var flash := MeshInstance3D.new()
	flash.mesh = _star_mesh
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.vertex_color_use_as_albedo = true
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flash_mat.no_depth_test = true
	flash_mat.render_priority = 1
	flash.material_override = flash_mat
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flash)
	flash.global_position = pos
	flash.scale = Vector3.ONE * 0.15 * size
	var tw := flash.create_tween()
	tw.tween_property(flash, "scale", Vector3.ONE * 0.5 * size, 0.05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(flash_mat, "albedo_color", Color(1, 1, 1, 0), 0.12)
	tw.tween_callback(flash.queue_free)


## A fading smear along a fast-moving fist, from `from` to `to`.
static func smear(at: Node, from: Vector3, to: Vector3, color: Color, radius: float = 0.12) -> void:
	var gap := to - from
	if gap.length() < 0.02:
		return
	var m := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = gap.length() + radius * 2.0
	capsule.radial_segments = 10
	capsule.rings = 2
	m.mesh = capsule
	var mat := Toon.glow(color, 0.55)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root_of(at).add_child(m)
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, gap.normalized())), (from + to) * 0.5)
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(0.3, 1.0, 0.3), 0.14)
	tw.tween_property(mat, "albedo_color", Color(color, 0.0), 0.14)
	tw.chain().tween_callback(m.queue_free)


## Slows the game almost to a stop for `seconds` of unscaled time, so a hit
## lands with weight. Sound isn't slowed.
static func hit_stop(at: Node, seconds: float = 0.07) -> void:
	_stops += 1
	Engine.time_scale = 0.05
	var timer := at.get_tree().create_timer(seconds, true, false, true)
	timer.timeout.connect(func() -> void:
		_stops -= 1
		if _stops <= 0:
			_stops = 0
			Engine.time_scale = 1.0)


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

	_streak_mesh = BoxMesh.new()
	_streak_mesh.size = Vector3(0.05, 0.42, 0.05)

	# An eight-pointed star with uneven points, as a triangle fan in the XY
	# plane: white in the middle, signal orange at the tips.
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var reach := [1.0, 0.72, 1.12, 0.8, 0.95, 0.68, 1.08, 0.78]
	var heart := Color(1.0, 0.98, 0.9)
	var tip := Color(1.0, 0.6, 0.18)
	var mid := Color(1.0, 0.86, 0.5)
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		var r0: float = reach[i >> 1] if i % 2 == 0 else 0.36
		var r1: float = reach[((i + 1) % 16) >> 1] if (i + 1) % 2 == 0 else 0.36
		verts.append_array([Vector3.ZERO, Vector3(cos(a0), sin(a0), 0) * r0, Vector3(cos(a1), sin(a1), 0) * r1])
		cols.append_array([heart, tip if i % 2 == 0 else mid, tip if (i + 1) % 2 == 0 else mid])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	_star_mesh = ArrayMesh.new()
	_star_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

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
