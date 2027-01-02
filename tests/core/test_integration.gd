extends TestCase
## Opens every entry scene that exists and runs it briefly. tools/check.sh turns
## any script error along the way into a failure.

const FRAMES := 20


func _run_frames(count := FRAMES) -> void:
	for i in count:
		await get_tree().physics_frame


func _close() -> void:
	if is_instance_valid(SceneRouter.current):
		SceneRouter.current.queue_free()
	SceneRouter.current = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	await get_tree().process_frame


func test_entry_scenes_open() -> void:
	var paths: Array[String] = [SceneRouter.FALLBACK, SceneRouter.TITLE, SceneRouter.COMBAT_ARENA, SceneRouter.WORLD_MAP]
	for path in paths:
		if ResourceLoader.exists(path):
			SceneRouter.show_scene(path)
			await _run_frames()
			check(is_instance_valid(SceneRouter.current), "%s closed itself" % path)
			await _close()


func test_locations_open() -> void:
	for id in Db.ids(&"locations"):
		if ResourceLoader.exists(Db.location(id).scene):
			SceneRouter.go_to_location(id)
			await _run_frames()
			check_eq(GameState.location, id, "location")
			await _close()


func test_battles_open_from_every_start() -> void:
	if not ResourceLoader.exists(Encounters.BATTLE_SCENE):
		return
	for opening in EncounterRequest.OPENINGS:
		var field := Node3D.new()
		SceneRouter._get_stage().add_child(field)
		SceneRouter.current = field
		var r := EncounterRequest.new()
		r.opening = opening
		r.character_id = &"ivo"
		r.arena = &"kilowatt"
		r.add_enemy(&"stray", 1).add_enemy(&"warden", 2)
		Encounters.start(r)
		await _run_frames(60)
		check(Encounters.is_active(), "%s battle is running" % opening)
		Encounters.finish(EncounterResult.make(&"escaped"))
		check_eq(SceneRouter.current, field, "%s returns to the field" % opening)
		await _close()
