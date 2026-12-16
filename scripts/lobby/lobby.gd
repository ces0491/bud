extends Node3D
## The lobby, where the game opens: a fairground on its own rock over the
## clouds on a sunny afternoon, with Raff and Bud waiting on a stage under the
## BUD sign.
## Each menu page has its own corner of the fair and the camera travels to
## it: the Big Wheel to choose a level, the noticeboard for how to play, the
## ticket booth for settings and the balloons for the credits. It opens with
## the camera coming in over the clouds as the sign lights up; any key, click
## or tap skips that.

const GAME_SCENE := "res://scenes/main.tscn"

enum Page { HOME, LEVELS, HOWTO, SETTINGS, CREDITS }

## For each page: where the camera sits, the point it frames, and how far
## across the screen that point sits (0 is the left edge, 1 the right),
## which leaves the left of the screen for the menu.
const SPOTS := {
	Page.HOME: {"pos": Vector3(-1.3, 1.85, 6.4), "look": Vector3(0.1, 1.05, -0.6), "frac": 0.66},
	Page.LEVELS: {"pos": Vector3(3.8, 3.3, 6.1), "look": Vector3(7.4, 3.4, -6.4), "frac": 0.68},
	Page.HOWTO: {"pos": Vector3(-2.4, 1.85, 3.6), "look": Vector3(-6.9, 1.4, -3.0), "frac": 0.78},
	Page.SETTINGS: {"pos": Vector3(-3.6, 1.6, -4.0), "look": Vector3(-7.4, 1.4, -9.6), "frac": 0.72},
	Page.CREDITS: {"pos": Vector3(2.5, 3.2, 2.0), "look": Vector3(4.6, 7.2, -10.0), "frac": 0.7},
}
const INTRO := {"pos": Vector3(10.0, 10.5, 27.0), "look": Vector3(0.0, 1.8, -5.0), "frac": 0.5}
const INTRO_TIME := 3.4
const MOVE_TIME := 1.15
const PANEL_WIDTH := 520.0

@onready var raff: Raff = $Raff
@onready var bud: Bud = $Bud
@onready var camera: Camera3D = $Camera3D
@onready var marquee: Node3D = $Marquee
@onready var wheel: LevelWheel = $LevelWheel
@onready var board: Node3D = $PosterBoard
@onready var booth: Node3D = $TicketBooth

var page := Page.HOME

var _leaving := false
var _in_intro := false
var _intro_tween: Tween
var _cheer_timer := 3.0
var _time := 0.0
var _cam_from := {}
var _cam_to := {}
var _cam_t := 1.0
var _cam_time := 1.0
var _cam_arc := 0.0

var _ui: Control
var _shade: TextureRect
var _panel: Control
var _fade: ColorRect

var _level := 0
var _level_widgets := {}
var _howto_body: VBoxContainer


func _ready() -> void:
	Music.play("menu")
	raff.set_facing(0.3)
	bud.set_facing(-0.35)
	_build_ui()
	_level = Levels.index_of(_continue_id())
	wheel.select(_level, true)
	if PlayerProfile.open_level_select:
		PlayerProfile.open_level_select = false
		_place_camera(SPOTS[Page.LEVELS])
		_go(Page.LEVELS, true)
	else:
		_play_intro()


func _process(delta: float) -> void:
	_time += delta
	if _cam_t < 1.0:
		_cam_t = minf(_cam_t + delta / _cam_time, 1.0)
	var e := _smoother(_cam_t)
	var pos: Vector3 = (_cam_from["pos"] as Vector3).lerp(_cam_to["pos"], e)
	pos.y += sin(PI * e) * _cam_arc
	var look: Vector3 = (_cam_from["look"] as Vector3).lerp(_cam_to["look"], e)
	var frac := lerpf(float(_cam_from["frac"]), float(_cam_to["frac"]), e)
	# A slow drift, so the shot never sits dead still.
	pos += Vector3(sin(_time * 0.21) * 0.1, sin(_time * 0.17) * 0.05, sin(_time * 0.13) * 0.06)
	look += Vector3(sin(_time * 0.15) * 0.05, sin(_time * 0.19) * 0.04, 0.0)
	camera.global_transform = Transform3D(_frame(pos, look, frac), pos)


