extends Node3D
## Character showcase: Raff and Bud on a stage, for reviewing their designs.
##
## Run the scene and use the buttons, or the keys: 1 idle, 2 run, 3 jump,
## 4 signature move, 5 victory, 6 knocked out, 7 fidget, F next face,
## S silhouettes. Drag (or the arrow keys) to orbit the camera.
##
## Capture mode renders stills and animation clips into a folder, then quits:
##   godot --path . --fixed-fps 30 --resolution 1280x720 res://scenes/dev/showcase.tscn -- --shots=<folder>
## Add --stills to skip the animation clips.

const RAFF_SCENE := preload("res://scenes/characters/raff.tscn")
const BUD_SCENE := preload("res://scenes/characters/bud.tscn")
const RAFF_FACES: Array[String] = ["smirk", "determined", "grin", "surprised", "effort", "smug", "ko"]
const BUD_FACES: Array[String] = ["open", "happy", "wide", "angry", "sad", "scan", "dizzy", "nosignal"]
const RAFF_SPOT := Vector3(-0.55, 0, 0)
const BUD_SPOT := Vector3(0.6, 0, 0.1)
const STAGE_RADIUS := 2.3
const RUN_RADIUS := 1.4

var raff: Raff
var bud: Bud
var _camera: Camera3D
var _env: Environment
var _stage: Node3D
var _ui: CanvasLayer
var _orbit := Vector2(0.35, 0.12)  # yaw, pitch
var _distance := 3.4
var _focus := Vector3(0, 0.8, 0)
var _runners: Array[PlayableCharacter] = []
var _silhouette := false
var _saved_materials := {}
var _face_index := -1


func _ready() -> void:
	_build_world()
	raff = _spawn(RAFF_SCENE, RAFF_SPOT) as Raff
	bud = _spawn(BUD_SCENE, BUD_SPOT) as Bud
	_build_ui()
	_update_camera()
	var shots := ""
	var stills_only := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
		elif arg == "--stills":
			stills_only = true
	if not shots.is_empty():
		_capture(shots, stills_only)


func _spawn(scene: PackedScene, spot: Vector3) -> PlayableCharacter:
	var c: PlayableCharacter = scene.instantiate()
	add_child(c)
	c.puppet = true
	c.place_at(spot)
	c.set_facing(0.0)
	return c


func _physics_process(_delta: float) -> void:
	# Runners go round the stage anticlockwise, correcting toward the circle.
	for c in _runners:
		var flat := Vector2(c.global_position.x, c.global_position.z)
		var ang := atan2(flat.y, flat.x)
		var tangent := Vector3(-sin(ang), 0, cos(ang))
		var radial := Vector3(cos(ang), 0, sin(ang))
		c.puppet_move = (tangent + radial * (RUN_RADIUS - flat.length()) * 1.5).normalized()


# --- Controls --------------------------------------------------------------------

func play(what: String) -> void:
	_stop_running()
	match what:
		"idle":
			for c: PlayableCharacter in [raff, bud]:
				c.action = ""
		"run":
			_runners = [raff, bud]
		"jump":
			for c: PlayableCharacter in [raff, bud]:
				c.puppet_jump_held = true
				c.puppet_jump()
			get_tree().create_timer(0.35).timeout.connect(raff.puppet_jump)
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				raff.puppet_jump_held = false
				bud.puppet_jump_held = false)
		"signature":
			raff.signature()
			bud.signature()
		"victory":
			raff.victory()
			bud.victory()
		"ko":
			raff.knock_out()
			bud.knock_out()
		"fidget":
			raff.start_fidget(Raff.FIDGETS.pick_random())
			bud.start_fidget(Bud.FIDGETS.pick_random())


func next_face() -> void:
	_face_index += 1
	var count := maxi(RAFF_FACES.size(), BUD_FACES.size())
	if _face_index >= count:
		_face_index = -1
		raff.expression_override = ""
		bud.expression_override = ""
		return
	raff.expression_override = RAFF_FACES[mini(_face_index, RAFF_FACES.size() - 1)]
	bud.expression_override = BUD_FACES[mini(_face_index, BUD_FACES.size() - 1)]


func set_silhouette(on: bool) -> void:
	_silhouette = on
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.05, 0.05, 0.07)
	for c: PlayableCharacter in [raff, bud]:
		for node in c.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi.mesh is PlaneMesh:
				mi.visible = not on  # blob shadow
				continue
			if on:
				_saved_materials[mi] = mi.material_override
				mi.material_override = black
			elif _saved_materials.has(mi):
				mi.material_override = _saved_materials[mi]
	if not on:
		_saved_materials.clear()
	_stage.visible = not on
	_env.background_mode = Environment.BG_COLOR if on else Environment.BG_SKY


