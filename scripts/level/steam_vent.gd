@tool
class_name SteamVent
extends Node3D
## A grate in the floor that blasts a column of steam on a cycle. It glows
## and hisses for `warn` seconds first, then blasts for `blast` seconds, and
## the character you control, caught in the column, is knocked away (see
## PlayableCharacter.take_hit()). The node's origin is the floor under the
## grate's centre; `phase` offsets the cycle so a row of vents can take turns.

@export var radius := 0.7:
	set(value):
		radius = value
		_queue_rebuild()
@export var height := 2.8:
	set(value):
		height = value
		_queue_rebuild()
@export var period := 3.6
@export var warn := 0.9
@export var blast := 1.3
@export var phase := 0.0

enum State { IDLE, WARN, BLAST }

var state := State.IDLE

var _time := 0.0
var _generated: Array[Node] = []
var _pending := false
var _glow: StandardMaterial3D
var _steam: CPUParticles3D
var _wisps: CPUParticles3D
var _area: Area3D


func _ready() -> void:
	_rebuild()


## Where in its cycle the vent is, as a state, for `t` seconds in.
func state_at(t: float) -> State:
	var c := fposmod(t + phase, period)
	if c >= period - blast:
		return State.BLAST
	if c >= period - blast - warn:
		return State.WARN
	return State.IDLE


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _glow == null:
		return
	_time += delta
	var was := state
	state = state_at(_time)
	if state != was:
		if state == State.WARN:
			Sfx.play_at("hiss", global_position)
		elif state == State.BLAST:
			Sfx.play_at("steam", global_position)
	_steam.emitting = state == State.BLAST
	_wisps.emitting = state != State.BLAST
	var heat := 0.15
	if state == State.WARN:
		heat = 0.3 + 0.7 * smoothstep(period - blast - warn, period - blast, fposmod(_time + phase, period))
	elif state == State.BLAST:
		heat = 1.0
	_glow.albedo_color = Color(Palette.SIGNAL * (0.25 + 0.9 * heat), 1.0)
	if state == State.BLAST:
		for body in _area.get_overlapping_bodies():
			if body is PlayableCharacter:
				(body as PlayableCharacter).take_hit(global_position)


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
	var iron := Toon.world_metal(Color(0.15, 0.15, 0.19), 0.4)
	var brass := Toon.world_metal(Palette.BRASS, 0.8)
	# A brass rim round iron slats, with the glow down between them.
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius
	torus.outer_radius = radius + 0.12
	torus.rings = 24
	rim.mesh = torus
	rim.material_override = brass
	rim.scale = Vector3(1.0, 0.6, 1.0)
	rim.position.y = 0.03
	_keep(rim)
	_glow = Toon.glow(Palette.SIGNAL * 0.3)
	var pit := MeshInstance3D.new()
	pit.mesh = Toon.cylinder(radius, radius, 0.02)
	pit.material_override = _glow
	pit.position.y = 0.01
	_keep(pit)
	var slats := int(radius / 0.14)
	for i in range(-slats, slats + 1):
		var x := i * 0.14
		var half := sqrt(maxf(radius * radius - x * x, 0.0))
		if half < 0.05:
			continue
		var slat := MeshInstance3D.new()
		slat.mesh = Toon.box(Vector3(0.06, 0.05, half * 2.0))
		slat.material_override = iron
		slat.position = Vector3(x, 0.035, 0)
		_keep(slat)

	if Engine.is_editor_hint():
		return
	_steam = _puffs(48, 0.9, radius * 0.6, height / 0.9, 0.55, 1.1)
	_wisps = _puffs(6, 1.2, radius * 0.5, 1.0, 0.2, 0.35)
	_wisps.emitting = true

	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius + 0.1
	shape.height = height
	cs.shape = shape
	cs.position.y = height * 0.5
	_area.add_child(cs)
	_keep(_area)


## Soft white puffs rising from the grate.
func _puffs(amount: int, life: float, spread: float, speed: float, size_min: float, size_max: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	p.mesh = quad
	p.material_override = puff_material(Color(0.92, 0.9, 0.95, 0.55))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = spread
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = speed * 0.8
	p.initial_velocity_max = speed
	p.gravity = Vector3.ZERO
	p.damping_min = 0.5
	p.damping_max = 1.0
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.position.y = 0.1
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keep(p)
	return p


## A soft round puff for billboard particles: unshaded, fading at the edge,
## tinted by the particle colour.
static func puff_material(color: Color) -> StandardMaterial3D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.albedo_texture = tex
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _keep(n: Node) -> void:
	add_child(n)
	_generated.append(n)
