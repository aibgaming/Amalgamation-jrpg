extends Node


func _ready() -> void:
	DevMode.load_overrides()
	SceneRouter.stage = $Stage
	SceneRouter.show_scene(SceneRouter.TITLE)