func _stop_running() -> void:
	for c in _runners:
		c.puppet_move = Vector3.ZERO
	_runners.clear()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_1: play("idle")
			KEY_2: play("run")
			KEY_3: play("jump")
			KEY_4: play("signature")
			KEY_5: play("victory")
			KEY_6: play("ko")
			KEY_7: play("fidget")
			KEY_F: next_face()
			KEY_S: set_silhouette(not _silhouette)
			KEY_LEFT: _orbit.x -= 0.2
			KEY_RIGHT: _orbit.x += 0.2
			KEY_UP: _orbit.y = clampf(_orbit.y + 0.1, -0.2, 1.2)
			KEY_DOWN: _orbit.y = clampf(_orbit.y - 0.1, -0.2, 1.2)
		_update_camera()
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag((event as InputEventMouseMotion).relative)
	elif event is InputEventScreenDrag:
		_drag((event as InputEventScreenDrag).relative)


func _drag(relative: Vector2) -> void:
	_orbit.x -= relative.x * 0.008
	_orbit.y = clampf(_orbit.y + relative.y * 0.005, -0.2, 1.2)
	_update_camera()


func _update_camera() -> void:
	var dir := Vector3(sin(_orbit.x) * cos(_orbit.y), sin(_orbit.y), cos(_orbit.x) * cos(_orbit.y))
	_camera.global_position = _focus + dir * _distance
	_camera.look_at(_focus)


# --- Capture ---------------------------------------------------------------------

func _capture(folder: String, stills_only: bool) -> void:
	_ui.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	await _frames(30)

	# Line-ups from four sides, then silhouettes.
	raff.hold_still = true
	bud.hold_still = true
	raff.expression_override = "smirk"
	bud.expression_override = "open"
	for view: Array in [["front", 0.0], ["three_quarter", 0.65], ["side", PI / 2], ["back", PI]]:
		_view(Vector3(0.03, 0.8, 0.05), view[1], 0.1, 3.4)
		await _frames(4)
		_save(folder.path_join("lineup_%s.png" % view[0]))
	set_silhouette(true)
	for view: Array in [["front", 0.0], ["three_quarter", 0.65], ["side", PI / 2]]:
		_view(Vector3(0.03, 0.8, 0.05), view[1], 0.1, 3.4)
		await _frames(4)
		_save(folder.path_join("silhouette_%s.png" % view[0]))
	set_silhouette(false)

	# Face sheets.
	for face in RAFF_FACES:
		raff.expression_override = face
		_view(raff.global_position + Vector3(0, 1.48, 0.05), 0.3, 0.05, 1.3)
		await _frames(14)
		_save(folder.path_join("raff_face_%s.png" % face))
	for face in BUD_FACES:
		bud.expression_override = face
		_view(bud.global_position + Vector3(0, 0.72, 0.3), 0.25, 0.08, 0.95)
		await _frames(12)
		_save(folder.path_join("bud_face_%s.png" % face))
	raff.expression_override = ""
	bud.expression_override = ""
	raff.hold_still = false
	bud.hold_still = false
	if stills_only:
		get_tree().quit()
		return

	# Animation clips, one character at a time.
	for who: PlayableCharacter in [raff, bud]:
		var other: PlayableCharacter = bud if who == raff else raff
		other.visible = false
		var tag := "raff" if who == raff else "bud"
		var height := 0.85 if who == raff else 0.45
		var dist := 3.3 if who == raff else 2.2
		var frame_view := func(_i: int) -> void:
			_view(who.global_position + Vector3(0, height, 0), 0.55, 0.12, dist)

		await _reset(who)
		var fidgets: Array[String] = Bud.FIDGETS
		if who == raff:
			fidgets = Raff.FIDGETS
		await _clip(folder, "%s_idle" % tag, 165, func(i: int) -> void:
			frame_view.call(i)
			if i == 12 or i == 66 or i == 112:
				who.start_fidget(fidgets[[12, 66, 112].find(i)]))

		await _reset(who)
		who.place_at(Vector3(RUN_RADIUS, 0, 0))
		_runners = [who]
		await _frames(20)
		await _clip(folder, "%s_run" % tag, 75, func(_i: int) -> void:
			var p := who.global_position
			var out := Vector3(p.x, 0, p.z).normalized()
			_view_from(p + out * (dist + 0.3) + Vector3(0, height * 0.6, 0), p + Vector3(0, height, 0)))
		_stop_running()

		await _reset(who)
		await _clip(folder, "%s_jump" % tag, 75, func(i: int) -> void:
			var p := who.global_position
			_view(Vector3(p.x, height + 0.4 + p.y * 0.75, p.z), 0.9, 0.1, dist + 2.4)
			if i == 6:
				who.puppet_jump_held = true
				who.puppet_jump()
			if i == 18 and who == raff:
				who.puppet_jump()
			if i == 55:
				who.puppet_jump_held = false)

		await _reset(who)
		await _clip(folder, "%s_signature" % tag, 55, func(i: int) -> void:
			frame_view.call(i)
			if i == 8:
				who.signature())

		await _reset(who)
		await _clip(folder, "%s_victory" % tag, 72, func(i: int) -> void:
			frame_view.call(i)
			if i == 6:
				who.victory())

		await _reset(who)
		await _clip(folder, "%s_ko" % tag, 88, func(i: int) -> void:
			frame_view.call(i)
			if i == 6:
				who.knock_out())
		other.visible = true

	# The pair together: Raff runs, Bud follows on his own.
	raff.place_at(Vector3(RUN_RADIUS, 0, 0))
	bud.place_at(Vector3(RUN_RADIUS, 0, -1.5))
	bud.puppet = false
	bud.partner = raff
	_runners = [raff]
	await _frames(25)
	await _clip(folder, "duo_run", 120, func(_i: int) -> void:
		_view(Vector3(0, 0.6, 0), 0.5, 0.36, 5.9))
	get_tree().quit()


