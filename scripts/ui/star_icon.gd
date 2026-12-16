class_name StarIcon
extends Control
## A five-pointed star drawn as a shape, for star ratings. The UI font has no
## star characters, and the web build has no system fonts to borrow them from.

## Inner radius as a share of the outer one.
const INNER := 0.46

var color := Color.WHITE
## Filled stars are solid; hollow ones are an outline in the same colour.
var filled := true
## Dark edge drawn around the star, so it reads on any background.
var edge_color := Palette.INK


func _init(px: float = 32.0, star_color: Color = Color.WHITE, is_filled: bool = true) -> void:
	custom_minimum_size = Vector2.ONE * px
	color = star_color
	filled = is_filled
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var edge := maxf(r * 0.14, 2.0)
	var pts := outline_points(size * 0.5, r - edge * 0.5)
	var loop := pts.duplicate()
	loop.append(pts[0])
	if filled:
		draw_colored_polygon(pts, color)
		draw_polyline(loop, edge_color, edge, true)
	else:
		draw_polyline(loop, edge_color, edge * 2.2, true)
		draw_polyline(loop, color, edge, true)


## The star's ten corners, point up. The points reach `r` from the middle;
## the star is nudged down so it looks centred in its box.
static func outline_points(centre: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var drop := Vector2(0.0, r * (1.0 - cos(PI / 5.0)) * 0.5)
	for i in 10:
		var radius := r if i % 2 == 0 else r * INNER
		var angle := -PI / 2.0 + i * PI / 5.0
		pts.append(centre + drop + Vector2(cos(angle), sin(angle)) * radius)
	return pts
