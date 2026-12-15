@tool
class_name Platform
extends StaticBody3D
## A level platform. `finish` picks how it is dressed and the two colours
## tint it; size and shape set the collision. Edit them in the Inspector and
## it rebuilds live in the editor.
## The node's origin is the centre of the platform (top = origin + size.y / 2).

enum PlatformShape { BOX, CYLINDER }
## TURF: island rock with a turf top. BOARDS: a boardwalk of planks on a
## frame. STAGE: carnival boards with a striped skirt, brass lip and bulbs.
## IRON: riveted iron plate. PAINTED: a plain painted block.
enum Finish { TURF, BOARDS, STAGE, IRON, PAINTED }

const PLANK_WIDTH := 0.3
const PLANK_THICKNESS := 0.08
const STRIPE_WIDTH := 0.5
const BULB_SPACING := 0.7
const RIVET_SPACING := 0.45

@export var platform_shape: PlatformShape = PlatformShape.BOX:
	set(value):
		platform_shape = value
		_queue_rebuild()
@export var finish: Finish = Finish.BOARDS:
	set(value):
		finish = value
		_queue_rebuild()
## For cylinders, size.x is the diameter.
@export var size := Vector3(4, 1, 4):
	set(value):
		size = value
		_queue_rebuild()
## Turf, deck boards, iron plate or paint.
@export var top_color := Palette.WOOD:
	set(value):
		top_color = value
		_queue_rebuild()
## Rock, frame, stage skirt or iron body.
@export var side_color := Palette.WOOD_DARK:
	set(value):
		side_color = value
		_queue_rebuild()
@export var corner_radius := 0.12:
	set(value):
		corner_radius = value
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
	match finish:
		Finish.TURF:
			_build_turf()
		Finish.BOARDS:
			_build_frame(side_color)
			_build_deck()
		Finish.STAGE:
			_build_frame(side_color)
			_build_deck()
			_build_skirt()
		Finish.IRON:
			_build_iron()
		Finish.PAINTED:
			_build_painted()
	_build_collision()


func _cylinder() -> bool:
	return platform_shape == PlatformShape.CYLINDER


## A block of this platform's footprint, grown by `grow` on every side.
func _block(height: float, grow: float, radius: float) -> Mesh:
	if _cylinder():
		return Toon.rounded_cylinder(size.x * 0.5 + grow, height, minf(radius, height * 0.5))
	return Toon.rounded_box(Vector3(size.x + grow * 2.0, height, size.z + grow * 2.0), minf(radius, height * 0.5))


func _top() -> float:
	return size.y * 0.5


# --- Finishes ----------------------------------------------------------------

func _build_turf() -> void:
	var turf := minf(0.28, size.y * 0.4)
	var r := maxf(corner_radius, 0.2)
	var rock := Toon.make_surface(side_color)
	var under := Toon.make_surface(side_color.darkened(0.25))
	# Upper rock, then a darker, narrower ledge of rock below it.
	var upper := size.y - turf
	_add(_block(upper * 0.6 + 0.05, -0.04, r), rock, Vector3(0, _top() - turf - upper * 0.3 + 0.02, 0))
	_add(_block(upper * 0.45, -0.18, r), under, Vector3(0, -_top() + upper * 0.225, 0))
	_add(_block(turf, 0.06, minf(r, turf * 0.5)), Toon.make_surface(top_color), Vector3(0, _top() - turf * 0.5, 0))


func _build_painted() -> void:
	var slab := minf(0.14, size.y * 0.3)
	_add(_block(size.y - slab + 0.02, 0.0, corner_radius), Toon.make_surface(side_color), Vector3(0, -slab * 0.5 + 0.01, 0))
	_add(_block(slab, 0.03, minf(corner_radius, slab * 0.5)), Toon.make_surface(top_color), Vector3(0, _top() - slab * 0.5, 0))


## The body under a deck of boards.
func _build_frame(color: Color) -> void:
	var h := size.y - PLANK_THICKNESS
	_add(_block(h, -0.06, minf(corner_radius, 0.06)), Toon.make_surface(color), Vector3(0, -PLANK_THICKNESS * 0.5, 0))


## Planks running along X, each tinted a little differently.
func _build_deck() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name) ^ hash(size)
	var half_z := size.x * 0.5 if _cylinder() else size.z * 0.5
	var count := maxi(1, int(ceil(half_z * 2.0 / PLANK_WIDTH)))
	var pitch := half_z * 2.0 / count
	var mm := _multimesh(Toon.box(Vector3(1.0, PLANK_THICKNESS, pitch - 0.03)), count, true)
	for i in count:
		var z := -half_z + pitch * (i + 0.5)
		var length := size.x
		if _cylinder():
			var r := size.x * 0.5
			length = 2.0 * sqrt(maxf(r * r - z * z, 0.0)) - 0.05
		var xform := Transform3D(Basis.from_scale(Vector3(maxf(length, 0.05), 1.0, 1.0)), Vector3(rng.randf_range(-0.02, 0.02), _top() - PLANK_THICKNESS * 0.5, z))
		mm.set_instance_transform(i, xform)
		mm.set_instance_color(i, top_color.lightened(rng.randf_range(-0.08, 0.08)))
	_add_multimesh(mm, Toon.make_surface(Color.WHITE))


