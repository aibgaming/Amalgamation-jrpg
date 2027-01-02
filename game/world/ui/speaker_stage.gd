class_name SpeakerStage
extends LivePortrait
## Live speaker for story scenes. Also knows people who are not in the party data.

const NUDGE := 0.22

var who: StringName


static func has_model(id: StringName) -> bool:
	return ResourceLoader.exists(_path(id))


static func _path(id: StringName) -> String:
	return "res://assets/characters/%s/%s.tscn" % [id, id]


func _init() -> void:
	super()
	size = Vector2i(768, 960)


func speak(id: StringName, mood := "auto") -> void:
	if not _cast.has(id):
		var model: Node3D = (load(_path(id)) as PackedScene).instantiate()
		model.rotation.y = PI - NUDGE
		add_child(model)
		_cast[id] = model
	who = id
	render_target_update_mode = UPDATE_ALWAYS
	process_mode = PROCESS_MODE_INHERIT
	show_hero(id, mood)


func rest() -> void:
	render_target_update_mode = UPDATE_DISABLED
	process_mode = PROCESS_MODE_DISABLED
