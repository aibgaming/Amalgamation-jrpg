extends TestCase


func _story() -> void:
	GameState.set_flag(&"story_started")
	GameState.sync_party()


func test_test_mode_offers_everyone() -> void:
	check_eq(GameState.roster(), [&"ivo", &"maren", &"bram", &"samira", &"elin"], "roster")
	check_eq(GameState.active.size(), 4, "four places")
	GameState.swap(&"ivo", &"elin")
	check_eq(GameState.active, [&"elin", &"maren", &"bram", &"samira"], "from the reserve")
	GameState.swap(&"elin", &"bram")
	check_eq(GameState.active, [&"bram", &"maren", &"elin", &"samira"], "within the party")


func test_story_party_grows_as_heroes_join() -> void:
	_story()
	check_eq(GameState.active, [&"ivo"], "alone at first")
	GameState.swap(&"ivo", &"samira")
	check_eq(GameState.active, [&"ivo"], "no swapping with strangers")
	for id in ["maren", "bram", "samira", "elin"]:
		GameState.set_flag(StringName("join_" + id))
		GameState.sync_party()
	check_eq(GameState.active, [&"ivo", &"maren", &"bram", &"samira"], "full")
	check_eq(GameState.roster().back(), &"elin", "the fifth waits in reserve")


func test_guest_visits_saves_and_joins() -> void:
	_story()
	GameState.member(&"ivo").set_level(30)
	GameState.set_guest(&"elin")
	check_eq(GameState.guest_member().level, 30, "party level")
	check_eq(GameState.guest_member().weapon, &"mourning_parasol", "late weapon")
	check(&"elin" not in GameState.roster(), "cannot be swapped in")
	var ids := GameState.award_xp([{"xp": 10, "level": 30}]).map(func(e: Dictionary) -> StringName: return e.id)
	check_eq(ids, [&"ivo", &"elin"], "strangers stay out of the report")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	GameState.new_game()
	check_eq(GameState.guest, &"", "gone")
	GameState.from_dict(saved)
	check_eq(GameState.guest, &"elin", "loaded")
	GameState.set_flag(&"join_elin")
	check_eq(GameState.guest, &"", "no longer a guest")
	check(&"elin" in GameState.roster(), "joined")


func test_dev_mode_adds_anyone_mid_story() -> void:
	DevMode.jump_to_chapter(2)
	check_eq(GameState.active, [&"ivo", &"maren"], "chapter party")
	DevMode.add_to_party(&"elin", true)
	check_eq(GameState.member(&"elin").weapon, &"paper_parasol", "simple gear early on")
	GameState.sync_party()
	check_eq(GameState.leader_id(), &"elin", "stays after a scene change")
	check(not GameState.flag(&"join_elin"), "the story is untouched")
	DevMode.remove_from_party(&"elin")
	check_eq(GameState.active, [&"ivo", &"maren"], "and leaves")
