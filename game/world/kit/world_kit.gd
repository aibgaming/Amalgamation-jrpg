class_name WorldKit
extends RefCounted
## Batches low-poly geometry into one mesh per material, so a whole city costs a handful of draw calls.
## Positions are bottom-centre unless noted. Faces are given counter-clockwise as seen from outside.

const SHADER_DIR := "res://game/world/shaders/"

## Collision layer of railings: they stop people but not the camera.
const RAIL := 1 << 8

var root: Node3D
var rng := RandomNumberGenerator.new()
var materials: Dictionary = {}
var _tools: Dictionary = {}
var _body: StaticBody3D
var _rails: StaticBody3D


func _init(p_root: Node3D, p_seed: int = 1) -> void:
	root = p_root
	rng.seed = p_seed
	_body = StaticBody3D.new()
	_body.name = "Collision"
	root.add_child(_body)
	_rails = StaticBody3D.new()
	_rails.name = "Rails"
	_rails.collision_layer = RAIL
	root.add_child(_rails)
	add_material("toon", "toon")
	add_material("glow", "glow")
	add_material("sign", "glow", {"flicker": 0.7, "energy": 2.0})
	add_material("windows", "windows")
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.vertex_color_is_srgb = true
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	materials["glass"] = glass


func add_material(key: String, shader: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_DIR + shader + ".gdshader")
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	materials[key] = m
	return m


func _st(mat: String) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
	return _tools[mat]


func tri(mat: String, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var st := _st(mat)
	var n := (b - a).cross(c - a).normalized()
	for v: Vector3 in [a, c, b]:
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
		st.add_vertex(v)


func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uv2 := Vector2.ZERO) -> void:
	var st := _st(mat)
	var n := (b - a).cross(d - a).normalized()
	var w := (b - a).length()
	var h := (d - a).length()
	var pts: Array[Vector3] = [a, c, b, a, d, c]
	var uvs: Array[Vector2] = [Vector2.ZERO, Vector2(w, h), Vector2(w, 0), Vector2.ZERO, Vector2(0, h), Vector2(w, h)]
	for i in 6:
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(uvs[i])
		st.set_uv2(uv2)
		st.add_vertex(pts[i])


func box(mat: String, pos: Vector3, size: Vector3, col: Color, rot_y := 0.0, solid := false, uv2 := Vector2.ZERO, top_mat := "") -> void:
	var b := Basis(Vector3.UP, rot_y)
	var x := b.x * size.x * 0.5
	var z := b.z * size.z * 0.5
	var y := Vector3.UP * size.y
	var p0 := pos - x + z
	var p1 := pos + x + z
	var p2 := pos + x - z
	var p3 := pos - x - z
	quad(mat, p0, p1, p1 + y, p0 + y, col, uv2)
	quad(mat, p1, p2, p2 + y, p1 + y, col, uv2)
	quad(mat, p2, p3, p3 + y, p2 + y, col, uv2)
	quad(mat, p3, p0, p0 + y, p3 + y, col, uv2)
	var tm := top_mat if top_mat != "" else mat
	quad(tm, p0 + y, p1 + y, p2 + y, p3 + y, col)
	quad(tm, p3, p2, p1, p0, col)
	if solid:
		collider(pos + y * 0.5, size, rot_y)


func collider(center: Vector3, size: Vector3, rot_y := 0.0, rail := false) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = center
	cs.rotation.y = rot_y
	(_rails if rail else _body).add_child(cs)


## Tapered cylinder. sides = 4 gives a pyramid or obelisk.
func cyl(mat: String, pos: Vector3, r0: float, r1: float, h: float, col: Color, sides := 10, solid := false, smooth_cap := true) -> void:
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var t := Vector3.UP * h
		if r1 <= 0.001:
			tri(mat, pos + d0 * r0, pos + d1 * r0, pos + t, col)
		elif r0 <= 0.001:
			tri(mat, pos, pos + d1 * r1 + t, pos + d0 * r1 + t, col)
		else:
			quad(mat, pos + d0 * r0, pos + d1 * r0, pos + d1 * r1 + t, pos + d0 * r1 + t, col)
		if smooth_cap and r1 > 0.001:
			tri(mat, pos + d0 * r1 + t, pos + d1 * r1 + t, pos + t, col)
	if solid:
		var r := maxf(r0, r1) * 1.7
		collider(pos + Vector3.UP * h * 0.5, Vector3(r, h, r))


