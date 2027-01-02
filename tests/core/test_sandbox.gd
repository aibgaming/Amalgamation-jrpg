extends TestCase


func before_each() -> void:
	GameState.new_game()


func after_each() -> void:
	SaveManager.practice = false
	GameState.new_game()


func test_every_boss_and_place_is_listed() -> void:
	var box: Control = (load(SceneRouter.FALLBACK) as PackedScene).instantiate()
	add_child(box)
	var battles: Array = box._battles().map(func(e: Dictionary) -> StringName: return e.boss)
	for id: StringName in Db.ids(&"enemies"):
		if Db.enemy(id).weight == &"boss":
			check(id in battles, "%s can be fought" % id)
	for e: Dictionary in box._places() + box._main:
		if e.has("photo"):
			check(ResourceLoader.exists(box.PHOTOS % e.photo), "%s has a picture" % e.photo)
	box.free()


func test_practice_leaves_the_autosave_alone() -> void:
	var real := SaveManager.directory
	SaveManager.directory = "user://test_practice"
	SaveManager.delete(0)
	SaveManager.practice = true
	check(not SaveManager.save(0), "no autosave while practising")
	check(not SaveManager.has_save(0), "no file either")
	check(SaveManager.save(SaveManager.QUICK) and SaveManager.latest_slot() == -1, "a quick save stays out of the menus")
	check(SaveManager.load_slot(SaveManager.QUICK) and SaveManager.practice, "and keeps practising")
	SaveManager.delete(SaveManager.QUICK)
	check(SaveManager.save(3), "a save the player asks for still works")
	check(SaveManager.load_slot(3) and not SaveManager.practice, "loading a game ends practice")
	SaveManager.delete(3)
	SaveManager.directory = real


func test_hero_files_cover_every_model_part() -> void:
	for id: StringName in Db.ids(&"characters"):
		var files := Assets.hero_files(id)
		check(ResourceLoader.exists(files[0]), "%s model" % id)
		for path in ResourceLoader.list_directory("res://assets/characters/weapons"):
			if path.ends_with("_%s.glb" % id):
				check("res://assets/characters/weapons/" + path in files, "%s is loaded ahead" % path)
