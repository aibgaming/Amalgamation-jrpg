extends TestCase


func test_every_tab_opens() -> void:
	DevMode.toggle()
	check(get_tree().paused, "pauses the game")
	for tab in DevPanel.TABS:
		DevMode._panel.show_tab(tab)
		await get_tree().process_frame
		check(DevMode._panel._body.get_child_count() > 0, "%s is empty" % tab)
	DevMode.toggle()
	check(not get_tree().paused and not DevMode.is_open(), "closes")


func test_progression() -> void:
	DevMode.jump_to_chapter(3)
	check_eq(GameState.party_level(), Db.chapter(3).recommended_level, "level")
	check(&"ochre" in GameState.unlocked_locations, "city opens")
	check(GameState.flag(&"kilowatt_clear"), "earlier story is done")
	DevMode.jump_to_chapter(1)
	check(not GameState.flag(&"kilowatt_clear"), "story is undone")
	check(&"ochre" not in GameState.unlocked_locations, "city closes again")


func test_abilities_and_items() -> void:
	var m := GameState.member(&"ivo")
	DevMode.set_skill(m, &"inferno", true)
	check(&"inferno" in m.skills, "any hero can learn any skill")
	DevMode.set_skill(m, &"inferno", false)
	check(&"inferno" not in m.skills, "and forget it")
	DevMode.give_all(&"weapons", 1)
	check_eq(GameState.owned(&"weapons").size(), Db.ids(&"weapons").size(), "all weapons")


func test_data_edits_apply_persist_and_undo() -> void:
	DevMode.overrides_path = "user://test_overrides.json"
	var before := Db.skill(&"spark").power
	DevMode.override_data(&"skills", &"spark", &"power", 999)
	check_eq(Db.skill(&"spark").power, 999.0, "applied")
	check("spark" in FileAccess.get_file_as_string(DevMode.overrides_path), "stored")
	Db.skill(&"spark").power = before
	DevMode.load_overrides()
	check_eq(Db.skill(&"spark").power, 999.0, "comes back on the next start")
	DevMode.reset_data(&"skills", &"spark")
	check_eq(Db.skill(&"spark").power, before, "undone")
	DevMode.overrides_path = DevMode.OVERRIDES
