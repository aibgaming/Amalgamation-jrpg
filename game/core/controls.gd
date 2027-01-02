extends Node
## Registers every input action, and knows which device was used last so prompts
## can show the right label. Gamepad names below use the Xbox layout.

signal device_changed(using_gamepad: bool)

const DEADZONE := 0.25
## Towns walk below 0.6; field combat scales speed by the length.
const WALK_LENGTH := 0.38

## action -> keys (Key), mouse (MouseButton), pad (JoyButton), axis ([JoyAxis, sign])
const ACTIONS := {
	# Field
	&"move_left": {"keys": [KEY_A], "axis": [JOY_AXIS_LEFT_X, -1]},
	&"move_right": {"keys": [KEY_D], "axis": [JOY_AXIS_LEFT_X, 1]},
	&"move_forward": {"keys": [KEY_W], "axis": [JOY_AXIS_LEFT_Y, -1]},
	&"move_back": {"keys": [KEY_S], "axis": [JOY_AXIS_LEFT_Y, 1]},
	&"camera_left": {"keys": [KEY_LEFT], "axis": [JOY_AXIS_RIGHT_X, -1]},
	&"camera_right": {"keys": [KEY_RIGHT], "axis": [JOY_AXIS_RIGHT_X, 1]},
	&"camera_up": {"keys": [KEY_UP], "axis": [JOY_AXIS_RIGHT_Y, -1]},
	&"camera_down": {"keys": [KEY_DOWN], "axis": [JOY_AXIS_RIGHT_Y, 1]},
	&"walk": {"keys": [KEY_CTRL, KEY_ALT]},
	&"attack_light": {"mouse": [MOUSE_BUTTON_LEFT], "keys": [KEY_J], "pad": [JOY_BUTTON_X]},
	&"attack_heavy": {"mouse": [MOUSE_BUTTON_RIGHT], "keys": [KEY_K], "pad": [JOY_BUTTON_Y]},
	&"jump": {"keys": [KEY_SPACE], "pad": [JOY_BUTTON_A]},
	&"dodge": {"keys": [KEY_SHIFT], "pad": [JOY_BUTTON_B]},
	&"guard": {"keys": [KEY_Q], "pad": [JOY_BUTTON_LEFT_SHOULDER]},
	&"grapple": {"keys": [KEY_F], "pad": [JOY_BUTTON_RIGHT_SHOULDER]},
	&"lock_on": {"keys": [KEY_TAB], "mouse": [MOUSE_BUTTON_MIDDLE], "pad": [JOY_BUTTON_RIGHT_STICK]},
	&"engage": {"keys": [KEY_R], "axis": [JOY_AXIS_TRIGGER_RIGHT, 1]},
	&"interact": {"keys": [KEY_E], "pad": [JOY_BUTTON_A]},
	&"weapon_next": {"keys": [KEY_2], "pad": [JOY_BUTTON_DPAD_RIGHT]},
	&"weapon_prev": {"keys": [KEY_1], "pad": [JOY_BUTTON_DPAD_LEFT]},
	&"leader_next": {"keys": [KEY_C], "pad": [JOY_BUTTON_DPAD_UP]},
	# Battle: one button per command, as in the Persona layout
	&"battle_attack": {"keys": [KEY_J], "pad": [JOY_BUTTON_X]},
	&"battle_skill": {"keys": [KEY_K], "pad": [JOY_BUTTON_Y]},
	&"battle_defend": {"keys": [KEY_Q], "pad": [JOY_BUTTON_LEFT_SHOULDER]},
	&"battle_shoot": {"keys": [KEY_R], "axis": [JOY_AXIS_TRIGGER_RIGHT, 1]},
	&"battle_item": {"keys": [KEY_F], "pad": [JOY_BUTTON_RIGHT_SHOULDER]},
	&"battle_escape": {"keys": [KEY_X], "pad": [JOY_BUTTON_BACK]},
	&"battle_analyze": {"keys": [KEY_TAB], "axis": [JOY_AXIS_TRIGGER_LEFT, 1]},
	&"skip_animation": {"keys": [KEY_SPACE], "pad": [JOY_BUTTON_START]},
	# Menus (ui_accept, ui_cancel and ui_* directions are Godot's built-ins)
	&"menu": {"keys": [KEY_ESCAPE], "pad": [JOY_BUTTON_START]},
	&"map": {"keys": [KEY_M], "pad": [JOY_BUTTON_BACK]},
	&"page_left": {"keys": [KEY_Q], "pad": [JOY_BUTTON_LEFT_SHOULDER]},
	&"page_right": {"keys": [KEY_E], "pad": [JOY_BUTTON_RIGHT_SHOULDER]},
	&"dev_mode": {"keys": [KEY_F1, KEY_QUOTELEFT]},
}
const PAD_LABELS := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_DPAD_UP: "D-Up", JOY_BUTTON_DPAD_LEFT: "D-Left", JOY_BUTTON_DPAD_RIGHT: "D-Right",
}
const MOUSE_LABELS := {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB"}

var using_gamepad := false


func _init() -> void:
	for action: StringName in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, DEADZONE)
		var b: Dictionary = ACTIONS[action]
		for k in b.get("keys", []):
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
		for m in b.get("mouse", []):
			var e := InputEventMouseButton.new()
			e.button_index = m
			InputMap.action_add_event(action, e)
		for p in b.get("pad", []):
			var e := InputEventJoypadButton.new()
			e.button_index = p
			InputMap.action_add_event(action, e)
		if b.has("axis"):
			var e := InputEventJoypadMotion.new()
			e.axis = b.axis[0]
			e.axis_value = b.axis[1]
			InputMap.action_add_event(action, e)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	var pad := using_gamepad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if pad != using_gamepad:
		using_gamepad = pad
		device_changed.emit(pad)


## Short button label for on-screen prompts, for the device in use.
func label(action: StringName) -> String:
	var b: Dictionary = ACTIONS.get(action, {})
	if using_gamepad:
		if b.has("pad"):
			return PAD_LABELS.get(b.pad[0], "?")
		if b.has("axis"):
			match b.axis[0]:
				JOY_AXIS_TRIGGER_LEFT: return "LT"
				JOY_AXIS_TRIGGER_RIGHT: return "RT"
				JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "LS"
			return "RS"
	if b.has("mouse"):
		return MOUSE_LABELS[b.mouse[0]]
	if b.has("keys"):
		return OS.get_keycode_string(b.keys[0])
	return ""


## Stick or keys, length 0 to 1. Holding walk caps it, as a half-tilted stick would.
func move_vector() -> Vector2:
	var v := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	return v.limit_length(WALK_LENGTH) if Input.is_action_pressed(&"walk") else v


func camera_vector() -> Vector2:
	return Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
