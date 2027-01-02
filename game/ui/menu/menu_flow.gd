class_name MenuFlow
extends RefCounted
## Where the title screen and the load menu send the player.


static func new_game() -> void:
	GameState.new_game()
	SaveManager.practice = false
	GameState.location = &"kilowatt"
	SceneRouter.travel(Prologue.PATH)


## Opens the place a loaded save was made in.
static func resume_game() -> void:
	_enter(GameState.location)


static func _enter(place: StringName) -> void:
	if Db.has_def(&"locations", place) and ResourceLoader.exists(Db.location(place).scene):
		SceneRouter.travel_to(place)
	elif ResourceLoader.exists(SceneRouter.WORLD_MAP):
		SceneRouter.travel(SceneRouter.WORLD_MAP)
	else:
		SceneRouter.show_scene(SceneRouter.FALLBACK)
