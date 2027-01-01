extends Node
## Impact feel: screen shake, rumble and hit-stop. Use the named presets so the
## field and battles feel alike.

## preset -> [shake 0..1, rumble weak, rumble strong, rumble seconds, hit-stop seconds]
const PRESETS := {
	&"light_hit": [0.12, 0.2, 0.0, 0.08, 0.03],
	&"heavy_hit": [0.35, 0.3, 0.5, 0.15, 0.07],
	&"parry": [0.25, 0.8, 0.2, 0.12, 0.08],
	&"perfect_dodge": [0.0, 0.4, 0.0, 0.1, 0.0],
	&"launch": [0.4, 0.4, 0.6, 0.2, 0.08],
	&"stun": [0.7, 0.8, 1.0, 0.35, 0.14],
	&"deathblow": [0.9, 1.0, 1.0, 0.45, 0.18],
	&"weakness": [0.45, 0.5, 0.6, 0.2, 0.06],
	&"finisher": [1.0, 1.0, 1.0, 0.6, 0.2],
}
const DECAY := 1.8

var trauma := 0.0
var _stop_until := 0
var _time := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


func impact(preset: StringName) -> void:
	var p: Array = PRESETS[preset]
	shake(p[0])
	rumble(p[1], p[2], p[3])
	if p[4] > 0.0:
		hit_stop(p[4])


func shake(amount: float) -> void:
	trauma = minf(1.0, maxf(trauma, amount))


func rumble(weak: float, strong: float, seconds: float) -> void:
	var k: float = Settings.value(&"haptics")
	if k > 0.0:
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, weak * k, strong * k, seconds)


## Briefly freezes the game. Extends a freeze already running; restores normal speed.
func hit_stop(seconds: float) -> void:
	_stop_until = maxi(_stop_until, Time.get_ticks_msec() + int(seconds * 1000.0))
	Engine.time_scale = 0.05


func _process(_delta: float) -> void:
	if _stop_until > 0 and Time.get_ticks_msec() >= _stop_until:
		_stop_until = 0
		Engine.time_scale = 1.0
	var real := _delta / maxf(Engine.time_scale, 0.01)
	_time += real
	trauma = maxf(0.0, trauma - DECAY * real)
	_shake_camera()


## Camera3D h_offset/v_offset are reserved for shake; camera rigs must not use them.
func _shake_camera() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var s: float = trauma * trauma * 0.35 * Settings.value(&"screen_shake")
	cam.h_offset = sin(_time * 71.0) * s
	cam.v_offset = sin(_time * 93.0 + 1.7) * s
