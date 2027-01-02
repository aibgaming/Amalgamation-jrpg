extends TestCase


## Loading runs on the wall clock, which the fixed test clock outruns.
func _arrive() -> void:
	var deadline := Time.get_ticks_msec() + 20000
	while (SceneRouter.travelling or SceneRouter.curtain.visible) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _clean() -> void:
	SceneRouter.current.queue_free()
	SceneRouter.current = null
	await get_tree().process_frame


func test_travel_covers_swaps_and_reveals() -> void:
	SceneRouter.travel(SceneRouter.FALLBACK)
	check(SceneRouter.travelling and get_tree().paused, "world holds still")
	check(get_viewport().gui_disable_input, "buttons are held back")
	await get_tree().process_frame
	SceneRouter.travel(SceneRouter.TITLE)
	await _arrive()
	check_eq(SceneRouter.current.scene_file_path, SceneRouter.FALLBACK, "second request is ignored")
	check(not get_tree().paused and not get_viewport().gui_disable_input, "running again")
	check(not SceneRouter.curtain.visible, "screen is clear")
	await _clean()


func test_travel_to_location_sets_it() -> void:
	SceneRouter.travel_to(&"ochre", Color.WHITE, ["res://assets/characters/maren/maren.tscn", "res://missing.tscn"])
	await _arrive()
	check_eq(GameState.location, &"ochre", "location")
	await _clean()
