class_name TicketButton
extends Control
## A menu button cut like a fairground ticket: a cream ticket with notched
## ends and a perforated stub, which turns to its accent colour and slides
## out when it has focus. Pointing at it with the mouse gives it focus, so
## the mouse, a keyboard and a gamepad all move the same highlight. Enter,
## Space, a click, a tap or the gamepad's A button press it.

signal pressed

const NOTCH := 9.0
const CORNER := 7.0
const SLIDE := 16.0

var text := "":
	set(value):
		text = value
		if _label:
			_label.text = value
var subtext := "":
	set(value):
		subtext = value
		if _sub:
			_sub.text = value
			_sub.visible = not value.is_empty()
## The colour it turns when it has focus.
var accent := Palette.SIGNAL
## How far it slides out with focus. Tabs set in a row use 0.
var slide_distance := SLIDE
## Greyed out and can't be pressed, though it still takes focus so the
## highlight can pass over it.
var disabled := false:
	set(value):
		disabled = value
		queue_redraw()

var _label: Label
var _sub: Label
var _box: VBoxContainer
var _slide := 0.0
var _down := false
var _font_size := 30
## Width of the stub left of the perforation, smaller on small tickets.
var _stub := 46.0


func _init(t: String = "", sub: String = "", min_size: Vector2 = Vector2(360, 74), font_size: int = 30) -> void:
	text = t
	subtext = sub
	custom_minimum_size = min_size
	_font_size = font_size
	_stub = clampf(min_size.y * 0.62, 30.0, 46.0)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", -4)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_label = UiStyle.label(text, _font_size, UiStyle.INK)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	_sub = UiStyle.label(subtext, maxi(16, int(_font_size * 0.6)), Color(UiStyle.INK, 0.7))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.visible = not subtext.is_empty()
	_box.add_child(_sub)
	_place_text()
	resized.connect(_place_text)
	mouse_entered.connect(func() -> void:
		if is_visible_in_tree():
			grab_focus())
	focus_entered.connect(func() -> void:
		Sfx.play("click", 1.6, -10.0, 0.05))


func _process(delta: float) -> void:
	var want := 1.0 if has_focus() else 0.0
	if not is_equal_approx(_slide, want):
		_slide = move_toward(_slide, want, delta * 7.0)
		_place_text()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_down = true
			grab_focus()
			queue_redraw()
		elif _down:
			_down = false
			queue_redraw()
			if Rect2(Vector2.ZERO, size).has_point(mb.position):
				_activate()
		accept_event()
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		_activate()
		accept_event()


func _activate() -> void:
	if disabled:
		Sfx.play("click", 0.6, -6.0)
		return
	Sfx.play("click")
	pressed.emit()


func _place_text() -> void:
	if _box == null:
		return
	var x := _stub + 16.0 + _slide * slide_distance
	_box.position = Vector2(x, 0)
	_box.size = Vector2(maxf(size.x - x - 18.0, 10.0), size.y)
	var ink := UiStyle.DIM if disabled else UiStyle.INK
	_label.add_theme_color_override("font_color", ink)
	_sub.add_theme_color_override("font_color", Color(ink, 0.72))


func _draw() -> void:
	var off := Vector2(_slide * slide_distance, 2.0 if _down else 0.0)
	var rect := Rect2(off, size)
	var paper := Palette.CREAM
	if disabled:
		paper = UiStyle.MUTED.lightened(0.25)
	var bg := paper.lerp(accent, _slide) if not disabled else paper
	# Shadow, then the ticket, then the stub's perforation and its star.
	if not _down:
		draw_colored_polygon(_shape(Rect2(rect.position + Vector2(0, 5), rect.size)), Color(Palette.INK, 0.45))
	draw_colored_polygon(_shape(rect), bg)
	var edge := Palette.BRASS.lerp(Palette.INK, 0.25)
	draw_polyline(_shape(rect.grow(-4.0), true), Color(edge, 0.55 + 0.45 * _slide), 2.0, true)
	var px := rect.position.x + _stub
	var y := rect.position.y + 8.0
	while y < rect.end.y - 8.0:
		draw_line(Vector2(px, y), Vector2(px, minf(y + 5.0, rect.end.y - 8.0)), Color(Palette.INK, 0.35), 2.0)
		y += 10.0
	var star_c := Vector2(rect.position.x + _stub * 0.5 + 2.0, rect.get_center().y)
	draw_colored_polygon(_star(star_c, _stub * 0.24 + 2.0 * _slide), Color(Palette.INK, 0.75) if not disabled else Color(Palette.INK, 0.3))


## The ticket's outline, clockwise on screen: a rounded rectangle with a
## half-round notch cut into the middle of each end. Screen angles run
## clockwise from +X, so each notch sweeps back through the inside.
func _shape(r: Rect2, closed: bool = false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cy := r.get_center().y
	_arc(pts, Vector2(r.position.x + CORNER, r.position.y + CORNER), CORNER, PI, PI * 1.5)
	_arc(pts, Vector2(r.end.x - CORNER, r.position.y + CORNER), CORNER, PI * 1.5, TAU)
	_arc(pts, Vector2(r.end.x, cy), NOTCH, PI * 1.5, PI * 0.5)
	_arc(pts, Vector2(r.end.x - CORNER, r.end.y - CORNER), CORNER, 0.0, PI * 0.5)
	_arc(pts, Vector2(r.position.x + CORNER, r.end.y - CORNER), CORNER, PI * 0.5, PI)
	_arc(pts, Vector2(r.position.x, cy), NOTCH, PI * 0.5, -PI * 0.5)
	if closed:
		pts.append(pts[0])
	return pts


func _arc(pts: PackedVector2Array, c: Vector2, radius: float, from: float, to: float) -> void:
	var steps := 6
	for i in steps + 1:
		var a := lerpf(from, to, float(i) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * radius)


func _star(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	return pts
