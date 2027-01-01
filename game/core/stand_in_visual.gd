class_name StandInVisual
extends Node3D
## Grey-box body with the same calls as CharacterVisual, used until a model lands.
## Faces -Z, origin at the feet, like the real models.

signal hit_frame(clip: StringName, index: int)
signal clip_finished(clip: StringName)

var anim: AnimationPlayer
var _material := StandardMaterial3D.new()
var _color: Color
var _height: float


func _init(color := Color.GRAY, height := 1.7) -> void:
	_color = color
	_height = height
	_material.albedo_color = color
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = height
	capsule.radius = height * 0.2
	capsule.material = _material
	body.mesh = capsule
	body.position.y = height * 0.5
	add_child(body)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.1, 0.25) * height
	box.material = _material
	nose.mesh = box
	nose.position = Vector3(0, height * 0.8, -height * 0.22)
	add_child(nose)


func play(_clip: StringName, _blend := 0.1, _speed := 1.0) -> bool: return false
func has_clip(_clip: StringName) -> bool: return false
func clip_info(_clip: StringName) -> Dictionary: return {}
func set_weapon(_type: StringName) -> void: pass
func set_expression(_expression: StringName) -> void: pass
func set_dissolve(amount: float) -> void: scale = Vector3.ONE * maxf(0.01, 1.0 - amount)


func flash(color := Color.WHITE, seconds := 0.08) -> void:
	_material.albedo_color = color
	if is_inside_tree():
		create_tween().tween_property(_material, "albedo_color", _color, seconds)


func socket(socket_name: StringName) -> Node3D:
	var found := get_node_or_null(NodePath(socket_name)) as Node3D
	if found == null:
		found = Node3D.new()
		found.name = socket_name
		found.position = Vector3(0.0, _height * (0.9 if socket_name == &"head" else 0.6), -0.3)
		add_child(found)
	return found
