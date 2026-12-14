extends CPUParticles3D
## Soft glowing specks drifting through the air for a magical, lived-in feel.

@export var area := Vector3(24, 5, 40)


func _ready() -> void:
	amount = 60
	lifetime = 9.0
	preprocess = 9.0
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = area * 0.5
	direction = Vector3.UP
	spread = 30.0
	initial_velocity_min = 0.15
	initial_velocity_max = 0.45
	gravity = Vector3.ZERO
	scale_amount_min = 0.5
	scale_amount_max = 1.2
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	dot.radial_segments = 6
	dot.rings = 3
	mesh = dot
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 0.9, 0), Color(1, 1, 0.9, 0.9), Color(1, 0.95, 1, 0.9), Color(1, 1, 1, 0)])
	color_ramp = fade
	emitting = true
