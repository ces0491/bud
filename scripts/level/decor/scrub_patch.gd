@tool
extends Node3D
## Wind-flattened tufts of island grass with a few small flowers, drawn with
## MultiMeshes. Place the node on the ground.

const BLADES_PER_TUFT := 7
const GRASS := Color(0.26, 0.36, 0.24)
const FLOWERS: Array[Color] = [Palette.SIGNAL, Palette.CREAM, Color(0.85, 0.35, 0.5)]

@export var count := 9:
	set(value):
		count = value
		_queue_rebuild()
@export var radius := 1.3:
	set(value):
		radius = value
		_queue_rebuild()
@export var seed_value := 1:
	set(value):
		seed_value = value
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
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var blades := MultiMesh.new()
	blades.transform_format = MultiMesh.TRANSFORM_3D
	blades.use_colors = true
	blades.mesh = Toon.cylinder(0.0, 0.035, 0.4)
	blades.instance_count = count * BLADES_PER_TUFT
	var flowers := MultiMesh.new()
	flowers.transform_format = MultiMesh.TRANSFORM_3D
	flowers.use_colors = true
	flowers.mesh = Toon.sphere(0.06)
	var flower_count := maxi(1, count / 3)
	flowers.instance_count = flower_count

	for t in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var centre := Vector3(cos(a) * d, 0, sin(a) * d)
		var tint := GRASS.lightened(rng.randf_range(-0.12, 0.1))
		for b in BLADES_PER_TUFT:
			var h := rng.randf_range(0.6, 1.2)
			# Blades fan out and all bend the same way, downwind (+X).
			var tilt := Basis(Vector3.BACK, -rng.randf_range(0.2, 0.7)) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35))
			var base := centre + Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
			var xform := Transform3D(tilt * Basis.from_scale(Vector3(1, h, 1)), base + tilt * Vector3(0, 0.2 * h, 0))
			blades.set_instance_transform(t * BLADES_PER_TUFT + b, xform)
			blades.set_instance_color(t * BLADES_PER_TUFT + b, tint)
		if t < flower_count:
			flowers.set_instance_transform(t, Transform3D(Basis.IDENTITY, centre + Vector3(0.05, rng.randf_range(0.25, 0.38), 0)))
			flowers.set_instance_color(t, FLOWERS[rng.randi() % FLOWERS.size()])

	# No rim: thin blades are nearly all edge, so a rim turns them white.
	var grass_mat := Toon.make_surface(Color.WHITE)
	grass_mat.set_shader_parameter("rim_strength", 0.0)
	_add(blades, grass_mat)
	_add(flowers, Toon.make(Color.WHITE, 0.15, 0.2, 0.3))


func _add(mm: MultiMesh, mat: Material) -> void:
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_generated.append(mmi)
