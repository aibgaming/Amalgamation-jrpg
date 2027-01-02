class_name CombatTrail
extends MeshInstance3D
## Ribbon behind the weapon while a move is swinging.

const LIFE := 0.13

var color := Color.WHITE

var _tip: Node3D
var _delay := 0.0
var _left := 0.0
var _points: Array[Array] = []
var _mesh := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _mesh
	material_override = CombatFx.glow_material(Color.WHITE)
	(material_override as StandardMaterial3D).vertex_color_use_as_albedo = true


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
		var outer := _tip.global_position + (_tip.global_position - hub).normalized() * 0.5
		_points.append([outer, outer.lerp(hub, 0.45), 0.0])
	_mesh.clear_surfaces()
	if _points.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in _points:
		var fade: float = 1.0 - point[2] / LIFE
		_mesh.surface_set_color(Color(color.lightened(0.4), fade * 0.8))
		_mesh.surface_add_vertex(point[0])
		_mesh.surface_set_color(Color(color, 0.0))
		_mesh.surface_add_vertex(point[1])
	_mesh.surface_end()
