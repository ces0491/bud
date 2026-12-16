@tool
class_name Toon
extends RefCounted
## Helpers for the toon materials and rounded primitive meshes.

const SHADER := preload("res://shaders/toon.gdshader")
## Shadow colour for character materials, a little lighter than scenery so
## the characters keep their shape against dark backgrounds.
const CHARACTER_SHADE := Color(0.4, 0.42, 0.62)
## Shadow colour for scenery: dusk-dark and cool.
const SCENERY_SHADE := Color(0.3, 0.28, 0.48)
## Rim light on scenery: the warm glow of a dusk sky.
const SCENERY_RIM := Color(1.0, 0.72, 0.6)


## Painted or polished material with a highlight, used for props.
static func make(color: Color, emission: float = 0.0, rim: float = 0.25, specular: float = 0.55) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("emission_strength", emission)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("specular_strength", specular)
	return m


## Matte material for large surfaces such as platforms, rock, wood, grass
## and leaves. No highlight: on turf and foliage it read as a wet shine.
static func make_surface(color: Color) -> ShaderMaterial:
	var m := make(color, 0.0, 0.12, 0.0)
	m.set_shader_parameter("shade_tint", SCENERY_SHADE)
	m.set_shader_parameter("rim_color", SCENERY_RIM)
	return m


## Scenery metal: iron, brass and chrome on props and platforms.
static func world_metal(color: Color, shine: float = 0.7) -> ShaderMaterial:
	var m := make(color, 0.0, 0.22, shine)
	m.set_shader_parameter("gloss", 60.0)
	m.set_shader_parameter("shade_tint", SCENERY_SHADE)
	m.set_shader_parameter("rim_color", SCENERY_RIM)
	return m


## Matte character material for cloth, skin, hair and worn paint.
static func cloth(color: Color, sheen: float = 0.12) -> ShaderMaterial:
	var m := make(color, 0.0, 0.16, sheen)
	m.set_shader_parameter("gloss", 14.0)
	m.set_shader_parameter("shade_tint", CHARACTER_SHADE)
	return m


## Character material for metal parts: a tight, bright highlight.
static func metal(color: Color, shine: float = 0.9) -> ShaderMaterial:
	var m := make(color, 0.0, 0.3, shine)
	m.set_shader_parameter("gloss", 70.0)
	m.set_shader_parameter("shade_tint", CHARACTER_SHADE)
	return m


