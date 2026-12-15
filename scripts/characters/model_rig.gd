class_name ModelRig
extends Node
## Puts a skinned model, imported from a glTF file, under a character's visual
## root and lets the character animate it through plain Node3D pivots.
##
## `build()` makes one pivot per bone, at the bone's rest position and with no
## rotation, nested the same way as the bones. The character's animation code
## moves, rotates and scales those pivots as it would primitive parts, and
## each physics tick the bones are posed to follow them. Between ticks the
## bones are interpolated, to match physics interpolation of the rest of the
## scene.

var skeleton: Skeleton3D

var _model: Node3D
var _joints := {}  # bone name -> pivot
var _meshes := {}  # mesh node name -> MeshInstance3D
var _order: Array[int] = []  # bones, parents before children
var _pivot: Array[Node3D] = []  # per bone
var _offset: Array[Transform3D] = []  # per bone: pivot rest to bone rest
var _skel_inv := Transform3D.IDENTITY  # visual root space to skeleton space
var _pivot_xf: Array[Transform3D] = []
var _bone_xf: Array[Transform3D] = []
var _prev: Array[Transform3D] = []
var _curr: Array[Transform3D] = []


## Instances `scene` under `root`, gives each surface the material in
## `materials` named after its imported material, and makes the pivots.
func build(root: Node3D, scene: PackedScene, materials: Dictionary) -> void:
	name = "ModelRig"
	_model = scene.instantiate()
	root.add_child(_model)
	root.add_child(self)
	var found := _model.find_children("*", "Skeleton3D", true, false)
	assert(not found.is_empty(), "ModelRig: the model has no skeleton")
	skeleton = found[0]
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		_meshes[String(mi.name)] = mi
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			if mat != null and materials.has(mat.resource_name):
				mi.set_surface_override_material(s, materials[mat.resource_name])

	var skel_xf := _relative(skeleton, root)
	_skel_inv = skel_xf.affine_inverse()
	var count := skeleton.get_bone_count()
	_pivot.resize(count)
	_offset.resize(count)
	_pivot_xf.resize(count)
	_bone_xf.resize(count)
	_order = _parents_first()
	for b in _order:
		var rest := skel_xf * skeleton.get_bone_global_rest(b)
		var parent_bone := skeleton.get_bone_parent(b)
		var parent: Node3D = root if parent_bone < 0 else _pivot[parent_bone]
		var parent_origin := Vector3.ZERO
		if parent_bone >= 0:
			parent_origin = (skel_xf * skeleton.get_bone_global_rest(parent_bone)).origin
		var pivot := Node3D.new()
		pivot.name = skeleton.get_bone_name(b)
		pivot.position = rest.origin - parent_origin
		parent.add_child(pivot)
		_pivot[b] = pivot
		_joints[String(pivot.name)] = pivot
		_offset[b] = Transform3D(Basis(), rest.origin).affine_inverse() * rest
	_capture()
	_prev = _curr.duplicate()


## The pivot for the bone called `bone_name`.
func joint(bone_name: String) -> Node3D:
	assert(_joints.has(bone_name), "ModelRig: no bone named " + bone_name)
	return _joints[bone_name]


func has_joint(bone_name: String) -> bool:
	return _joints.has(bone_name)


## The imported mesh node called `mesh_name`.
func mesh(mesh_name: String) -> MeshInstance3D:
	assert(_meshes.has(mesh_name), "ModelRig: no mesh named " + mesh_name)
	return _meshes[mesh_name]


func _physics_process(_delta: float) -> void:
	# The character animates its pivots in its own physics step, which runs
	# before this one because the rig is further down the tree.
	_prev = _curr.duplicate()
	_capture()


func _process(_delta: float) -> void:
	var f := Engine.get_physics_interpolation_fraction() if is_physics_interpolated_and_enabled() else 1.0
	for b in _order:
		var t := (_prev[b] as Transform3D).interpolate_with(_curr[b], f)
		skeleton.set_bone_pose_position(b, t.origin)
		skeleton.set_bone_pose_rotation(b, t.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_scale(b, t.basis.get_scale())


func _capture() -> void:
	_curr.resize(_order.size())
	for b in _order:
		var parent_bone := skeleton.get_bone_parent(b)
		var p := _pivot[b].transform
		_pivot_xf[b] = p if parent_bone < 0 else _pivot_xf[parent_bone] * p
		_bone_xf[b] = _skel_inv * _pivot_xf[b] * _offset[b]
		_curr[b] = _bone_xf[b] if parent_bone < 0 else _bone_xf[parent_bone].affine_inverse() * _bone_xf[b]


func _parents_first() -> Array[int]:
	var out: Array[int] = []
	var placed := {}
	var count := skeleton.get_bone_count()
	while out.size() < count:
		for b in count:
			if placed.has(b):
				continue
			var parent := skeleton.get_bone_parent(b)
			if parent < 0 or placed.has(parent):
				out.append(b)
				placed[b] = true
	return out


## `node`'s transform in `ancestor`'s space.
static func _relative(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != ancestor:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf
