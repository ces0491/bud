@tool
extends Node3D
## The Stormfair on the horizon: a striped big top, a Ferris wheel that
## turns, two smaller tents and a pair of searchlights, all riding a dark
## cloud bank. Built to be seen from far off, so it is large and simple.
## The node's origin is the centre of the cloud bank's top.

@export var tent_radius := 14.0:
	set(value):
		tent_radius = value
		_queue_rebuild()
@export var wheel_radius := 11.0:
	set(value):
		wheel_radius = value
		_queue_rebuild()
@export var wheel_speed := 0.06
@export var stripe_a := Palette.RED
@export var stripe_b := Palette.CREAM

const TENT_SIDES := 24
const WHEEL_CARS := 10

var _wheel: Node3D
var _beams: Array[Node3D] = []
var _generated: Array[Node] = []
var _pending := false
var _time := 0.0


func _ready() -> void:
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	if _wheel:
		_wheel.rotation.z += wheel_speed * delta
		for car in _wheel.get_children():
			if car.has_meta("car"):
				(car as Node3D).rotation.z = -_wheel.rotation.z
	for i in _beams.size():
		_beams[i].rotation.z = sin(_time * 0.25 + i * 2.1) * 0.5 + (0.35 if i == 0 else -0.35)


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
	_beams.clear()
	_build_cloud_bank()
	_build_tent(Vector3.ZERO, tent_radius, true)
	_build_tent(Vector3(-tent_radius * 1.55, -1.0, tent_radius * 0.3), tent_radius * 0.42, false)
	_build_tent(Vector3(tent_radius * 1.1, -1.5, tent_radius * 0.9), tent_radius * 0.32, false)
	_build_wheel(Vector3(tent_radius * 2.0, wheel_radius + 2.0, -tent_radius * 0.4))
	for x: float in [-tent_radius * 0.9, tent_radius * 0.6]:
		_build_beam(Vector3(x, 1.0, tent_radius * 0.8))