func _physics_process(delta: float) -> void:
	# Left and right turn the wheel. Polled, so a held stick turns it once.
	if page == Page.LEVELS and not _leaving and not _in_intro:
		if Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("move_left"):
			_turn_wheel(-1)
		elif Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("move_right"):
			_turn_wheel(1)
	_cheer_timer -= delta
	if _cheer_timer <= 0.0 and not _leaving and page == Page.HOME and not _in_intro:
		_cheer_timer = randf_range(3.0, 5.0)
		var c: PlayableCharacter = [raff, bud].pick_random()
		c.celebrate()
		if c == bud:
			Sfx.play("bark", 1.0, -8.0, 0.1)


func _input(event: InputEvent) -> void:
	if _in_intro:
		if event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton \
				or event is InputEventScreenTouch or event is InputEventJoypadButton):
			_finish_intro()
			get_viewport().set_input_as_handled()
		return
	if _leaving:
		return
	if page != Page.HOME and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu")):
		_go(Page.HOME)
		get_viewport().set_input_as_handled()


# --- Camera ----------------------------------------------------------------------

## A camera basis looking at `look` from `pos`, turned so `look` lands `frac`
## of the way across the screen whatever the screen's shape.
func _frame(pos: Vector3, look: Vector3, frac: float) -> Basis:
	var b := Basis.looking_at(look - pos, Vector3.UP)
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	var tan_h := tan(deg_to_rad(camera.fov) * 0.5) * aspect
	var turn := atan((2.0 * frac - 1.0) * tan_h)
	return Basis(Vector3.UP, turn) * b


func _place_camera(spot: Dictionary) -> void:
	_cam_from = spot
	_cam_to = spot
	_cam_t = 1.0


func _move_camera(spot: Dictionary, time: float, arc: float) -> void:
	# Start from wherever the camera is now, even mid-move.
	var e := _smoother(_cam_t)
	_cam_from = {
		"pos": (_cam_from["pos"] as Vector3).lerp(_cam_to["pos"], e),
		"look": (_cam_from["look"] as Vector3).lerp(_cam_to["look"], e),
		"frac": lerpf(float(_cam_from["frac"]), float(_cam_to["frac"]), e),
	}
	_cam_to = spot
	_cam_t = 0.0
	_cam_time = time
	_cam_arc = arc


