class_name SandboxStage
extends SubViewport
## A small stage that shows one model at a time, hero or boss, for the sandbox menu.

const SIZE := Vector2i(1000, 1080)

var _cast := {}
var _now: Node3D
var _camera := Camera3D.new()
var _time := 0.0


func _init() -> void:
	size = SIZE
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = UPDATE_ALWAYS
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26, 10, 0)
	add_child(sun)
	_camera.fov = 26.0
	add_child(_camera)


func show_model(id: StringName, hero: bool) -> void:
	if not _cast.has(id):
		var model := Assets.character_model(id) if hero else Assets.enemy_model(id)
		model.rotation.y = PI - 0.3
		add_child(model)
		model.set_meta(&"height", _height(model))
		_cast[id] = model
	for other: Node3D in _cast.values():
		other.visible = other == _cast[id]
	_now = _cast[id]
	_now.call(&"play", &"idle", 0.0)
	_time = 0.0


func _height(model: Node3D) -> float:
	var top := 1.0
	for m: VisualInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			top = maxf(top, (m.global_transform * m.get_aabb()).end.y)
	return minf(top, 5.0)


func _process(delta: float) -> void:
	if _now == null:
		return
	_time += delta
	# Framed by height, so a boss and a hero both fill the picture. The lens settles in from close by.
	var tall: float = _now.get_meta(&"height")
	var near := 1.0 - 0.12 * exp(-_time * 2.5)
	var at := Vector3(sin(_time * 0.4) * 0.03, tall * 0.53, 0)
	_camera.look_at_from_position(Vector3(0.1, tall * 0.42, tall * 2.5 * near), at)