func _build_cloud_bank() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var dark := Toon.make(Color(0.16, 0.14, 0.25), 0.0, 0.3, 0.0)
	dark.set_shader_parameter("rim_color", Color(1.0, 0.6, 0.45))
	dark.set_shader_parameter("wrap", 0.7)
	var mid := Toon.make(Color(0.3, 0.27, 0.42), 0.0, 0.35, 0.0)
	mid.set_shader_parameter("rim_color", Color(1.0, 0.65, 0.5))
	mid.set_shader_parameter("wrap", 0.7)
	var width := tent_radius * 5.0
	for i in 14:
		var x := lerpf(-width * 0.5, width * 0.5, i / 13.0) + rng.randf_range(-3, 3)
		var r := rng.randf_range(0.35, 0.5) * tent_radius
		var mi := _mesh(Toon.sphere(r), dark if i % 3 else mid, Vector3(x, -r * 0.45, rng.randf_range(-6, 6)))
		mi.scale = Vector3(1.4, 0.6, 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_tent(at: Vector3, r: float, main: bool) -> void:
	var wall_h := r * 0.55
	var peak := r * (1.25 if main else 1.0)
	# Wall, then a roof that sags between the edge and the peak.
	var wall: Array[Vector2] = [Vector2(r, 0.0), Vector2(r, wall_h)]
	_mesh(_lathe(wall, TENT_SIDES), _striped(), at)
	var roof: Array[Vector2] = []
	for k in 9:
		var f := k / 8.0
		var y := wall_h + peak * (1.0 - pow(1.0 - f, 1.6))
		roof.append(Vector2(lerpf(r * 1.06, 0.0, f), y))
	_mesh(_lathe(roof, TENT_SIDES), _striped(), at)
	# Pole, pennant and a string of bulbs down every other seam.
	var top := at + Vector3(0, wall_h + peak, 0)
	_mesh(Toon.cylinder(r * 0.02, r * 0.03, r * 0.35), Toon.world_metal(Palette.BRASS), top + Vector3(0, r * 0.17, 0))
	var flag := _mesh(Toon.box(Vector3(r * 0.3, r * 0.14, r * 0.01)), Toon.make(Palette.SIGNAL, 0.3), top + Vector3(r * 0.16, r * 0.28, 0))
	flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bulbs: Array[Vector3] = []
	for s in range(0, TENT_SIDES, 2):
		var a := TAU * s / TENT_SIDES
		for k in 7:
			var p := roof[k]
			bulbs.append(at + Vector3(sin(a) * p.x * 1.01, p.y + r * 0.01, cos(a) * p.x * 1.01))
	if main:
		for s in TENT_SIDES * 2:
			var a := TAU * s / (TENT_SIDES * 2)
			bulbs.append(at + Vector3(sin(a) * r * 1.07, wall_h + r * 0.02, cos(a) * r * 1.07))
	_bulbs(bulbs, r * 0.03, Palette.BULB)


func _build_wheel(centre: Vector3) -> void:
	var iron := Toon.world_metal(Color(0.32, 0.3, 0.38))
	# A-frame legs.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := centre + Vector3(x * wheel_radius * 0.55, -wheel_radius - 2.0, z * wheel_radius * 0.18)
			var hub := centre + Vector3(0, 0, z * wheel_radius * 0.12)
			var leg := _mesh(Toon.cylinder(0.25, 0.35, foot.distance_to(hub)), iron, (foot + hub) * 0.5)
			leg.basis = Basis(Quaternion(Vector3.UP, (hub - foot).normalized()))
	_wheel = Node3D.new()
	_wheel.position = centre
	add_child(_wheel)
	_generated.append(_wheel)
	for z: float in [-1.0, 1.0]:
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = wheel_radius - 0.3
		torus.outer_radius = wheel_radius + 0.15
		torus.rings = 48
		rim.mesh = torus
		rim.material_override = iron
		rim.rotation.x = PI / 2
		rim.position.z = z * wheel_radius * 0.1
		_wheel.add_child(rim)
	for s in WHEEL_CARS:
		var a := TAU * s / WHEEL_CARS
		var spoke := MeshInstance3D.new()
		spoke.mesh = Toon.cylinder(0.12, 0.12, wheel_radius)
		spoke.material_override = iron
		spoke.position = Vector3(cos(a), sin(a), 0) * wheel_radius * 0.5
		spoke.rotation.z = a - PI / 2
		_wheel.add_child(spoke)
		var car := Node3D.new()
		car.set_meta("car", true)
		car.position = Vector3(cos(a), sin(a), 0) * wheel_radius
		_wheel.add_child(car)
		var body := MeshInstance3D.new()
		body.mesh = Toon.rounded_box(Vector3(1.6, 1.3, 1.4), 0.3)
		body.material_override = Toon.make(Palette.TEAL if s % 2 else Palette.SIGNAL, 0.05, 0.3, 0.4)
		body.position.y = -1.0
		car.add_child(body)
	var rim_bulbs: Array[Vector3] = []
	for s in 40:
		var a := TAU * s / 40.0
		rim_bulbs.append(Vector3(cos(a), sin(a), 0) * (wheel_radius + 0.2) + Vector3(0, 0, wheel_radius * 0.12))
	var mmi := _bulbs(rim_bulbs, 0.28, Palette.NEON_PINK)
	remove_child(mmi)
	_generated.erase(mmi)
	_wheel.add_child(mmi)


## A searchlight: a faint cone of light swinging across the sky.
func _build_beam(base: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.position = base
	add_child(pivot)
	_generated.append(pivot)
	var length := tent_radius * 6.0
	var beam := MeshInstance3D.new()
	beam.mesh = Toon.cylinder(tent_radius * 0.35, 0.3, length)
	var mat := Toon.glow(Color(1.0, 0.92, 0.75), 0.035)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = length * 0.5
	pivot.add_child(beam)
	_beams.append(pivot)


func _striped() -> ShaderMaterial:
	var m := Toon.make(Color.WHITE, 0.04, 0.3, 0.2)
	m.set_shader_parameter("rim_color", Color(1.0, 0.7, 0.5))
	return m


## A surface of revolution about Y from `profile` (x = radius, y = height),
## with alternating stripe colours per side, held in vertex colour.
func _lathe(profile: Array[Vector2], sides: int) -> ArrayMesh:
	var normals: Array[Vector2] = []
	for k in profile.size():
		var a := profile[maxi(k - 1, 0)]
		var b := profile[mini(k + 1, profile.size() - 1)]
		var t := (b - a).normalized()
		var n := Vector2(t.y, -t.x)
		if n.x < 0.0:
			n = -n
		normals.append(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in sides:
		st.set_color(stripe_a if s % 2 == 0 else stripe_b)
		var a0 := TAU * s / sides
		var a1 := TAU * (s + 1) / sides
		for i in profile.size() - 1:
			var p0 := _revolve(profile[i], a0)
			var p1 := _revolve(profile[i], a1)
			var p2 := _revolve(profile[i + 1], a1)
			var p3 := _revolve(profile[i + 1], a0)
			var n0 := _revolve(normals[i], a0)
			var n1 := _revolve(normals[i], a1)
			var n2 := _revolve(normals[i + 1], a1)
			var n3 := _revolve(normals[i + 1], a0)
			Toon._tri(st, p0, p2, p1, n0, n2, n1)
			Toon._tri(st, p0, p3, p2, n0, n3, n2)
	return st.commit()


func _revolve(v: Vector2, angle: float) -> Vector3:
	return Vector3(sin(angle) * v.x, v.y, cos(angle) * v.x)


func _bulbs(points: Array[Vector3], radius: float, color: Color) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Toon.sphere(radius)
	mm.instance_count = points.size()
	for i in points.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Toon.glow(color)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_generated.append(mmi)
	return mmi


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	_generated.append(mi)
	return mi
