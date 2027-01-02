class_name CombatTrail
extends MeshInstance3D
## Ribbon behind the weapon while a move is swinging: a white-hot edge at the tip that fades
## into the weapon's colour and narrows to a point behind.

const LIFE := 0.17
## Curve points between two frames, so fast swings stay round.
const SMOOTH := 6
## Share of the way from the tip to the body that the ribbon covers at its widest.
const WIDTH := 0.42

var color := Color.WHITE

var _tip: Node3D
var _delay := 0.0
var _left := 0.0
## [offset of the tip from the body, body position, age]
var _points: Array[Array] = []
var _mesh := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = CombatFx.glow_material(Color.WHITE)
	(material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	(material_override as StandardMaterial3D).emission_enabled = false


func start(delay: float, seconds: float, tip: Node3D) -> void:
	_tip = tip
	_delay = delay
	_left = seconds
	_points.clear()


func stop() -> void:
	_left = 0.0


func _process(delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	for point in _points:
		point[2] += delta
	while not _points.is_empty() and _points[0][2] > LIFE:
		_points.pop_front()
	_delay -= delta
	if _delay <= 0.0 and _left > 0.0 and is_instance_valid(_tip) and _tip.is_inside_tree():
		_left -= delta
		var hub := (get_parent() as Node3D).global_position + Vector3.UP
		_points.append([_tip.global_position - hub, hub, 0.0])
	_mesh.clear_surfaces()
	if _points.size() < 2:
		return
	var path := _smooth()
	# Bands from the edge inwards, as [share of the width, colour].
	var edge := color.lerp(Color.WHITE, 0.85)
	_band(path, 0.0, 0.1, Color(edge, 0.0), Color(edge, 1.0))
	_band(path, 0.1, 0.28, Color(edge, 1.0), Color(color, 0.75))
	_band(path, 0.28, 1.0, Color(color, 0.75), Color(color, 0.0))


## Points as [offset, hub, strength from 0 at the tail to 1 at the head].
func _smooth() -> Array[Array]:
	var out: Array[Array] = []
	var last := _points.size() - 1
	for i in last:
		var before: Vector3 = _points[maxi(i - 1, 0)][0]
		var from: Vector3 = _points[i][0]
		var to: Vector3 = _points[i + 1][0]
		var after: Vector3 = _points[mini(i + 2, last)][0]
		for step in SMOOTH + (1 if i == last - 1 else 0):
			var t := float(step) / SMOOTH
			var offset := from.cubic_interpolate(to, before, after, t)
			# Keep the swing's radius, or wide steps would cut the corner.
			offset = offset.normalized() * lerpf(from.length(), to.length(), t)
			var age: float = lerpf(_points[i][2], _points[i + 1][2], t)
			var along := (i + t) / last
			out.append([offset, (_points[i][1] as Vector3).lerp(_points[i + 1][1], t), minf(1.0 - age / LIFE, along)])
	return out


func _band(path: Array[Array], from: float, to: float, outer: Color, inner: Color) -> void:
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in path:
		var strength := clampf(point[2], 0.0, 1.0)
		var width := WIDTH * sqrt(strength)
		var fade := smoothstep(0.0, 0.6, strength)
		_mesh.surface_set_color(Color(outer, outer.a * fade))
		_mesh.surface_add_vertex(point[1] + point[0] * (1.0 - width * from))
		_mesh.surface_set_color(Color(inner, inner.a * fade))
		_mesh.surface_add_vertex(point[1] + point[0] * (1.0 - width * to))
	_mesh.surface_end()
