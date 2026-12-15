class_name BudScreen
extends MeshInstance3D
## Bud's face: an old TV screen. Each face is a 32 x 24 pixel image drawn in
## code; the screen shader adds the pixel grid, scanlines, static and tearing.

const SHADER := preload("res://shaders/crt_screen.gdshader")
const W := 32
const H := 24
const FACES: Array[String] = ["open", "blink", "happy", "wide", "angry", "sad", "dizzy", "scan", "nosignal",
		"barker", "power"]
const SCAN_FRAMES := 8
const SCAN_FPS := 14.0

## 4 x 5 pixel letters for screen text ("I" is 3 wide).
const FONT := {
	"N": ["#..#", "##.#", "#.##", "#..#", "#..#"],
	"O": [".##.", "#..#", "#..#", "#..#", ".##."],
	"S": [".###", "#...", ".##.", "...#", "###."],
	"I": ["###", ".#.", ".#.", ".#.", "###"],
	"G": [".###", "#...", "#.##", "#..#", ".###"],
	"A": [".##.", "#..#", "####", "#..#", "#..#"],
	"L": ["#...", "#...", "#...", "#...", "####"],
}

static var _textures := {}

var face := ""
var _mat: ShaderMaterial
var _scan_time := 0.0
var _glitch_left := 0.0
var _base_glitch := 0.0
var _look := Vector2.ZERO


func setup(size: Vector2, glow: Color) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	mesh = quad
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("grid", Vector2(W, H))
	_mat.set_shader_parameter("glow_color", glow)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_face("open")


func show_face(face_name: String) -> void:
	if face_name == face:
		return
	face = face_name
	_scan_time = 0.0
	var key := "scan0" if face_name == "scan" else face_name
	_mat.set_shader_parameter("face", _texture(key))
	_mat.set_shader_parameter("static_amount", 0.3 if face_name == "nosignal" else 0.0)
	_base_glitch = 0.35 if face_name == "dizzy" else (0.15 if face_name == "nosignal" else 0.0)


## Shifts the image by whole pixels so the eyes look around.
func look(pixels: Vector2) -> void:
	var rounded := pixels.round()
	if rounded != _look:
		_look = rounded
		_mat.set_shader_parameter("offset_px", rounded)


## Tears and jitters the picture for a moment.
func glitch(seconds: float) -> void:
	_glitch_left = maxf(_glitch_left, seconds)


func _process(delta: float) -> void:
	if face == "scan":
		_scan_time += delta
		var frame := int(_scan_time * SCAN_FPS) % SCAN_FRAMES
		_mat.set_shader_parameter("face", _texture("scan%d" % frame))
	_glitch_left = maxf(_glitch_left - delta, 0.0)
	_mat.set_shader_parameter("glitch", maxf(_base_glitch, 0.8 if _glitch_left > 0.0 else 0.0))


# --- Pixel faces -------------------------------------------------------------------

static func _texture(key: String) -> ImageTexture:
	if _textures.is_empty():
		_build_all()
	return _textures[key]


