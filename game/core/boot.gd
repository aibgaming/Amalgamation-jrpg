extends Node


func _ready() -> void:
<<<<<<< HEAD
=======
	DevMode.load_overrides()
>>>>>>> origin/main
	SceneRouter.stage = $Stage
	SceneRouter.show_scene(SceneRouter.TITLE)
