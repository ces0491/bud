class_name LampBeam
extends Node3D
## The beam from Bud's screen once he has his lamp back. It runs level from
## his screen the way he faces, bounces off mirrors and stops at the first
## solid thing, and a lamp sensor it lands on lights up.
##
## The player only has to point Bud roughly the right way: the first leg
## turns onto any mirror or sensor within AIM_CONE of where he faces, and
## each bounce onto one within SNAP_CONE of the reflection, so the puzzles
## are about which way the mirrors face rather than fine aiming.
##
## A mirror is a node in the "mirrors" group with mirror_point() and
## mirror_normal() (world space) and is_reflecting(); a sensor is in the
## "lamp_sensors" group with lens_point(), accepts(direction) and
## lamp_hit(), and only lights from in front. Both are the
## collision bodies the beam's ray hits. Mirrors and sensors work in the
## level plane, so a puzzle keeps them at the height of Bud's screen.

const RANGE := 18.0
const AIM_CONE := deg_to_rad(28.0)
const SNAP_CONE := deg_to_rad(12.0)
const MAX_BOUNCES := 6
const CORE_WIDTH := 0.05
const HALO_WIDTH := 0.2

## The beam's path: where it starts, each bounce, and where it ends.
var points: Array[Vector3] = []
## The sensor the beam ended on this tick, if any.
var sensor: Node3D

var _cores: Array[MeshInstance3D] = []
var _halos: Array[MeshInstance3D] = []
var _end: MeshInstance3D
var _core_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D


func _ready() -> void:
	top_level = true
	_core_mat = _additive(Color(0.85, 1.0, 1.0), 0.95)
	_halo_mat = _additive(Palette.GLOW_TEAL, 0.28)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	for i in MAX_BOUNCES + 1:
		_cores.append(_segment(box, _core_mat))
		_halos.append(_segment(box, _halo_mat))
	_end = MeshInstance3D.new()
	_end.mesh = Toon.sphere(0.16)
	_end.material_override = _halo_mat
	_end.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_end)


func _additive(color: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color, alpha)
	return m


func _segment(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## Works out the beam's path from `from` along `dir` (flattened to level),
## lights the sensor it lands on and redraws it. `exclude` keeps the ray
## from hitting whoever is shining it.
func shine(from: Vector3, dir: Vector3, exclude: Array[RID]) -> void:
	points.clear()
	points.append(from)
	sensor = null
	var origin := from
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	if d == Vector3.ZERO:
		d = Vector3.FORWARD
	var space := get_world_3d().direct_space_state
	var last: Node3D = null
	for bounce in MAX_BOUNCES + 1:
		var skip := exclude.duplicate()
		if last != null:
			skip.append((last as CollisionObject3D).get_rid())
		var aimed := _aim(space, origin, d, AIM_CONE if bounce == 0 else SNAP_CONE, last, skip)
		if aimed != Vector3.ZERO:
			d = aimed
		var query := PhysicsRayQueryParameters3D.create(origin, origin + d * RANGE, 1, skip)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			points.append(origin + d * RANGE)
			break
		var at: Vector3 = hit["position"]
		points.append(at)
		var body := hit["collider"] as Node3D
		if body != null and body.is_in_group("lamp_sensors"):
			if bool(body.call("accepts", d)):
				sensor = body
				body.call("lamp_hit")
			break
		if body == null or not body.is_in_group("mirrors") or not bool(body.call("is_reflecting")):
			break
		var n: Vector3 = body.call("mirror_normal")
		if d.dot(n) >= 0.0:
			break
		d = d - 2.0 * d.dot(n) * n
		d.y = 0.0
		d = d.normalized()
		origin = at
		last = body
	_draw()


## The way to a mirror or sensor within `cone` of `d` that the beam could
## reach from `origin`, the closest in angle, or ZERO if there's none.
func _aim(space: PhysicsDirectSpaceState3D, origin: Vector3, d: Vector3, cone: float,
		last: Node3D, skip: Array[RID]) -> Vector3:
	var best := Vector3.ZERO
	var best_angle := cone
	for group: String in ["mirrors", "lamp_sensors"]:
		for node in get_tree().get_nodes_in_group(group):
			var target := node as Node3D
			if target == last or not target.is_inside_tree():
				continue
			var p: Vector3
			if group == "mirrors":
				if not bool(target.call("is_reflecting")):
					continue
				p = target.call("mirror_point")
				var n: Vector3 = target.call("mirror_normal")
				if (origin - p).dot(n) <= 0.0:
					continue
			else:
				p = target.call("lens_point")
				if not bool(target.call("accepts", Vector3(p.x - origin.x, 0.0, p.z - origin.z).normalized())):
					continue
			var to := Vector3(p.x - origin.x, 0.0, p.z - origin.z)
			var dist := to.length()
			if dist < 0.3 or dist > RANGE:
				continue
			var angle := d.angle_to(to)
			if angle >= best_angle:
				continue
			# Only if nothing stands in the way at the beam's height.
			var query := PhysicsRayQueryParameters3D.create(origin, origin + to, 1, skip)
			var hit := space.intersect_ray(query)
			if not hit.is_empty() and hit["collider"] != target:
				continue
			best_angle = angle
			best = to / dist
	return best


func _draw() -> void:
	var count := points.size() - 1
	for i in _cores.size():
		var on := i < count
		_cores[i].visible = on
		_halos[i].visible = on
		if not on:
			continue
		var a := points[i]
		var b := points[i + 1]
		var length := a.distance_to(b)
		if length < 0.01:
			_cores[i].visible = false
			_halos[i].visible = false
			continue
		var basis := Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
		var mid := (a + b) * 0.5
		_cores[i].global_transform = Transform3D(basis * Basis.from_scale(Vector3(CORE_WIDTH, CORE_WIDTH, length)), mid)
		_halos[i].global_transform = Transform3D(basis * Basis.from_scale(Vector3(HALO_WIDTH, HALO_WIDTH, length)), mid)
	_end.global_position = points[points.size() - 1]
	_end.scale = Vector3.ONE * (1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.02))


## Where the beam ends.
func end_point() -> Vector3:
	return points[points.size() - 1] if not points.is_empty() else global_position
