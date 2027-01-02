class_name LivePortrait
extends SubViewport
## The hero in the pause menu, live: the real model on its own small stage, so it
## breathes, blinks and its hair and clothes move. Draw it with get_texture().

const SIZE := Vector2i(960, 1200)

## Seconds a passing expression lasts.
const MOOD := 1.6

var _cast := {}
var _now: Node3D
var _camera: Camera3D
var _focus := Vector3(0, 1.3, 0)
var _time := 0.0
var _mood := 0.0
var _resting := "auto"
var _push := 0.0


func _init() -> void:
	size = SIZE
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = UPDATE_ALWAYS
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 28, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 20.0
	add_child(_camera)


## Brings a hero on stage. Badly hurt heroes look it.
func cast(m: PartyMember) -> void:
	show_hero(m.id, "hurt" if m.hp <= m.max_hp() * 0.25 else "auto")


func show_hero(id: StringName, resting := "auto") -> void:
	if not _cast.has(id):
		var model := Assets.character_model(id)
		model.rotation.y = PI - 0.16
		add_child(model)
		_cast[id] = model
	var next: Node3D = _cast[id]
	_resting = resting
	if next == _now:
		if _mood <= 0.0:
			_now.set_expression(_resting)
		return
	for other: Node3D in _cast.values():
		other.visible = other == next
	_now = next
	_now.play(&"relax", 0.0)
	_now.set_expression(_resting)
	if _now.has_method(&"socket"):
		_focus = _now.socket("head").global_position
	_gust(1.0)


## A passing look, such as a smile when new gear goes on.
func react(expression: String) -> void:
	if _now:
		_now.set_expression(expression)
		_mood = MOOD
		_gust(0.6)


func _gust(strength: float) -> void:
	_push = strength


func _process(delta: float) -> void:
	if _now == null:
		return
	delta = UiKit.real(delta)
	_time += delta
	_push = UiKit.damp(_push, 0.0, 2.2, delta)
	if _mood > 0.0:
		_mood -= delta
		if _mood <= 0.0:
			_now.set_expression(_resting)
	if _now.has_method(&"set_wind"):
		var breeze := 0.35 + 0.25 * sin(_time * 0.9) + 0.15 * sin(_time * 2.3)
		_now.call(&"set_wind", Vector3(-1.0, 0.1, 0.25) * (breeze + _push * 2.5))
	# The lens drifts a little, so the figure never reads as a still.
	var drift := Vector3(sin(_time * 0.43) * 0.035, sin(_time * 0.31) * 0.015, 0)
	var at := _focus + Vector3(0, -0.19, 0)
	_camera.look_at_from_position(at + Vector3(0.1, 0.12, 2.9) + drift * 3.0, at + drift)