## Unshaded, glowing material for eyes, lights and jets.
static func glow(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 24
	m.rings = 12
	return m


static func capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 20
	m.rings = 6
	return m


static func cylinder(top_radius: float, bottom_radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top_radius
	m.bottom_radius = bottom_radius
	m.height = height
	m.radial_segments = 20
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


## Chunky faceted star, facing +Z.
static func star(outer: float, inner: float, depth: float, points: int = 5) -> ArrayMesh:
	var ring: Array[Vector2] = []
	for i in points * 2:
		var a := PI / 2.0 + PI * i / points
		var r := outer if i % 2 == 0 else inner
		ring.append(Vector2(cos(a) * r, sin(a) * r))
	var hd := depth * 0.5
	var cf := Vector3(0, 0, hd * 1.8)
	var cb := Vector3(0, 0, -hd * 1.8)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var fa := Vector3(a.x, a.y, hd)
		var fb := Vector3(b.x, b.y, hd)
		var ba := Vector3(a.x, a.y, -hd)
		var bb := Vector3(b.x, b.y, -hd)
		var nf := (fb - fa).cross(cf - fa).normalized()
		if nf.z < 0.0:
			nf = -nf
		_tri(st, fa, fb, cf, nf, nf, nf)
		var nb := (bb - ba).cross(cb - ba).normalized()
		if nb.z > 0.0:
			nb = -nb
		_tri(st, ba, bb, cb, nb, nb, nb)
		var ns := Vector3(b.y - a.y, -(b.x - a.x), 0).normalized()
		var mid := (a + b) * 0.5
		if ns.dot(Vector3(mid.x, mid.y, 0)) < 0.0:
			ns = -ns
		_tri(st, fa, ba, bb, ns, ns, ns)
		_tri(st, fa, bb, fb, ns, ns, ns)
	return st.commit()


# --- Rounded meshes -------------------------------------------------------------

## A box with smoothly rounded edges and corners, centred on the origin.
static func rounded_box(size: Vector3, radius: float, segments: int = 4) -> ArrayMesh:
	var h := size * 0.5
	var r := clampf(radius, 0.001, minf(h.x, minf(h.y, h.z)))
	var inner := h - Vector3(r, r, r)
	var coords: Array[PackedFloat32Array] = [
		_axis_coords(h.x, r, segments), _axis_coords(h.y, r, segments), _axis_coords(h.z, r, segments)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var ua := (axis + 1) % 3
		var va := (axis + 2) % 3
		var us := coords[ua]
		var vs := coords[va]
		for sgn: float in [-1.0, 1.0]:
			for i in us.size() - 1:
				for j in vs.size() - 1:
					var quad: Array[Vector3] = []
					for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
						var p := Vector3.ZERO
						p[axis] = h[axis] * sgn
						p[ua] = us[c.x]
						p[va] = vs[c.y]
						quad.append(p)
					_rounded_quad(st, quad, inner, r)
	return st.commit()


## A cylinder with rounded top and bottom edges, centred on the origin.
static func rounded_cylinder(radius: float, height: float, bevel: float, sides: int = 36, segments: int = 4) -> ArrayMesh:
	var hh := height * 0.5
	var b := clampf(bevel, 0.001, minf(radius, hh))
	var pts: Array[Vector2] = [Vector2(0, -hh)]
	var nrm: Array[Vector2] = [Vector2(0, -1)]
	for k in segments + 1:
		var a := -PI / 2.0 + (PI / 2.0) * float(k) / segments
		pts.append(Vector2(radius - b + b * cos(a), -hh + b + b * sin(a)))
		nrm.append(Vector2(cos(a), sin(a)))
	for k in segments + 1:
		var a := (PI / 2.0) * float(k) / segments
		pts.append(Vector2(radius - b + b * cos(a), hh - b + b * sin(a)))
		nrm.append(Vector2(cos(a), sin(a)))
	pts.append(Vector2(0, hh))
	nrm.append(Vector2(0, 1))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in sides:
		var a0 := TAU * s / sides
		var a1 := TAU * (s + 1) / sides
		for i in pts.size() - 1:
			var p0 := _revolve(pts[i], a0)
			var p1 := _revolve(pts[i], a1)
			var p2 := _revolve(pts[i + 1], a1)
			var p3 := _revolve(pts[i + 1], a0)
			var n0 := _revolve(nrm[i], a0)
			var n1 := _revolve(nrm[i], a1)
			var n2 := _revolve(nrm[i + 1], a1)
			var n3 := _revolve(nrm[i + 1], a0)
			_tri(st, p0, p1, p2, n0, n1, n2)
			_tri(st, p0, p2, p3, n0, n2, n3)
	return st.commit()



static func _axis_coords(half: float, r: float, segments: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in segments + 1:
		out.append(-half + r * float(k) / segments)
	var start := 1 if half - r <= -half + r + 0.0001 else 0
	for k in range(start, segments + 1):
		out.append(half - r + r * float(k) / segments)
	return out


static func _rounded_quad(st: SurfaceTool, quad: Array[Vector3], inner: Vector3, r: float) -> void:
	var pts: Array[Vector3] = []
	var nrm: Array[Vector3] = []
	for p in quad:
		var q := p.clamp(-inner, inner)
		var n := (p - q).normalized()
		pts.append(q + n * r)
		nrm.append(n)
	_tri(st, pts[0], pts[1], pts[2], nrm[0], nrm[1], nrm[2])
	_tri(st, pts[0], pts[2], pts[3], nrm[0], nrm[2], nrm[3])


static func _revolve(v: Vector2, angle: float) -> Vector3:
	return Vector3(cos(angle) * v.x, v.y, sin(angle) * v.x)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	# Godot treats clockwise triangles as front-facing; flip if needed.
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		var tp := b
		b = c
		c = tp
		var tn := nb
		nb = nc
		nc = tn
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)