func _smoother(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


# --- Intro -----------------------------------------------------------------------

func _play_intro() -> void:
	_in_intro = true
	marquee.set("power", 0.0)
	_place_camera(INTRO)
	_move_camera(SPOTS[Page.HOME], INTRO_TIME, 0.0)
	_shade.modulate.a = 0.0
	_intro_tween = create_tween()
	_intro_tween.tween_interval(INTRO_TIME * 0.55)
	_intro_tween.tween_callback(func() -> void: Sfx.play("bell", 1.15, -4.0, 0.0))
	# The sign stutters on, the way old bulbs do.
	for p: float in [0.7, 0.1, 0.85, 0.35, 1.0]:
		_intro_tween.tween_property(marquee, "power", p, 0.09)
	_intro_tween.tween_callback(func() -> void:
		Sfx.play("cheer", 1.0, -6.0, 0.0)
		raff.celebrate()
		bud.celebrate())
	_intro_tween.tween_interval(INTRO_TIME * 0.3)
	_intro_tween.tween_callback(_finish_intro)


func _finish_intro() -> void:
	if not _in_intro:
		return
	_in_intro = false
	if _intro_tween:
		_intro_tween.kill()
	marquee.set("power", 1.0)
	if _cam_t < 1.0:
		_move_camera(SPOTS[Page.HOME], 0.6, 0.0)
	_go(Page.HOME, true)


# --- Pages -----------------------------------------------------------------------

func _go(to: Page, first: bool = false) -> void:
	if _leaving or (to == page and not first):
		return
	var leaving_page := page
	page = to
	if not first:
		_move_camera(SPOTS[to], MOVE_TIME, 0.5 if to != Page.HOME and leaving_page != Page.HOME else 0.3)
		Sfx.play("whoosh", 0.9, -8.0, 0.05)
	_slide_out(_panel)
	_panel = _build_page(to)
	_slide_in(_panel, 0.0 if first else MOVE_TIME * 0.45)
	_pose_for(to)


func _build_page(p: Page) -> Control:
	match p:
		Page.LEVELS:
			return _levels_page()
		Page.HOWTO:
			return _howto_page()
		Page.SETTINGS:
			return _settings_page()
		Page.CREDITS:
			return _credits_page()
	return _home_page()


func _home_page() -> Control:
	var col := _column()
	col.add_child(_heading("RAFF AND BUD AGAINST", 26, UiStyle.TRIM))
	col.add_child(_heading("THE STORMFAIR", 64, UiStyle.TEXT, true))
	col.add_child(_gap(18))
	var first: TicketButton
	if PlayerProfile.has_saved_profile():
		var id := _continue_id()
		var i := Levels.index_of(id)
		first = _ticket("Continue", "Level %d: %s" % [i + 1, Levels.LIST[i]["name"]], _start_level.bind(id))
	else:
		first = _ticket("Play", "Starts at Lantern Rock", _start_level.bind(String(Levels.LIST[0]["id"])))
	col.add_child(first)
	var done := 0
	for info in Levels.LIST:
		if PlayerProfile.is_done(String(info["id"])):
			done += 1
	col.add_child(_ticket("Levels", "%d of %d finished" % [done, Levels.LIST.size()], _go.bind(Page.LEVELS), Palette.TEAL))
	col.add_child(_ticket("How to play", "", _go.bind(Page.HOWTO), Palette.TEAL))
	col.add_child(_ticket("Settings", "", _go.bind(Page.SETTINGS), Palette.TEAL))
	col.add_child(_ticket("Credits", "", _go.bind(Page.CREDITS), Palette.TEAL))
	_focus_later(first)
	return _wrap(col)


func _levels_page() -> Control:
	var col := _column()
	col.add_child(_heading("THE BIG WHEEL", 24, UiStyle.TRIM))
	var picker := HBoxContainer.new()
	picker.add_theme_constant_override("separation", 12)
	picker.alignment = BoxContainer.ALIGNMENT_BEGIN
	var prev := UiStyle.button("‹", UiStyle.MUTED, UiStyle.TEXT, _turn_wheel.bind(-1), Vector2(64, 60), 40)
	var next := UiStyle.button("›", UiStyle.MUTED, UiStyle.TEXT, _turn_wheel.bind(1), Vector2(64, 60), 40)
	var number := _heading("", 30, UiStyle.DIM)
	number.custom_minimum_size = Vector2(120, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picker.add_child(prev)
	picker.add_child(number)
	picker.add_child(next)
	col.add_child(picker)
	var title := _heading("", 52, UiStyle.TEXT, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	col.add_child(title)
	var stars := HBoxContainer.new()
	stars.add_theme_constant_override("separation", 6)
	col.add_child(stars)
	var status := _body("", 24, UiStyle.TEXT)
	col.add_child(status)
	var blurb := _body("", 22, UiStyle.DIM)
	blurb.custom_minimum_size = Vector2(PANEL_WIDTH, 92)
	col.add_child(blurb)
	col.add_child(_gap(6))
	var ride := _ticket("Ride", "", _ride_selected)
	col.add_child(ride)
	col.add_child(_ticket("Back", "", _go.bind(Page.HOME), Palette.TEAL))
	_level_widgets = {"number": number, "title": title, "stars": stars, "status": status, "blurb": blurb, "ride": ride}
	_refresh_level()
	_focus_later(ride)
	return _wrap(col)


func _howto_page() -> Control:
	var col := _column(660.0)
	col.add_child(_heading("THE NOTICEBOARD", 24, UiStyle.TRIM))
	col.add_child(_heading("How to play", 52, UiStyle.TEXT, true))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	var first: TicketButton
	for t: String in ["Controls", "Raff", "Bud", "The storm"]:
		var tab := TicketButton.new(t, "", Vector2(158, 54), 22)
		tab.accent = Palette.TEAL
		tab.slide_distance = 0.0
		tab.pressed.connect(_show_howto.bind(t))
		tab.focus_entered.connect(_show_howto.bind(t))
		tabs.add_child(tab)
		if first == null:
			first = tab
	_howto_body = VBoxContainer.new()
	_howto_body.add_theme_constant_override("separation", 10)
	_howto_body.custom_minimum_size = Vector2(640, 330)
	col.add_child(_howto_body)
	col.add_child(_ticket("Back", "", _go.bind(Page.HOME), Palette.TEAL))
	_show_howto("Controls")
	_focus_later(first)
	return _wrap(col, 660.0)


func _settings_page() -> Control:
	var col := _column()
	col.add_child(_heading("THE TICKET BOOTH", 24, UiStyle.TRIM))
	col.add_child(_heading("Settings", 52, UiStyle.TEXT, true))
	col.add_child(_gap(8))
	var music := _slider(Settings.music_volume, Settings.set_music_volume)
	col.add_child(_setting_row("Music", music))
	col.add_child(_setting_row("Sounds", _slider(Settings.sfx_volume, func(v: float) -> void:
		Settings.set_sfx_volume(v)
		Sfx.play("click", 1.0, 0.0, 0.0))))
	col.add_child(_gap(8))
	col.add_child(_body("Progress saves by itself at the end of each level.", 22, UiStyle.DIM))
	col.add_child(_gap(8))
	col.add_child(_ticket("Back", "", _go.bind(Page.HOME), Palette.TEAL))
	_focus_later(music)
	return _wrap(col)


func _credits_page() -> Control:
	var col := _column(560.0)
	col.add_child(_heading("UNDER THE BALLOONS", 24, UiStyle.TRIM))
	col.add_child(_heading("Credits", 52, UiStyle.TEXT, true))
	for line: String in [
		"Made by ces0491 for Xogot Jam 5.",
		"Built with Godot 4.7, in Xogot on an iPad and in the desktop editor.",
		"The art, music and sound are all made in code. Raff and Bud are modelled by scripts in Blender.",
		"Font: Barlow Condensed, © 2017 The Barlow Project Authors, under the SIL Open Font License 1.1.",
		"Most of the code, the model scripts and the writing are by Claude (Anthropic), directed, reviewed and tested by ces0491.",
	]:
		var l := _body(line, 23, UiStyle.TEXT)
		l.custom_minimum_size = Vector2(560, 0)
		col.add_child(l)
	col.add_child(_gap(6))
	var back := _ticket("Back", "", _go.bind(Page.HOME), Palette.TEAL)
	col.add_child(back)
	_focus_later(back)
	return _wrap(col, 560.0)


# --- Levels page -----------------------------------------------------------------

func _turn_wheel(step: int) -> void:
	_level = posmod(_level + step, Levels.LIST.size())
	wheel.select(_level)
	Sfx.play("click", 0.8 + 0.05 * _level, -2.0, 0.0)
	_refresh_level()


func _refresh_level() -> void:
	if _level_widgets.is_empty() or not is_instance_valid(_level_widgets["title"]):
		return
	var info: Dictionary = Levels.LIST[_level]
	var id := String(info["id"])
	var available := Levels.is_available(_level)
	var unlocked := Levels.is_unlocked(_level)
	(_level_widgets["number"] as Label).text = "Level %d" % (_level + 1)
	(_level_widgets["title"] as Label).text = String(info["name"])
	var stars: HBoxContainer = _level_widgets["stars"]
	for c in stars.get_children():
		c.queue_free()
	var status := ""
	var blurb := ""
	var ride: TicketButton = _level_widgets["ride"]
	if not available:
		status = "Still being built."
		ride.text = "Coming soon"
		ride.disabled = true
	elif not unlocked:
		status = "Finish %s to ride this one." % Levels.LIST[_level - 1]["name"]
		ride.text = "Locked"
		ride.disabled = true
	else:
		ride.text = "Ride"
		ride.disabled = false
		var got := PlayerProfile.stars_for(id)
		for s in 3:
			stars.add_child(StarIcon.new(30.0, Palette.BRASS.lightened(0.2), s < got))
		var p := PlayerProfile.level_progress(id)
		if PlayerProfile.is_done(id):
			status = "Best: %d of %d gears." % [int(p.get("gears", 0)), int(p.get("total", 0))]
			var found: Array[String] = []
			for part_id in Parts.for_level(id):
				if PlayerProfile.has_part(part_id):
					found.append(String(Parts.get_part(part_id)["name"]))
			if not found.is_empty():
				status += " Found here: %s." % ", ".join(found)
		else:
			status = "Not finished yet."
		blurb = _first_sentence(String(info.get("story", "")))
	ride.subtext = ""
	(_level_widgets["status"] as Label).text = status
	(_level_widgets["blurb"] as Label).text = blurb


func _ride_selected() -> void:
	if Levels.is_available(_level) and Levels.is_unlocked(_level):
		_start_level(String(Levels.LIST[_level]["id"]))


func _first_sentence(text: String) -> String:
	var end := text.find(". ")
	return text if end < 0 else text.substr(0, end + 1)


# --- How to play -----------------------------------------------------------------

func _show_howto(tab: String) -> void:
	if _howto_body == null or not is_instance_valid(_howto_body):
		return
	for c in _howto_body.get_children():
		c.queue_free()
	match tab:
		"Controls":
			_controls_table()
		"Raff":
			_points([
				"Jumps, and jumps again in mid-air.",
				"Punches crates open, and the Barker's wind-ups into scrap.",
			] + _part_lines("raff", "There's more for his gauntlet somewhere aboard the Stormfair."))
		"Bud":
			_points([
				"Fits through gaps Raff can't, and only his paws set off paw plates.",
				"His scan turns up hidden gears, and jams a wind-up for a few seconds.",
			] + _part_lines("bud", "Most of his parts are still aboard the Stormfair."))
		"The storm":
			_points([
				"Steam vents hiss and glow before they blow.",
				"Spark coils crackle before they go off. The ring on the floor is as far as they reach.",
				"Gusts blow across open ground. Streaks in the air come first.",
				"A hit knocks up to three gears loose. Grab them before they fade, or they go back where you found them.",
				"Fall into the storm and you come back at the last lantern you reached.",
			])


func _part_lines(who: String, rest: String) -> Array:
	var lines := []
	var missing := false
	for part in Parts.LIST:
		if String(part["who"]) != who:
			continue
		if PlayerProfile.has_part(String(part["id"])):
			# The cards say whose part it is; on that character's own tab it goes without saying.
			var use := String(part["use"])
			var lead := "As %s, " % ("Bud" if who == "bud" else "Raff")
			if use.begins_with(lead):
				use = use.substr(lead.length())
				use = use.left(1).to_upper() + use.substr(1)
			lines.append("%s: %s" % [part["name"], use])
		else:
			missing = true
	if missing:
		lines.append(rest)
	return lines


func _points(lines: Array) -> void:
	for line in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var star := StarIcon.new(18.0, Palette.BRASS, true)
		star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(star)
		var l := _body(String(line), 23, UiStyle.TEXT)
		l.custom_minimum_size = Vector2(600, 0)
		row.add_child(l)
		_howto_body.add_child(row)


func _controls_table() -> void:
	var touch := DisplayServer.is_touchscreen_available()
	var devices: Array[String] = []
	devices.assign(["Touch", "Keyboard"] if touch else ["Keyboard", "Gamepad"])
	var rows := {
		"Move": {"Keyboard": "WASD or arrows", "Gamepad": "Left stick", "Touch": "Joystick, left side"},
		"Jump": {"Keyboard": "Space", "Gamepad": "A", "Touch": "JUMP"},
		"Swap Raff and Bud": {"Keyboard": "Tab or C", "Gamepad": "Y or RB", "Touch": "SWAP"},
		"Punch, scan, slam": {"Keyboard": "X or Shift", "Gamepad": "X", "Touch": "The ability button"},
		"Camera": {"Keyboard": "Q E R F, or drag", "Gamepad": "Right stick", "Touch": "Drag, right side"},
		"Pause": {"Keyboard": "Escape", "Gamepad": "Start", "Touch": "II"},
	}
	var grid := GridContainer.new()
	grid.columns = 1 + devices.size()
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 6)
	grid.add_child(_cell("", UiStyle.DIM))
	for d in devices:
		grid.add_child(_cell(d, UiStyle.TRIM))
	for action: String in rows:
		grid.add_child(_cell(action, UiStyle.TEXT))
		for d in devices:
			grid.add_child(_cell(String(rows[action][d]), UiStyle.DIM))
	_howto_body.add_child(grid)
	var tip := _body("Hold a direction as you jump to take off that way. You can steer in the air too.", 21, UiStyle.DIM)
	tip.custom_minimum_size = Vector2(620, 0)
	_howto_body.add_child(tip)


func _cell(text: String, color: Color) -> Label:
	var l := UiStyle.label(text, 22, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


# --- Settings --------------------------------------------------------------------

func _slider(value: float, on_change: Callable) -> HSlider:
	var s := UiStyle.slider(value, on_change)
	s.focus_mode = Control.FOCUS_ALL
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = UiStyle.TRIM
	focus.set_corner_radius_all(10)
	focus.set_expand_margin_all(6)
	s.add_theme_stylebox_override("focus", focus)
	s.custom_minimum_size = Vector2(320, 52)
	return s


func _setting_row(label: String, control: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var l := UiStyle.label(label, 28, UiStyle.TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(130, 0)
	row.add_child(l)
	row.add_child(control)
	return row


# --- Characters ------------------------------------------------------------------

## Raff and Bud turn to whatever the page is about.
func _pose_for(p: Page) -> void:
	match p:
		Page.HOME:
			raff.set_facing(0.3)
			bud.set_facing(-0.35)
		Page.LEVELS:
			_face(raff, wheel.global_position)
			_face(bud, wheel.global_position)
			Sfx.play("bark", 1.1, -8.0, 0.1)
			bud.emote_happy(1.0)
		Page.HOWTO:
			_face(raff, board.global_position)
			bud.set_facing(-0.2)
		Page.SETTINGS:
			_face(bud, booth.global_position)
			_face(raff, booth.global_position)
		Page.CREDITS:
			raff.set_facing(0.6)
			bud.set_facing(0.4)
			raff.celebrate()
			bud.celebrate()


func _face(c: PlayableCharacter, at: Vector3) -> void:
	var d := at - c.global_position
	c.set_facing(atan2(d.x, d.z))


# --- Leaving ---------------------------------------------------------------------

## The first level that can be played and isn't finished, or else the last
## one that can be played.
func _continue_id() -> String:
	var last := String(Levels.LIST[0]["id"])
	for i in Levels.LIST.size():
		if Levels.is_available(i) and Levels.is_unlocked(i):
			last = String(Levels.LIST[i]["id"])
			if not PlayerProfile.is_done(last):
				return last
	return last


func _start_level(id: String) -> void:
	if _leaving:
		return
	_leaving = true
	PlayerProfile.current_level = id
	PlayerProfile.save_profile()
	Sfx.play("cheer", 1.0, 0.0, 0.0)
	raff.celebrate()
	bud.celebrate()
	bud.emote_happy(2.0)
	Fx.confetti(raff, Vector3(0, 0.8, 0.3), 50)
	_slide_out(_panel)
	_panel = null
	var tw := create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(_fade, "color:a", 1.0, 0.4)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))


# --- UI building -----------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	# A dark wash down the left side, so the menu reads over the sunny fair.
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	grad.colors = PackedColorArray([Color(Palette.INK, 0.8), Color(Palette.INK, 0.55), Color(Palette.INK, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 4
	_shade = TextureRect.new()
	_shade.texture = tex
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.anchor_bottom = 1.0
	_shade.anchor_right = 0.62
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_shade)
	_fade = ColorRect.new()
	_fade.color = Color(Palette.INK, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)


func _column(width: float = PANEL_WIDTH) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size = Vector2(width, 0)
	return col


## Holds a page's column against the left edge, centred top to bottom.
func _wrap(col: Control, width: float = PANEL_WIDTH) -> Control:
	var holder := Control.new()
	holder.anchor_bottom = 1.0
	holder.offset_left = 64.0
	holder.offset_right = 64.0 + width
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(center)
	center.add_child(col)
	_ui.add_child(holder)
	_ui.move_child(_fade, -1)
	return holder


func _heading(text: String, size: int, color: Color, outline: bool = false) -> Label:
	var l := UiStyle.label(text, size, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_shadow(l)
	return l


func _body(text: String, size: int, color: Color) -> Label:
	var l := UiStyle.label(text, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shadow(l)
	return l


## A soft shadow under page text, so it reads where the wash thins out over
## the bright sky.
func _shadow(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(Palette.INK, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 6)


func _gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


func _ticket(text: String, sub: String, on_press: Callable, accent: Color = Palette.SIGNAL) -> TicketButton:
	var t := TicketButton.new(text, sub, Vector2(380, 70 if sub.is_empty() else 82), 30)
	t.accent = accent
	t.pressed.connect(on_press)
	return t


func _focus_later(c: Control) -> void:
	(func() -> void:
		if is_instance_valid(c) and c.is_inside_tree():
			c.grab_focus()).call_deferred()


func _slide_in(panel: Control, delay: float) -> void:
	panel.modulate.a = 0.0
	var x := panel.offset_left
	panel.offset_left = x - 70.0
	panel.offset_right -= 70.0
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.3).set_delay(delay)
	tw.tween_property(panel, "offset_left", x, 0.4).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "offset_right", panel.offset_right + 70.0, 0.4).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_shade, "modulate:a", 1.0, 0.5).set_delay(delay)


func _slide_out(panel: Control) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	# Nothing in a page that's leaving should keep focus or take clicks.
	for c in panel.find_children("*", "Control", true, false):
		(c as Control).focus_mode = Control.FOCUS_NONE
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 0.0, 0.22)
	tw.tween_property(panel, "offset_left", panel.offset_left - 70.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "offset_right", panel.offset_right - 70.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(panel.queue_free)
