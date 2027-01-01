extends Node


func _ready() -> void:
	SceneRouter.stage = $Stage
	SceneRouter.show_scene(SceneRouter.TITLE)
