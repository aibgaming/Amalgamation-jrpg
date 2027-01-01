class_name WorldBridge
extends RefCounted
## The only file in game/world that talks to systems other folders own.
## Each call works without them, so world scenes can always be opened on their own.

static var _flags: Dictionary = {}
static var arrival := ""


static func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


static func flag(id: String) -> bool:
	return id == "" or _flags.has(id)


static func set_flag(id: String) -> void:
	if id != "":
		_flags[id] = true


static func has_member(id: String) -> bool:
	return id == "ivo" or flag("join_" + id)


static func party() -> Array[String]:
	var out: Array[String] = []
	for id: String in ["ivo", "maren", "bram", "samira"]:
		if has_member(id):
			out.append(id)
	return out


static func is_unlocked(place: String) -> bool:
	return flag(WorldData.PLACES[place]["unlock"])


static func visited(place: String) -> bool:
	return flag("visited_" + place)


static func objective() -> String:
	for o: Array in WorldData.OBJECTIVES:
		if not flag(o[0]):
			return o[1]
	return "The worlds are still here. Go and enjoy them."


static func music(_id: String) -> void:
	pass


static func sfx(_id: String) -> void:
	pass


static func go(scene: String, p_arrival := "") -> void:
	arrival = p_arrival
	(Engine.get_main_loop() as SceneTree).change_scene_to_file(scene)


static func down(action: String) -> bool:
	return InputMap.has_action(action) and Input.is_action_pressed(action)


static func pressed(event: InputEvent, action: String) -> bool:
	return InputMap.has_action(action) and event.is_action_pressed(action)


static func move_vector() -> Vector2:
	var v := Vector2.ZERO
	if InputMap.has_action("move_left"):
		v = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if v == Vector2.ZERO:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	return v


static func is_confirm(event: InputEvent) -> bool:
	return pressed(event, "interact") or event.is_action_pressed("ui_accept")


static func is_cancel(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_cancel")
