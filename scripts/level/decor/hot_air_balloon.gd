@tool
extends Node3D
## Striped toy hot-air balloon that drifts in a slow circle.

@export var colors: Array[Color] = [Color(1.0, 0.42, 0.52), Color(1.0, 0.96, 0.9)]:
	set(value):
		colors = value
		_queue_rebuild()
@export var radius := 2.0:
	set(value):
		radius = value
		_queue_rebuild()
@export var drift_radius := 3.0
@export var drift_speed := 0.08
@export var bob := 0.6

var _generated: Array[Node] = []
var _pending := false
var _origin := Vector3.ZERO
var _time := 0.0
var _flame: MeshInstance3D
var _flare := 0.0


func _ready() -> void:
	_origin = position
	_time = randf() * TAU
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	var a := _time * drift_speed
	position = _origin + Vector3(cos(a) * drift_radius, sin(_time * 0.5) * bob, sin(a) * drift_radius)
	rotation.z = sin(_time * 0.7) * 0.05
	rotation.x = sin(_time * 0.55 + 1.0) * 0.04
	if _flame:
		_flare = maxf(_flare - delta, 0.0)
		if _flare <= 0.0 and randf() < delta * 0.25:
			_flare = 0.8
		var s := (1.6 if _flare > 0.0 else 0.8) + randf() * 0.3
		_flame.scale = Vector3(1.0, s, 1.0)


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

	var envelope := MeshInstance3D.new()
	envelope.mesh = _envelope_mesh()
	envelope.material_override = Toon.make(Color.WHITE, 0.08, 0.3, 0.7)
	_add(envelope)

	var bottom := -radius * 1.15
	var basket_y := bottom - radius * 0.55
	var bs := radius * 0.32
	var basket := MeshInstance3D.new()
	basket.mesh = Toon.rounded_box(Vector3(bs, bs * 0.75, bs), bs * 0.15, 3)
	basket.material_override = Toon.make(Color(0.82, 0.56, 0.34), 0.0, 0.2, 0.3)
	basket.position.y = basket_y
	_add(basket)
	var rim := MeshInstance3D.new()
	rim.mesh = Toon.rounded_box(Vector3(bs * 1.08, bs * 0.12, bs * 1.08), bs * 0.05, 2)
	rim.material_override = Toon.make(Color(0.6, 0.38, 0.22))
	rim.position.y = basket_y + bs * 0.38
	_add(rim)

	# Ropes from basket corners up to the balloon's neck.
	var rope_mat := Toon.make(Color(0.9, 0.85, 0.75), 0.0, 0.1, 0.2)
	var neck := Vector3(0, bottom + radius * 0.12, 0)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var from := Vector3(corner.x * bs * 0.45, basket_y + bs * 0.38, corner.y * bs * 0.45)
		var to := neck + Vector3(corner.x, 0, corner.y) * radius * 0.28
		var rope := MeshInstance3D.new()
		rope.mesh = Toon.cylinder(0.02, 0.02, from.distance_to(to))
		rope.material_override = rope_mat
		rope.position = (from + to) * 0.5
		rope.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
		_add(rope)

	_flame = MeshInstance3D.new()
	_flame.mesh = Toon.cylinder(0.0, radius * 0.08, radius * 0.25)
	_flame.material_override = Toon.glow(Color(1.0, 0.75, 0.3), 0.9)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.position.y = basket_y + bs * 0.38 + radius * 0.15
	_add(_flame)


func _add(n: Node) -> void:
	add_child(n)
	_generated.append(n)


## Teardrop lathe with alternating coloured gores (stripes via vertex colour).
func _envelope_mesh() -> ArrayMesh:
	var steps := 18
	var sides := 16
	var pts: Array[Vector2] = []
	for k in steps + 1:
		var v := float(k) / steps
		var theta := v * PI
		var taper := lerpf(0.45, 1.0, smoothstep(0.0, 0.55, v))
		pts.append(Vector2(sin(theta) * radius * taper, -cos(theta) * radius * 1.15))
	var nrm: Array[Vector2] = []
	for k in pts.size():
		var a := pts[maxi(k - 1, 0)]
		var b := pts[mini(k + 1, pts.size() - 1)]
		var tangent := (b - a).normalized()
		var n := Vector2(-tangent.y, tangent.x)
		if n.x < 0.0:
			n = -n
		nrm.append(n)
	nrm[0] = Vector2(0, -1)
	nrm[pts.size() - 1] = Vector2(0, 1)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in sides:
		st.set_color(colors[s % colors.size()] if colors.size() > 0 else Color.WHITE)
		var a0 := TAU * s / sides
		var a1 := TAU * (s + 1) / sides
		for i in pts.size() - 1:
			var p0 := Toon._revolve(pts[i], a0)
			var p1 := Toon._revolve(pts[i], a1)
			var p2 := Toon._revolve(pts[i + 1], a1)
			var p3 := Toon._revolve(pts[i + 1], a0)
			var n0 := Toon._revolve(nrm[i], a0)
			var n1 := Toon._revolve(nrm[i], a1)
			var n2 := Toon._revolve(nrm[i + 1], a1)
			var n3 := Toon._revolve(nrm[i + 1], a0)
			Toon._tri(st, p0, p1, p2, n0, n1, n2)
			Toon._tri(st, p0, p2, p3, n0, n2, n3)
	return st.commit()