static func _build_all() -> void:
	var img := _blank()
	_rounded_block(img, 8, 7, 5, 9, 1)
	_rounded_block(img, 19, 7, 5, 9, 1)
	_store("open", img)

	img = _blank()
	for x in range(8, 13):
		for y in range(13, 15):
			_dot(img, x, y)
			_dot(img, x + 11, y)
	_store("blink", img)

	img = _blank()
	for x0: int in [7, 18]:
		for i in 7:
			var y := 11 + absi(i - 3)
			_dot(img, x0 + i, y)
			_dot(img, x0 + i, y + 1)
	_store("happy", img)

	img = _blank()
	for x0: int in [7, 18]:
		_rounded_block(img, x0, 6, 7, 11, 2)
		for p: Vector2i in [Vector2i(1, 2), Vector2i(2, 2), Vector2i(1, 3)]:
			_dot(img, x0 + p.x, 6 + p.y, 0.0)
	_store("wide", img)

	img = _blank()
	for x in range(8, 13):
		for y in range(8, 16):
			if x - 8 <= y - 8 + 1:
				_dot(img, x, y)
			if 23 - (x + 11) <= y - 8 + 1:
				_dot(img, x + 11, y)
	_store("angry", img)

	img = _blank()
	for x in range(8, 13):
		for y in range(9, 16):
			if 12 - x <= y - 9 + 1:
				_dot(img, x, y)
			if (x + 11) - 19 <= y - 9 + 1:
				_dot(img, x + 11, y)
	_store("sad", img)

	img = _blank()
	for c: Vector2i in [Vector2i(10, 11), Vector2i(21, 11)]:
		for d in range(-3, 4):
			for thick in 2:
				_dot(img, c.x + d + thick, c.y + d)
				_dot(img, c.x + d + thick, c.y - d)
	_store("dizzy", img)

	for f in SCAN_FRAMES:
		img = _blank()
		var centre := Vector2(15.5, 11.5)
		for y in H:
			for x in W:
				var dist := Vector2(x, y).distance_to(centre)
				if absf(dist - 9.0) < 0.6:
					_dot(img, x, y, 0.55)
		var angle := TAU * f / SCAN_FRAMES - PI / 2.0
		for trail: Array in [[0.0, 1.0], [-0.3, 0.5], [-0.6, 0.25]]:
			var a: float = angle + trail[0]
			var r := 0.0
			while r <= 8.5:
				var p := centre + Vector2(cos(a), sin(a)) * r
				_dot(img, int(p.x), int(p.y), trail[1])
				r += 0.5
		for p: Vector2i in [Vector2i(15, 11), Vector2i(16, 11), Vector2i(15, 12), Vector2i(16, 12)]:
			_dot(img, p.x, p.y)
		_store("scan%d" % f, img)

	img = _blank()
	_text(img, "NO", 5)
	_text(img, "SIGNAL", 13)
	_store("nosignal", img)

	# The Barker cutting in on the fair's channel: his top hat.
	img = _blank()
	_rounded_block(img, 7, 16, 18, 3, 1)
	_rounded_block(img, 10, 4, 12, 13, 1)
	for x in range(10, 22):
		for y in [13, 14]:
			_dot(img, x, y, 0.4)
	_store("barker", img)

	# Plugged into a socket: a lightning bolt.
	img = _blank()
	_polygon(img, PackedVector2Array([Vector2(19, 2), Vector2(10, 13), Vector2(15.5, 13), Vector2(12, 22),
			Vector2(22, 10), Vector2(16.5, 10)]))
	_store("power", img)


static func _blank() -> Image:
	return Image.create_empty(W, H, false, Image.FORMAT_L8)


static func _store(key: String, img: Image) -> void:
	_textures[key] = ImageTexture.create_from_image(img)


static func _dot(img: Image, x: int, y: int, value: float = 1.0) -> void:
	if x >= 0 and x < W and y >= 0 and y < H:
		img.set_pixel(x, y, Color(value, value, value))


## Fills the pixels whose centres fall inside `points`.
static func _polygon(img: Image, points: PackedVector2Array) -> void:
	for y in H:
		for x in W:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				_dot(img, x, y)


## A filled rectangle with its corners cut by `cut` pixels.
static func _rounded_block(img: Image, x0: int, y0: int, w: int, h: int, cut: int) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			var dx := mini(x - x0, x0 + w - 1 - x)
			var dy := mini(y - y0, y0 + h - 1 - y)
			if dx + dy >= cut:
				_dot(img, x, y)


static func _text(img: Image, text: String, y: int) -> void:
	var width := -1
	for ch in text:
		width += String(FONT[ch][0]).length() + 1
	var x := floori((W - width) / 2.0)
	for ch in text:
		var rows: Array = FONT[ch]
		for r in rows.size():
			var row: String = rows[r]
			for c in row.length():
				if row[c] == "#":
					_dot(img, x + c, y + r)
		x += String(rows[0]).length() + 1
