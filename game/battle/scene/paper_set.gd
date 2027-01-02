class_name PaperSet
extends RefCounted
## Cuts battle scenery out of flat colour and glues it into one mesh, so a whole set
## costs a single draw. Call at() to stand somewhere on the ring around the fight,
## then add pieces: x is sideways, y up, and +z faces the fighters.

var _haze: Color
var _here := Transform3D()
var _depth := 0.0
var _verts := PackedVector3Array()
var _colors := PackedColorArray()


func _init(haze: Color) -> void:
	_haze = haze


## Angle 0 is behind the enemies, PI behind the party.
static func place(angle: float, radius: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn - angle), Vector3(sin(angle), 0, -cos(angle)) * radius)


func at(angle: float, radius: float, turn := 0.0) -> void:
	_here = place(angle, radius, turn)
	_depth = clampf((radius - 14.0) / 18.0, 0.0, 1.0) * 0.5


## Works around the origin instead, for a piece that will move on its own.
func loose(radius: float) -> void:
	_here = Transform3D()
	_depth = clampf((radius - 14.0) / 18.0, 0.0, 1.0) * 0.5


## `mid` is the middle of the bottom edge.
func box(mid: Vector3, size: Vector3, color: Color, glow := false) -> void:
	var c := _tone(color, glow)
	var a := mid - Vector3(size.x, 0, size.z) * 0.5
	var b := a + size
	_quad(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), c)
	var side := c if glow else c.darkened(0.28)
	_quad(Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), side)
	_quad(Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), side)
	_quad(Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), c if glow else c.lightened(0.16))


## A flat cut-out. Points go round a shape that bulges outward everywhere.
func cut(points: Array[Vector2], z: float, color: Color, glow := false) -> void:
	var c := _tone(color, glow)
	for i in range(1, points.size() - 1):
		_tri(Vector3(points[0].x, points[0].y, z), Vector3(points[i].x, points[i].y, z), Vector3(points[i + 1].x, points[i + 1].y, z), c)


func disc(mid: Vector3, radius: float, color: Color, glow := false, from := 0.0, to := TAU, squash := 1.0) -> void:
	var points: Array[Vector2] = []
	for i in 17:
		var a := lerpf(from, to, i / 16.0)
		points.append(Vector2(mid.x + cos(a) * radius, mid.y + sin(a) * radius * squash))
	cut(points, mid.z, color, glow)


func ring(mid: Vector3, radius: float, width: float, color: Color, glow := false, from := 0.0, to := TAU) -> void:
	var c := _tone(color, glow)
	for i in 24:
		var a := Vector2.from_angle(lerpf(from, to, i / 24.0))
		var b := Vector2.from_angle(lerpf(from, to, (i + 1) / 24.0))
		var out := radius + width
		_quad(mid + Vector3(a.x, a.y, 0) * radius, mid + Vector3(b.x, b.y, 0) * radius, mid + Vector3(b.x, b.y, 0) * out, mid + Vector3(a.x, a.y, 0) * out, c)


## A strip between two points, for beams, ropes and cables.
func bar(a: Vector3, b: Vector3, width: float, color: Color, glow := false) -> void:
	var n := Vector3(a.y - b.y, b.x - a.x, 0).normalized() * width * 0.5
	_quad(a - n, b - n, b + n, a + n, _tone(color, glow))


## A cable hanging between two points.
func rope(a: Vector3, b: Vector3, sag: float, width: float, color: Color) -> void:
	var last := a
	for i in range(1, 9):
		var t := i / 8.0
		var next := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		bar(last, next, width, color)
		last = next


## A four-sided crystal or roof: a square base pulled to one tip, lit from the left.
func spike(mid: Vector3, width: float, height: float, color: Color, lean := 0.0, glow := false) -> void:
	var c := _tone(color, glow)
	var w := width * 0.5
	var tip := mid + Vector3(lean, height, 0)
	var base := [mid + Vector3(-w, 0, 0), mid + Vector3(0, 0, w), mid + Vector3(w, 0, 0), mid + Vector3(0, 0, -w)]
	_tri(base[0], base[1], tip, c.lightened(0.14))
	_tri(base[1], base[2], tip, c.darkened(0.22))
	_tri(base[2], base[3], tip, c.darkened(0.3))
	_tri(base[3], base[0], tip, c)


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_COLOR] = _colors
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_verts = PackedVector3Array()
	_colors = PackedColorArray()
	return m


static func paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Distance fades paper toward the sky, but never a light.
func _tone(color: Color, glow: bool) -> Color:
	return color if glow else color.lerp(_haze, _depth)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_tri(a, b, c, color)
	_tri(a, c, d, color)


func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c]:
		_verts.append(_here * v)
		_colors.append(color)