## Lathe a profile of (radius, height) points, listed bottom to top.
func lathe(mat: String, pos: Vector3, profile: Array, col: Color, sides := 12) -> void:
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		cyl(mat, pos + Vector3.UP * a.y, a.x, b.x, b.y - a.y, col, sides, false, i == profile.size() - 2)


func ball(mat: String, center: Vector3, r: float, col: Color, squash := 1.0, rings := 5, sides := 8) -> void:
	var prof: Array = []
	for i in rings + 1:
		var t := PI * i / rings
		prof.append(Vector2(sin(t) * r, -cos(t) * r * squash))
	lathe(mat, center, prof, col, sides)


## Gabled roof over a footprint; ridge runs along local x.
func gable(mat: String, pos: Vector3, size: Vector3, col: Color, rot_y := 0.0, overhang := 0.4) -> void:
	var b := Basis(Vector3.UP, rot_y)
	var x := b.x * (size.x * 0.5 + overhang)
	var z := b.z * (size.z * 0.5 + overhang)
	var y := Vector3.UP * size.y
	quad(mat, pos - x + z, pos + x + z, pos + x + y, pos - x + y, col)
	quad(mat, pos + x - z, pos - x - z, pos - x + y, pos + x + y, col)
	tri(mat, pos + x + z, pos + x - z, pos + x + y, col.darkened(0.15))
	tri(mat, pos - x - z, pos - x + z, pos - x + y, col.darkened(0.15))
	quad(mat, pos - x - z, pos + x - z, pos + x + z, pos - x + z, col.darkened(0.3))


## Square beam between any two points.
func beam(mat: String, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var f := b - a
	if f.length() < 0.001:
		return
	var up := Vector3.UP if absf(f.normalized().y) < 0.95 else Vector3.RIGHT
	var s := f.cross(up).normalized() * w * 0.5
	var t := s.cross(f).normalized() * w * 0.5
	var c: Array[Vector3] = [s + t, -s + t, -s - t, s - t]
	for i in 4:
		var p := c[i]
		var q := c[(i + 1) % 4]
		quad(mat, a + q, a + p, b + p, b + q, col)
	quad(mat, a + c[0], a + c[1], a + c[2], a + c[3], col)
	quad(mat, b + c[3], b + c[2], b + c[1], b + c[0], col)


func cable(a: Vector3, b: Vector3, sag: float, col := Color("0a0812"), w := 0.05, mat := "toon") -> void:
	var prev := a
	for i in range(1, 9):
		var t := i / 8.0
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		beam(mat, prev, p, w, col)
		prev = p


func label(text: String, pos: Vector3, rot_y: float, size: float, col: Color, energy := 1.0, outline := 0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.outline_size = outline
	l.modulate = Color(col.r * energy, col.g * energy, col.b * energy)
	l.position = pos
	l.rotation.y = rot_y
	l.double_sided = false
	root.add_child(l)
	return l


func light(pos: Vector3, col: Color, energy := 2.0, radius := 12.0) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = col
	o.light_energy = energy
	o.omni_range = radius
	o.omni_attenuation = 1.2
	o.distance_fade_enabled = true
	o.distance_fade_begin = 50.0
	o.distance_fade_length = 15.0
	root.add_child(o)
	return o


## Scatter one mesh many times. transforms: Array[Transform3D], colors optional.
func scatter(mesh: Mesh, mat: Material, transforms: Array[Transform3D], colors: Array[Color] = [], shadows := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if not colors.is_empty():
			mm.set_instance_color(i, colors[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	if not shadows:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)
	return inst


static func blade_mesh(w := 0.12, h := 0.7) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := TAU * k / 3.0
		var s := Vector3(cos(a), 0, sin(a)) * w
		var o := Vector3(sin(a), 0, -cos(a)) * w
		for v: Array in [[o - s, 0.0], [o + s, 0.0], [o * 2.5 + Vector3.UP * h, 1.0]]:
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
	return st.commit()


## Build the batched meshes. Returns them by material key.
func commit() -> Dictionary:
	var out := {}
	for key: String in _tools:
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + key
		mi.mesh = (_tools[key] as SurfaceTool).commit()
		mi.material_override = materials[key]
		if key in ["glow", "sign", "glass", "pool", "shaft", "ceiling"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		out[key] = mi
	_tools.clear()
	return out
