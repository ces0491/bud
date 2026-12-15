extends CPUParticles3D
## Embers and grit carried on the storm wind: warm specks drifting sideways
## and fading.

@export var area := Vector3(24, 5, 40)
@export var ember_color := Color(1.0, 0.62, 0.3)


func _ready() -> void:
	amount = 60
	lifetime = 9.0
	preprocess = 9.0
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = area * 0.5
	direction = Vector3(1, 0.25, 0)
	spread = 25.0
	initial_velocity_min = 0.4
	initial_velocity_max = 1.1
	gravity = Vector3.ZERO
	scale_amount_min = 0.4
	scale_amount_max = 1.0
	var dot := SphereMesh.new()
	dot.radius = 0.03
	dot.height = 0.06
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
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(ember_color, 0), Color(ember_color, 0.85), Color(ember_color.lerp(Color.WHITE, 0.3), 0.6), Color(ember_color, 0)])
	color_ramp = fade
	emitting = true
