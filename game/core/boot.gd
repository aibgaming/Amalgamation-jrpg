extends Node


func _ready() -> void:
	DevMode.load_overrides()
	SceneRouter.stage = $Stage
	SceneRouter.show_scene(SceneRouter.TITLE)
	var paths: Array = SceneRouter.WARM.duplicate()
	for id: StringName in Db.ids(&"characters"):
		paths.append("res://assets/characters/%s/%s.tscn" % [id, id])
	SceneRouter.warm(paths)
