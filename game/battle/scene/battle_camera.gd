class_name BattleCamera
extends Camera3D
## Eases between shots. Shake is added by Feedback through h_offset and v_offset.

var _pos := Vector3(0, 3, 9)
var _look := Vector3.ZERO
var _fov := 50.0
var _want_pos := Vector3(0, 3, 9)
var _want_look := Vector3.ZERO
var _want_fov := 50.0
var _rate := 6.0
var _roll := 0.0
var _want_roll := 0.0
var _time := 0.0
var _drift := 0.0


func shot(pos: Vector3, look: Vector3, p_fov := 50.0, rate := 6.0, roll := 0.0, drift := 0.0) -> void:
	_want_pos = pos
	_want_look = look
	_want_fov = p_fov
	_want_roll = roll
	_rate = rate
	_drift = drift


func cut(pos: Vector3, look: Vector3, p_fov := 50.0, roll := 0.0, drift := 0.0) -> void:
	shot(pos, look, p_fov, 6.0, roll, drift)
	_pos = pos
	_look = look
	_fov = p_fov
	_roll = roll


func _process(delta: float) -> void:
	var real := UiKit.real(delta)
	_time += real
	var k := 1.0 - exp(-_rate * real)
	_pos = _pos.lerp(_want_pos, k)
	_look = _look.lerp(_want_look, k)
	_fov = lerpf(_fov, _want_fov, k)
	_roll = lerpf(_roll, _want_roll, k)
	var side := (_look - _pos).cross(Vector3.UP).normalized()
	global_position = _pos + side * sin(_time * 0.5) * _drift
	look_at(_look)
	rotate_object_local(Vector3.BACK, _roll)
	fov = _fov