## Red-and-cream stripes round the sides, a brass lip and a row of bulbs.
func _build_skirt() -> void:
	var h := size.y - PLANK_THICKNESS - 0.04
	var y := -PLANK_THICKNESS * 0.5 - 0.02
	var spots := _perimeter(STRIPE_WIDTH, 0.0)
	var mm := _multimesh(Toon.box(Vector3(STRIPE_WIDTH, h, 0.04)), spots.size(), true)
	for i in spots.size():
		var p: Transform3D = spots[i]
		mm.set_instance_transform(i, Transform3D(p.basis, p.origin + Vector3(0, y, 0)))
		mm.set_instance_color(i, side_color if i % 2 == 0 else Palette.CREAM)
	_add_multimesh(mm, Toon.make_surface(Color.WHITE))

	var brass := Toon.world_metal(Palette.BRASS, 0.9)
	var lip_h := 0.07
	if _cylinder():
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = size.x * 0.5 - 0.02
		torus.outer_radius = size.x * 0.5 + 0.06
		ring.mesh = torus
		ring.material_override = brass
		ring.position.y = _top() - PLANK_THICKNESS - 0.02
		ring.scale.y = 0.6
		_add_node(ring)
	else:
		for z: float in [-1.0, 1.0]:
			_add(Toon.box(Vector3(size.x + 0.1, lip_h, 0.08)), brass, Vector3(0, _top() - PLANK_THICKNESS - 0.02, z * (size.z * 0.5 + 0.02)))
		for x: float in [-1.0, 1.0]:
			_add(Toon.box(Vector3(0.08, lip_h, size.z + 0.1)), brass, Vector3(x * (size.x * 0.5 + 0.02), _top() - PLANK_THICKNESS - 0.02, 0))

	var bulbs := _perimeter(BULB_SPACING, 0.07)
	var bm := _multimesh(Toon.sphere(0.055), bulbs.size(), false)
	for i in bulbs.size():
		var p: Transform3D = bulbs[i]
		bm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p.origin + Vector3(0, _top() - PLANK_THICKNESS - 0.13, 0)))
	_add_multimesh(bm, Toon.glow(Palette.BULB), false)


func _build_iron() -> void:
	var plate := minf(0.1, size.y * 0.25)
	_add(_block(size.y - plate + 0.02, 0.0, minf(corner_radius, 0.08)), Toon.world_metal(side_color, 0.4), Vector3(0, -plate * 0.5 + 0.01, 0))
	_add(_block(plate, -0.05, 0.03), Toon.world_metal(top_color, 0.5), Vector3(0, _top() - plate * 0.5, 0))
	# Rivets round the top plate, and a row round the sides under its edge.
	var top_rivets := _perimeter(RIVET_SPACING, -0.16)
	var side_rivets := _perimeter(RIVET_SPACING, 0.0)
	var mm := _multimesh(Toon.sphere(0.04), top_rivets.size() + side_rivets.size(), false)
	for i in top_rivets.size():
		var p: Transform3D = top_rivets[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), p.origin + Vector3(0, _top() + 0.005, 0)))
	for i in side_rivets.size():
		var p: Transform3D = side_rivets[i]
		var flat := p.basis * Basis.from_scale(Vector3(1, 1, 0.5))
		mm.set_instance_transform(top_rivets.size() + i, Transform3D(flat, p.origin + Vector3(0, _top() - plate - 0.1, 0)))
	_add_multimesh(mm, Toon.world_metal(Palette.BRASS.darkened(0.2), 0.8))
	if _cylinder():
		return
	# Angle iron down the corners.
	var angle := Toon.world_metal(side_color.darkened(0.35), 0.5)
	var post := Toon.box(Vector3(0.12, size.y - plate, 0.12))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_add(post, angle, Vector3(x * (size.x * 0.5 - 0.04), -plate * 0.5, z * (size.z * 0.5 - 0.04)))


func _build_collision() -> void:
	var cs := CollisionShape3D.new()
	if _cylinder():
		var shape := CylinderShape3D.new()
		shape.radius = size.x * 0.5
		shape.height = size.y
		cs.shape = shape
	else:
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
	add_child(cs)
	_generated.append(cs)


# --- Helpers -------------------------------------------------------------------

## Evenly spaced points round the edge, moved `outset` beyond it (negative
## moves them inward), each turned to face outward. Heights are 0.
func _perimeter(spacing: float, outset: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if _cylinder():
		var r := size.x * 0.5 + outset
		var count := maxi(6, int(TAU * r / spacing))
		for i in count:
			var a := TAU * (i + 0.5) / count
			var dir := Vector3(sin(a), 0, cos(a))
			out.append(Transform3D(Basis(Vector3.UP, a), dir * (r + 0.02)))
		return out
	var hx := size.x * 0.5 + outset
	var hz := size.z * 0.5 + outset
	for edge in 4:
		var along_x := edge < 2
		var length := hx * 2.0 if along_x else hz * 2.0
		var count := maxi(1, int(round(length / spacing)))
		for i in count:
			var t := (i + 0.5) / count - 0.5
			match edge:
				0: out.append(Transform3D(Basis.IDENTITY, Vector3(t * hx * 2.0, 0, hz + 0.02)))
				1: out.append(Transform3D(Basis(Vector3.UP, PI), Vector3(t * hx * 2.0, 0, -hz - 0.02)))
				2: out.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(hx + 0.02, 0, t * hz * 2.0)))
				3: out.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-hx - 0.02, 0, t * hz * 2.0)))
	return out


func _multimesh(mesh: Mesh, count: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = count
	return mm


func _add_multimesh(mm: MultiMesh, mat: Material, shadows: bool = true) -> void:
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_node(mmi)


func _add(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_add_node(mi)
	return mi


func _add_node(n: Node) -> void:
	add_child(n)
	_generated.append(n)