func _reset(who: PlayableCharacter) -> void:
	_stop_running()
	who.action = ""
	who.puppet_jump_held = false
	who.place_at(Vector3.ZERO)
	who.set_facing(0.0)
	await _frames(20)


func _clip(folder: String, clip_name: String, count: int, per_frame: Callable) -> void:
	var dir := folder.path_join(clip_name)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in count:
		per_frame.call(i)
		await RenderingServer.frame_post_draw
		_save(dir.path_join("%04d.png" % i))


func _frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)


func _view(focus: Vector3, yaw: float, pitch: float, distance: float) -> void:
	_focus = focus
	_orbit = Vector2(yaw, pitch)
	_distance = distance
	_update_camera()


func _view_from(from: Vector3, target: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(target)


# --- Scene -----------------------------------------------------------------------

func _build_world() -> void:
	_env = Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.07, 0.07, 0.2)
	sky_mat.sky_horizon_color = Color(0.78, 0.42, 0.4)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_horizon_color = Color(0.3, 0.2, 0.3)
	sky_mat.ground_bottom_color = Color(0.04, 0.04, 0.08)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.background_color = Color(0.93, 0.92, 0.88)
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.6
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.5
	_env.glow_hdr_threshold = 1.0
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.87, 0.74)
	key.light_energy = 1.3
	key.shadow_enabled = true
	key.rotation_degrees = Vector3(-42, 32, 0)
	add_child(key)

	_stage = Node3D.new()
	add_child(_stage)
	var top := MeshInstance3D.new()
	top.mesh = Toon.rounded_cylinder(STAGE_RADIUS, 0.3, 0.05, 64, 4)
	top.material_override = Toon.make_surface(Color(0.17, 0.18, 0.24))
	top.position = Vector3(0, -0.15, 0)
	_stage.add_child(top)
	var rim := MeshInstance3D.new()
	rim.mesh = Toon.rounded_cylinder(STAGE_RADIUS + 0.03, 0.06, 0.02, 64, 2)
	rim.material_override = Toon.metal(Color(0.86, 0.63, 0.27))
	rim.position = Vector3(0, -0.04, 0)
	_stage.add_child(rim)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = STAGE_RADIUS
	cyl.height = 0.3
	shape.shape = cyl
	shape.position = Vector3(0, -0.15, 0)
	floor_body.add_child(shape)
	add_child(floor_body)

	_camera = Camera3D.new()
	_camera.fov = 35.0
	add_child(_camera)
	_camera.make_current()


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	_ui.add_child(bar)
	var buttons: Array[Array] = [
		["Idle", play.bind("idle")], ["Run", play.bind("run")], ["Jump", play.bind("jump")],
		["Signature", play.bind("signature")], ["Victory", play.bind("victory")],
		["Knocked out", play.bind("ko")], ["Fidget", play.bind("fidget")],
		["Faces", next_face], ["Silhouettes", func() -> void: set_silhouette(not _silhouette)],
	]
	for b in buttons:
		var button := Button.new()
		button.text = b[0]
		button.custom_minimum_size = Vector2(0, 48)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(b[1])
		bar.add_child(button)
